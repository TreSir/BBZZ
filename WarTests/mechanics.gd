extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Tower=Battle.Tower
const Units=Battle.Units
var errors=0
var events=[]
func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func _initialize():
	expect(Units.validate().is_empty(),"balance tables")
	var old=Units.ECONOMY["0"].cost
	Units.ECONOMY["0"].cost=-1
	expect("economy.0.cost" in Units.validate(),"invalid price rejected")
	Units.ECONOMY["0"].cost=old
	expect(Units.damage(2,0)>Units.damage(2,4),"magic vs heavy")
	expect(is_equal_approx(Units.damage(5,3),Units.damage(5,0)*1.6),"size independent of armor")
	expect(Units.damage(1,2)>Units.damage(1,0),"assault vs caster")
	var slots=[9,4,5,3,1,2,8,0]
	expect(Tower.composition(4,slots)=={"defense":1,"breakthrough":2,"suppression":3,"utility":0},"reserves do not contribute")
	expect(Tower.composition(1,slots)=={"defense":2,"breakthrough":2,"suppression":3,"utility":1},"full formation")
	expect(Units.traits_for(Battle.UNITS[5])==["中距离","反大型"] and "进化" in Units.traits_for(Battle.UNITS[3]),"secondary traits")
	var t=Tower.new()
	t.save_path="user://eight_slots_fixture.cfg"
	var cfg=ConfigFile.new()
	cfg.set_value("army","last",[10,10,43,-1,9,8,7,6,5,4,3,2,1,0])
	cfg.set_value("army","1",range(10))
	cfg.set_value("army","skill_1","ward")
	cfg.set_value("progress","open",11)
	cfg.save(t.save_path)
	t.restore()
	expect(t.roster==[10,9,8,7,6,5,4,3] and t.saves[1]==range(8) and t.unlocked==11,"old save order and progress")
	t.load_preset(1)
	t.toggle(10)
	expect(t.equipped()=="ward" and t.roster.size()==8,"full preset")
	expect(Tower.deployed(4,t.roster)==range(6) and Tower.deployed(5,t.roster)==range(8),"reserve independent of saved slots")
	var b=Battle.new()
	b.configure(4,t.roster,"bastion",[{"team":0,"stat":"health","tag":"front","delta":.2},{"team":0,"stat":"health","tag":"front","delta":.3}])
	b.combat_event.connect(func(kind,_s,_t,_v):events.append(kind))
	b.start()
	b.press(6)
	expect(not b.pressed and b.gold[0]==600,"reserve cannot be bought")
	b.press(0)
	b.release()
	var guard=b.team[0][0]
	b.press(1)
	b.release()
	var fox=b.team[0][1]
	fox.x=950
	expect(guard.cap==roundi(Battle.UNITS[0].hp*1.5) and fox.cap==Battle.UNITS[1].hp,"additive tagged modifiers")
	b.shout[0]=0.
	expect(not b.activate_legion_skill() and not b.activate_legion_skill(Vector2(3200,520)) and b.shout[0]==0,"no point or empty field")
	expect(b.activate_legion_skill(Vector2(guard.x,guard.y)) and guard.barrier>0 and fox.barrier==0,"point radius")
	var money=b.gold[0]
	var income=b.income[0]
	for i in 7:
		var foe=Battle.Soldier.new()
		foe.team=1
		foe.type=7
		foe.hp=1.
		b.hurt(foe,5.,guard if i>0 else null)
		b.hurt(foe,5.,guard)
	expect(events.count("kill")==7 and events.count("drop")==5 and b.gold[0]==money,"paid kills only and per-wave cap")
	for n in Battle.PICKUP_TICKS-1:b.advance()
	expect(b.gold[0]==money,"delayed pickup")
	b.advance()
	expect(events.count("pickup")==5 and b.gold[0]==money+60 and b.income[0]==income,"no extra income")
	b.payday()
	expect(b.drops_this_wave==0 and b.gold[0]==money+60+income,"reset loot allowance")
	print("Mechanics errors: ",errors)
	quit(errors)
