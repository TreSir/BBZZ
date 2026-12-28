extends SceneTree
const Battle=preload("res://scripts/battle.gd")
var failures=0

func expect(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize():
	for level in [3,6,9,12,15,18,21,24]:
		var b=Battle.new()
		b.configure(level,[0,2,5],"bastion",[],["bastion"])
		var events=[]
		b.combat_event.connect(func(kind,_source,_target,_value):events.append(kind))
		b.start()
		var e=b.encounter
		for i in 60:
			if e.unit:break
			b.advance()
		var s=e.unit
		expect(s!=null and s.team==1 and s.rank_scale>1.,"promote %s"%level)
		if not s:continue
		b.press(0)
		b.release()
		var guard=b.team[0][0]
		guard.x=s.x-100.
		guard.y=s.y
		e.advance(b,Battle.STEP)
		expect(e.wind>0. and events.count("warning")==1,"warning")
		var before=guard.hp
		guard.x-=400.
		for i in 60:e.advance(b,Battle.STEP)
		expect(guard.hp==before and events.count("impact")==1,"locked telegraph can miss")
		if e.boss:
			b.damage_crystal(guard,500)
			expect(b.towers[1]==b.BASE,"crystal sealed")
			b.hurt(s,s.cap*.5,guard)
			b.hurt(s,1.,guard)
			expect(e.phase==2 and events.count("phase")==1 and s.control_factor<.5,"one rampage")
		guard.x=s.x-80.
		e.delay=0.
		e.advance(b,Battle.STEP)
		expect(e.wind>0.,"new warning")
		for i in 60:e.advance(b,Battle.STEP)
		expect(guard.hp<before and e.hit_count==1,"area damage")
		e.delay=0.
		e.advance(b,Battle.STEP)
		b.hurt(s,100000.,guard)
		expect(e.wind==0. and events.count("commander_down")==1,"death cancels cast")
		b.damage_crystal(guard,100)
		expect(b.towers[1]==b.BASE-100-(850 if e.boss else 0),"one breach")
		b.payday()
		b.cooldown[1]=0.
		b.selected[1]=s.type
		b.recruit(1)
		expect(events.count("promote")==1 and b.team[1].back().rank_scale==1.,"no recurring boss")
	for key in Battle.Commanders.DATA:
		var b=Battle.new()
		b.configure(1,[0,2],key,[],[key])
		b.start()
		b.press(0)
		b.press(2)
		b.release()
		expect(b.legion_skill==key and b.leaders[0]==key,"active equipped")
		expect(b.team[0][0].cap==roundi(Battle.UNITS[0].hp*(1.12 if key=="rally" else 1.)),"front passive")
		expect(is_equal_approx(b.team[0][1].strength,1.1 if key=="bastion" else 1.),"range passive")
		expect(b.cannon_power[0]==(80 if key=="ward" else 64) and b.cannon_power[1]==64,"cannon passive")
		var money=b.gold[0]
		b.payday()
		expect(b.gold[0]==money+617+(45 if key=="renew" else 0),"pay passive")
	print("Encounter and commander errors: ",failures)
	quit(failures)
