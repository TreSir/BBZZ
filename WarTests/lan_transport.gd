extends SceneTree
# Standalone transport checks. Only loopback sockets, no fixed ports or saves.
const Link=preload("res://scripts/lan_link.gd")
const Duel=preload("res://scripts/duel.gd")
var errors=0

func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var rx=Link.new()
	expect(rx.decode_lines("hel").is_empty(),"partial command")
	expect(rx.decode_lines("lo\n.\nstart\nf ")==["hello","start"],"coalesced commands")
	expect(rx.decode_lines("1 -1   -\n")==["f 1 -1   -"],"trailing fragment")
	var batch=[]
	for i in 240:batch.append("f %d -1 down,3,-1;up,-1,-1  -"%i)
	expect(rx.decode_lines("\n".join(batch)+"\n")==batch,"ordered frame burst")
	var limit="a".repeat(Link.LIMIT)
	expect(rx.decode_lines(limit+"\n"+limit+"\n")==[limit,limit],"per-line limit")
	rx.decode_lines(limit+"x")
	expect(not rx.error.is_empty(),"oversized fragment")
	rx.close()

	rx.udp=PacketPeerUDP.new()
	if rx.udp.bind(0,"127.0.0.1")==OK:
		rx.retry_at=10000
		rx.rooms={"127.0.0.1":{"room":"1234","expires":4600},"127.0.0.2":{"room":"4321","expires":4500}}
		rx.next_expiry=4500
		rx.discover(4500)
		expect(rx.rooms.keys()==["127.0.0.1"] and rx.next_expiry==4600,"retain refreshed room")
		rx.discover(4600)
		expect(rx.rooms.is_empty() and rx.next_expiry==0,"expire last room")
	else:
		expect(false,"loopback UDP bind")
	rx.close()

	var tx=Link.new()
	rx.server=TCPServer.new()
	if rx.server.listen(0,"127.0.0.1")!=OK:
		printerr("Cannot open loopback listener")
		quit(1)
		return
	tx.stream=StreamPeerTCP.new()
	tx.since=Time.get_ticks_msec()
	expect(tx.stream.connect_to_host("127.0.0.1",rx.server.get_local_port())==OK,"connect")
	var deadline=tx.since+3000
	while not (rx.connected and tx.connected) and Time.get_ticks_msec()<deadline:
		tx.poll()
		rx.poll()
		await process_frame
	if not (rx.connected and tx.connected):
		printerr("Loopback handshake timed out")
		quit(1)
		return
	rx.last_rx=Time.get_ticks_msec()-12000
	rx.poll(Duel.LOAD_TIMEOUT_MS)
	expect(rx.error.is_empty(),"loading tolerates a 12-second gap")
	# Leave the first command split across two writes, then queue a new order.
	tx.outbox="f 1 ".to_ascii_buffer()
	tx.flush_outbox()
	tx.outbox.append_array("-1   -\n".to_ascii_buffer())
	tx.send("f 2 -1   -")
	var received=[]
	deadline=Time.get_ticks_msec()+2000
	while received.size()<2 and Time.get_ticks_msec()<deadline:
		tx.poll()
		received.append_array(rx.poll(Duel.LOAD_TIMEOUT_MS))
		await process_frame
	expect(received==["f 1 -1   -","f 2 -1   -"],"queued commands stay ordered")
	expect(tx.outbox.is_empty(),"write queue drained")
	tx.send("ready")
	deadline=Time.get_ticks_msec()+2000
	while rx.stream.get_available_bytes()==0 and Time.get_ticks_msec()<deadline:
		tx.poll()
		rx.stream.poll()
		await process_frame
	rx.last_rx=Time.get_ticks_msec()-12000
	expect(rx.poll()==["ready"] and rx.error.is_empty(),"read waiting data before timeout")
	rx.last_rx=Time.get_ticks_msec()-12000
	rx.poll()
	expect(not rx.error.is_empty(),"normal timeout restored after loading")
	tx.outbox.resize(Link.MAX_BUFFER)
	tx.send("x")
	expect(not tx.error.is_empty(),"write queue bounded")
	tx.close()
	rx.close()
	expect(tx.outbox.is_empty() and tx.error.is_empty(),"close clears backlog")
	print("LAN transport errors ",errors)
	quit(errors)
