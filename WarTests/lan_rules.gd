extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Duel=preload("res://scripts/duel.gd")
var errors=0

func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func _initialize():
	var d=Duel.new()
	d.rosters=[[4,9,13,2],[15,7,1,14]]
	d.leaders=["bastion","renew"]
	expect(not d.valid_order("down,4,-1",1),"other army")
	expect(not d.valid_order("cast,1,0",0),"off-field cast")
	expect(not d.valid_order("add,1,0",0),"unknown command")
	expect(d.valid_order("test,0,-1",1) and not d.valid_order("test,6,-1",1) and not d.valid_order("test,1,0",1),"test bounds and sender")
	expect(not d.link.local("8.8.8.8") and not d.link.local("localhost") and d.link.local("192.168.1.8"),"address filter")
	var games=[Battle.new(),Battle.new()]
	for side in 2:
		var b=games[side]
		b.configure_duel(side,d.rosters,d.leaders,721)
		b.start()
		expect(b.allowed==d.rosters[side] and b.legion_skill==d.leaders[side],"perspective")
		expect(b.gold==[600,600] and b.income==[600,645],"commander")
		expect(not b.duel_order(1,"down",4) and not b.duel_order(0,"down",15),"locked roster")
		for i in 365:b.advance()
		expect(b.bought==[0,0],"no bots")
		b.duel_order(0,"down",9)
		b.duel_order(0,"up")
		b.duel_order(1,"down",14)
		b.duel_order(1,"up")
		var tank=b.team[0][0]
		expect(b.duel_order(0,"cast",int(tank.x),int(tank.y)) and tank.barrier>0.,"targeted shield")
		expect(not b.duel_order(0,"cast",int(tank.x),int(tank.y)),"cooldown")
		expect(not b.duel_order(1,"cast",-1,-1),"full hp")
		b.hurt(b.team[1][0],10.,tank)
		expect(b.duel_order(1,"cast",-1,-1),"guest healing")
		b.duel_order(0,"down",4)
		b.duel_order(1,"down",15)
	for i in 3000:
		for b in games:
			if i==120:b.duel_order(1,"up")
			if i==200:b.duel_order(0,"up")
			if i==600:b.duel_order(0,"down",13)
			if i==700:b.duel_order(1,"down",7)
			b.advance()
		if i%30==0:expect(Duel.fingerprint(games[0])==Duel.fingerprint(games[1]),"lockstep "+str(i))
	expect(games[0].wave>=2,"payday")
	for side in 2:
		var b=Battle.new()
		b.configure_duel(side,d.rosters,d.leaders,721)
		b.start()
		b.duel_order(side,"down",d.rosters[side][0])
		var soldier=b.team[side][0]
		soldier.hp=1.
		b.towers=[1,1]
		b.shout=[7.,7.]
		b.left=[2,2]
		b.gold=[0,0]
		for action in Battle.TestAction.size():
			expect(b.duel_order(side,"test",action),"test action")
		expect(b.gold[side]==1000+b.income[side] and b.gold[1-side]==0,"own gold")
		expect(b.towers[side]==b.BASE and b.towers[1-side]==1,"own crystal")
		expect(b.shout[side]==0. and b.shout[1-side]==7.,"own cooldown")
		expect(b.left[side]==b.FOOD and b.left[1-side]==2 and soldier.hp==soldier.cap,"own troops")
	print("LAN rules errors ",errors)
	quit(errors)
