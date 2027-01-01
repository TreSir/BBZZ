extends RefCounted
# Only discovery uses broadcast. Each duel has a single ordered TCP stream.
const PORT=38921
const DISCOVERY=38922
const PROBE="BBZZ/find/1"
const BEACON="BBZZ/room/1/"
const LIMIT=4096
const MAX_BUFFER=65536
const IDLE_MS=9000
const HEARTBEAT_MS=1000
var server:TCPServer
var udp:PacketPeerUDP
var stream:StreamPeerTCP
var rooms={}
var room=""
var address=""
var local_ips=[]
var retry_at=0
var since=0
var last_rx=0
var heartbeat=0
var buffer=""
var outbox=PackedByteArray()
var next_expiry=0
var connected=false
var error=""
var host=false

static func local(ip:String)->bool:
	if not ip.is_valid_ip_address() or ":" in ip or ip.count(".")!=3:return false
	var bytes=ip.split(".")
	var a=bytes[0].to_int()
	var b=bytes[1].to_int()
	return a==10 or a==127 or (a==172 and b>=16 and b<=31) or (a==192 and b==168) or (a==169 and b==254)

func close():
	if server:server.stop()
	if udp:udp.close()
	if stream:stream.disconnect_from_host()
	server=null
	udp=null
	stream=null
	buffer=""
	outbox.clear()
	connected=false
	host=false
	error=""
	room=""
	address=""
	rooms.clear()
	retry_at=0
	next_expiry=0

func browse():
	close()
	udp=PacketPeerUDP.new()
	if udp.bind(0,"0.0.0.0")!=OK:
		udp=null
		return
	udp.set_broadcast_enabled(true)

func create():
	close()
	host=true
	server=TCPServer.new()
	if server.listen(PORT,"0.0.0.0")!=OK:
		close()
		return false
	room=str(randi_range(1000,9999))
	local_ips.clear()
	for ip in IP.get_local_addresses():
		if local(ip) and not ip.begins_with("127.") and not local_ips.has(ip):
			local_ips.append(ip)
	var routable=local_ips.filter(func(ip):return not ip.begins_with("169.254."))
	if not routable.is_empty():local_ips=routable
	udp=PacketPeerUDP.new()
	if udp.bind(DISCOVERY,"0.0.0.0")!=OK:udp=null
	return true

func join(ip:String):
	if not local(ip):return false
	close()
	address=ip
	stream=StreamPeerTCP.new()
	since=Time.get_ticks_msec()
	return stream.connect_to_host(ip,PORT)==OK

func discover(now):
	if not udp:return
	if not host and now>=retry_at:
		retry_at=now+1400
		if udp.set_dest_address("255.255.255.255",DISCOVERY)==OK:
			udp.put_packet(PROBE.to_ascii_buffer())
	# Only revisit room lifetimes when the oldest entry could have expired.
	if next_expiry and now>=next_expiry:
		next_expiry=0
		for ip in rooms.keys():
			var expiry=rooms[ip].expires
			if expiry<=now:rooms.erase(ip)
			elif not next_expiry or expiry<next_expiry:next_expiry=expiry
	for i in mini(udp.get_available_packet_count(),32):
		var packet=udp.get_packet()
		var ip=udp.get_packet_ip()
		if not local(ip) or packet.size()>48:continue
		var line=packet.get_string_from_ascii()
		if host and line==PROBE:
			if udp.set_dest_address(ip,udp.get_packet_port())==OK:
				udp.put_packet((BEACON+room).to_ascii_buffer())
		elif not host and line.begins_with(BEACON):
			var code=line.trim_prefix(BEACON)
			if code.length()==4 and code.is_valid_int() and (rooms.has(ip) or rooms.size()<32):
				rooms[ip]={"room":code,"expires":now+4500}
				if not next_expiry:next_expiry=now+4500

func send(line:String):
	if not error.is_empty():return
	if not connected:
		error="连接已断开"
		return
	var packet=(line+"\n").to_ascii_buffer()
	if outbox.size()+packet.size()>MAX_BUFFER:
		error="网络拥堵，请重新加入"
		return
	var immediate=outbox.is_empty()
	outbox.append_array(packet)
	# Keep the normal low-latency path. On congestion, retry once per poll
	# and never let later inputs overtake a partially written command.
	if immediate:flush_outbox()

func flush_outbox():
	var sent=stream.put_partial_data(outbox)
	if sent[0]==ERR_BUSY:return
	if sent[0]!=OK:
		error="连接已断开"
		return
	if sent[1]==0:return
	if sent[1]==outbox.size():outbox.clear()
	else:outbox=outbox.slice(sent[1])
	heartbeat=Time.get_ticks_msec()+HEARTBEAT_MS

func poll(idle_ms:int=IDLE_MS)->Array:
	if not error.is_empty():return []
	var now=Time.get_ticks_msec()
	if not stream:
		discover(now)
		if not server or not server.is_connection_available():return []
		var attempt=server.take_connection()
		if not attempt or not local(attempt.get_connected_host()):return []
		stream=attempt
		address=stream.get_connected_host()
		since=now
	stream.poll()
	if stream.get_status()==StreamPeerTCP.STATUS_CONNECTING and now-since<5000:return []
	if stream.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
		error="对方已离开" if connected else "连接失败，请确认房间和地址"
		return []
	if not connected:
		connected=true
		last_rx=now
		heartbeat=now+HEARTBEAT_MS
		stream.set_no_delay(true)
	if not outbox.is_empty():flush_outbox()
	elif now>=heartbeat:send(".")
	if not error.is_empty():return []
	var count=stream.get_available_bytes()
	# The game thread may just have finished loading with valid data waiting.
	if count<1:
		if now-last_rx>idle_ms:error="连接超时，请重新加入"
		return []
	if count>MAX_BUFFER:
		error="连接数据过多"
		return []
	var data=stream.get_partial_data(count)
	if data[0]!=OK:
		error="连接已断开"
		return []
	if data[1].is_empty():return []
	last_rx=now
	return decode_lines(data[1].get_string_from_ascii())

func decode_lines(chunk:String)->Array:
	buffer+=chunk
	var lines=[]
	var start=0
	while true:
		var end=buffer.find("\n",start)
		if end<0:break
		if end-start>LIMIT or lines.size()>300:
			error="房间数据异常"
			return []
		var line=buffer.substr(start,end-start)
		start=end+1
		if line!=".":lines.append(line)
	if start:buffer=buffer.substr(start)
	if buffer.length()>LIMIT:
		error="房间数据异常"
		return []
	return lines
