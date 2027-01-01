extends RefCounted
# Room lifecycle and lockstep are independent of discovery and TCP framing.
const Battle=preload("res://scripts/battle.gd")
const Link=preload("res://scripts/lan_link.gd")
const VERSION="BBZZ-3"
const VOTE_MS=12000
const LOAD_TIMEOUT_MS=30000
var vote_id=0
var requester=-1
var deadline=0
var freeze_at=-1
var link=Link.new()
var phase="off"
var side=0
var message=""
var digits=""
var page=0
var ready=[false,false]
var rosters=[[],[]]
var leaders=["",""]
var match_seed=0
var frames=[]
var pending=[[],[]]
var received=0
var again=[false,false]
var surrender=-1
var confirm_until=0
var expected=""
var cancel_pending=false
var offline=false
var live=false
var here=false
var there=false
var loading_at=0
var held_slot=-1
var active:bool:
	get:return phase!="off"
var in_room:bool:
	get:return phase in ["camp","play","end"]

func leave():
	reset_vote()
	link.close()
	phase="off"
	frames.clear()
	pending=[[],[]]
	ready=[false,false]
	again=[false,false]
	held_slot=-1
	offline=false
	confirm_until=0
	message=""

func browse(g,reason=""):
	g.transition.cancel_duel(g)
	leave()
	phase="browse"
	page=0
	message=reason
	link.browse()
	g.menu("lan")

func fail(g,reason):
	if phase=="end" and not reason.begins_with("战斗数据"):
		link.close()
		offline=true
		message=reason
		g.ui.queue_redraw()
	else:browse(g,reason)

func action(g,cmd:String):
	match cmd:
		"lanresume":
			if g.pause:pause_button(g)
		"lanaccept","landecline","lanwithdraw":
			if requester<0 or (cmd=="lanwithdraw")!=(requester==side):return
			var answer="yes" if cmd=="lanaccept" else "no"
			if side:link.send(answer+" "+str(vote_id))
			else:resolve_vote(g,answer)
		"duel":browse(g)
		"lanback","lancancel":
			if phase=="browse":
				leave()
				g.menu("modes")
			else:browse(g)
		"lanhost":
			if not link.create():
				browse(g,"房间端口被占用，请先关闭其他房间")
				return
			side=0
			phase="host"
			message=""
		"lanip":
			phase="ip"
			digits=""
			message=""
		"lanjoin":join(g,digits)
		"lanready":
			if phase!="camp" or cancel_pending:return
			if ready[side]:
				if side:cancel_pending=true
				else:ready[side]=false
				link.send("cancel")
			elif g.tower.roster.is_empty():g.note("请先选一名士兵")
			else:
				rosters[side]=g.tower.roster.duplicate()
				leaders[side]=g.tower.equipped()
				ready[side]=true
				link.send("ready "+leaders[side]+" "+",".join(rosters[side]))
				try_start(g)
		"lanquit":
			if phase!="play":return
			if confirm_until<Time.get_ticks_msec():
				confirm_until=Time.get_ticks_msec()+3000
				g.release_order()
				g.cancel_aim()
			elif side==0:surrender=0
			else:link.send("yield")
		"lanagain":
			if phase!="end" or offline or again[side]:return
			again[side]=true
			link.send("again")
			if again[1-side]:camp(g)
		"lanprev":page=maxi(0,page-1)
		"lannext":page+=1
		"lanrefresh":link.retry_at=0
		_:
			if cmd.begins_with("join_"):join(g,cmd.trim_prefix("join_"))
			elif cmd.begins_with("digit_"):
				var ch=cmd.trim_prefix("digit_")
				digits=digits.left(-1) if ch=="del" else (digits+ch).left(15)
				message=""
	g.ui.queue_redraw()

func join(g,ip):
	if not Link.local(ip):
		message="请输入房主的局域网 IPv4 地址"
		return
	side=1
	phase="connect"
	message=""
	if not link.join(ip):browse(g,"无法连接，请检查房主地址")

func camp(g):
	phase="camp"
	cancel_pending=false
	rosters=[[],[]]
	leaders=["",""]
	ready=[false,false]
	again=[false,false]
	confirm_until=0
	message=""
	g.menu("prepare")

func try_start(g):
	if side or not ready[0] or not ready[1]:return
	match_seed=randi_range(1,2147483646)
	link.send("go "+str(match_seed))
	start(g)

func start(g):
	reset_vote()
	vote_id=0
	phase="play"
	received=0
	frames.clear()
	pending=[[],[]]
	surrender=-1
	held_slot=-1
	expected=""
	cancel_pending=false
	g.save_error=false
	live=false
	here=false
	there=false
	loading_at=Time.get_ticks_msec()
	g.transition.begin(g,"versus")

func loaded(g):
	if not here:
		here=true
		if side:link.send("loaded")
	if not side and there:
		link.send("start")
		live=true
		g.count_beat()

func reset_vote():
	requester=-1
	deadline=0
	freeze_at=-1

func pause_button(g):
	if phase!="play" or not live or not g.b.wave:return
	if g.pause:
		if side:link.send("resume "+str(vote_id))
		else:resume(g)
	elif requester<0 and freeze_at<0:
		if side:link.send("ask "+str(vote_id))
		else:offer(g,0)

func show_vote(g,who):
	vote_id+=1
	requester=who
	deadline=Time.get_ticks_msec()+VOTE_MS
	g.ui.queue_redraw()

func offer(g,who):
	show_vote(g,who)
	link.send("offer %d %d"%[vote_id,who])

func dismiss(g,reason):
	if reason=="expired":g.note("暂停申请已超时")
	elif requester==side:g.note("对方拒绝了暂停")
	else:g.note("对方撤回了暂停申请")
	reset_vote()
	g.ui.queue_redraw()

func resolve_vote(g,answer):
	if Time.get_ticks_msec()>=deadline:answer="expired"
	if answer!="yes":
		link.send(answer+" "+str(vote_id))
		dismiss(g,answer)
		return
	# The marker follows the last numbered frame on the same TCP stream.
	freeze_at=g.b.ticks
	requester=-1
	link.send("freeze %d %d"%[vote_id,freeze_at])
	# Discard uncommitted input. Release both held slots on the first resumed
	# frame, including when freeze and resume arrive in one TCP read.
	pending=[["up,-1,-1"],["up,-1,-1"]]
	freeze(g)

func freeze(g):
	g.ui.test_bar.cancel_hold()
	g.ui.test_bar.opened=false
	g.set_battle_paused(true)

func resume(g):
	if freeze_at<0:return
	if not side:link.send("resume "+str(vote_id))
	reset_vote()
	if g.pause:g.set_battle_paused(false)

func poll(g):
	if not active or offline:return
	var was=link.connected
	var loading=phase=="play" and not live
	var lines=link.poll(LOAD_TIMEOUT_MS if loading else Link.IDLE_MS)
	if not link.error.is_empty():
		fail(g,link.error)
		return
	if not was and link.connected:
		link.send(VERSION)
		phase="hello"
	if loading and Time.get_ticks_msec()-loading_at>LOAD_TIMEOUT_MS:
		fail(g,"等待对方加载超时")
		return
	if phase in ["hello","welcome"] and Time.get_ticks_msec()-link.since>5000:
		fail(g,"房间握手超时，请确认版本一致")
		return
	for line in lines:
		if not receive(g,line):
			fail(g,"对战版本或房间数据不一致，请重新连接")
			return
	if phase=="play" and live:
		if not side:
			if requester>=0 and Time.get_ticks_msec()>=deadline:resolve_vote(g,"expired")
			if surrender>=0:resume(g)
		elif freeze_at>=0 and not g.pause and g.b.wave and g.b.ticks==freeze_at:
			freeze(g)
	if g.screen=="lan" or phase=="camp":g.ui.queue_redraw()

func receive(g,line:String)->bool:
	if phase=="hello":
		if line!=VERSION:return false
		if side==0:
			link.server.stop()
			if link.udp:link.udp.close()
			link.send("room "+link.room)
			camp(g)
		else:phase="welcome"
		return true
	var a=line.split(" ")
	if phase=="welcome":
		if a.size()!=2 or a[0]!="room" or not a[1].is_valid_int() or a[1].length()!=4:return false
		link.room=a[1]
		camp(g)
		return true
	if phase=="camp":
		var other=1-side
		if line=="cancel":
			ready[other]=false
			if not side:link.send("unlocked")
		elif side and line=="unlocked" and cancel_pending:
			cancel_pending=false
			ready[side]=false
		elif a.size()==3 and a[0]=="ready":
			if not Battle.Commanders.DATA.has(a[1]):return false
			var units=[]
			for k in a[2].split(","):
				if not k.is_valid_int() or str(k.to_int())!=k:return false
				units.append(k.to_int())
			if units.is_empty() or Battle.Tower.valid(units)!=units:return false
			leaders[other]=a[1]
			rosters[other]=units
			ready[other]=true
			try_start(g)
		elif side==1 and a.size()==2 and a[0]=="go" and a[1].is_valid_int() and ready[side] and ready[0]:
			match_seed=a[1].to_int()
			start(g)
		else:return false
		return true
	if phase=="end":
		if line=="again":
			again[1-side]=true
			if again[side]:camp(g)
			g.ui.queue_redraw()
		return true
	if phase!="play":return false
	if not live:
		if side==0 and line=="loaded":there=true
		elif side==1 and here and line=="start":
			live=true
			g.count_beat()
		elif side or (line!="cancel" and not line.begins_with("ready ")):return false
		return true
	if side==0:
		if a.size()==2 and a[0] in ["ask","yes","no","resume"] and a[1].is_valid_int():
			if a[1]!=str(vote_id):return true # late answer or simultaneous requests
			match a[0]:
				"ask":
					if g.b.wave and requester<0 and freeze_at<0:offer(g,1)
				"yes":
					if requester==0:resolve_vote(g,"yes")
				"no":
					if requester>=0:resolve_vote(g,"no")
				"resume":resume(g)
		elif line=="yield":surrender=1
		elif line=="cancel" or line.begins_with("ready "):pass # crossed the start packet
		elif line.begins_with("i ") and valid_order(line.substr(2),1):
			if freeze_at>=0:return true
			if pending[1].size()>=24:return false
			pending[1].append(line.substr(2))
		else:return false
	else:
		if a.size()==3 and a[0]=="offer" and a[1]==str(vote_id+1) and a[2] in ["0","1"]:
			show_vote(g,a[2].to_int())
			return true
		if a.size()==3 and a[0]=="freeze" and a[1]==str(vote_id) and requester>=0 and a[2]==str(received):
			freeze_at=received
			requester=-1
			return true
		if a.size()==2 and a[1]==str(vote_id):
			if a[0]=="resume":
				resume(g)
				return true
			if a[0] in ["no","expired"] and requester>=0:
				dismiss(g,a[0])
				return true
		if line=="again":
			again[0]=true
			return true
		if a.size()!=6 or a[0]!="f" or a[1]!=str(received+1) or a[2] not in ["-1","0","1"] or frames.size()>=240:return false
		for t in 2:
			var moves=a[t+3].split(";",false)
			if moves.size()>24:return false
			for move in moves:
				if not valid_order(move,t):return false
		received+=1
		frames.append(a)
	return true

func valid_order(move:String,t:int):
	var args=move.split(",")
	if args.size()!=3 or move.length()>32 or not args[1].is_valid_int() or not args[2].is_valid_int():return false
	var x=args[1].to_int()
	var y=args[2].to_int()
	match args[0]:
		"test":return x>=0 and x<Battle.TestAction.size() and y==-1
		"up":return true
		"down":return x in rosters[t]
		"cast":return (x==-1 and y==-1) or (x>=0 and x<=Battle.WORLD and y>=Battle.TOP and y<=Battle.BOTTOM)
	return false

func order(kind:String,x=-1,y=-1):
	if phase!="play" or freeze_at>=0:return
	var move="%s,%d,%d"%[kind,x,y]
	if side:link.send("i "+move)
	elif pending[0].size()<24:pending[0].append(move)
	elif kind=="up":pending[0][-1]=move

# The host numbers every step, including empty steps. Never predict remote orders.
func step(g):
	var b=g.b
	if side==1:
		var a=frames.pop_front()
		expected=a[5]
		surrender=a[2].to_int()
		pending=[a[3].split(";",false),a[4].split(";",false)]
	for t in 2:
		for move in pending[t]:
			var args=move.split(",")
			var applied=b.duel_order(t,args[0],args[1].to_int(),args[2].to_int())
			if args[0]=="cast":
				if t==side:g.skill_feedback(applied)
				elif applied:g.note("对方发动"+Battle.LEGION_SKILLS[leaders[t]].name)
	if surrender>=0:b.won=1-surrender

# Compare canonical combat state once per second and at the end. Exclude
# camera, presentation and local UI state. Refuse divergent matches.
static func fingerprint(b):
	var state=[b.ticks,b.won,b.gold,b.left,b.income,b.towers,b.kills,b.shout,b.rng.state]
	for team in b.team:
		for s in team:state.append([s.id,s.type,roundi(s.hp*100.),roundi(s.x*10.),roundi(s.y*10.),s.strike])
	return str(hash(state))

func after_step(b):
	var signature=fingerprint(b) if b.won>=0 or b.ticks%30==0 else "-"
	if not side:
		link.send("f %d %d %s %s %s"%[b.ticks+int(surrender>=0),surrender,";".join(pending[0]),";".join(pending[1]),signature])
	elif signature!=expected:
		link.error="战斗数据不同步，请确认使用相同版本"
	pending=[[],[]]

func finish():
	reset_vote()
	phase="end"
	confirm_until=0
	held_slot=-1
