extends SceneTree
const B=preload("res://scripts/battle.gd")
var b
var d
var side
var errors=0

func check(ok,message):
	if not ok:
		errors+=1
		push_error(message+" side="+str(side))

func reset():
	b=B.new()
	b.wave=1
	b.automatic_enemy=false
	b.gold=[0,0]
	b.rng.seed=711

func unit(id,offset,y=0.,enemy=false):
	var s=B.Soldier.new()
	s.type=id
	s.id=b.serial
	b.serial+=1
	s.team=1-side if enemy else side
	s.dir=1-2*s.team
	s.x=1800.+d*offset
	s.y=565.+y
	s.ranged=B.UNITS[id].reach>200.
	s.hp=2000.
	s.cap=s.hp
	b.team[s.team].append(s)
	return s

func shield():
	reset()
	var goat=unit(0,0.)
	var other=unit(0,20.,45.)
	var friend=unit(6,-140.)
	var forward=unit(4,50.)
	var outside=unit(1,-120.,-100.)
	var rabbit=unit(6,310.,0.,true)
	var owl=unit(2,310.,0.,true)
	b.advance()
	check(goat.guarding() and other.guarding(),"guard activation")
	check(is_equal_approx(b.hurt(goat,100.,rabbit,true),40.),"shield self")
	check(is_equal_approx(b.hurt(friend,100.,rabbit,true),70.),"aura cannot stack")
	check(b.hurt(forward,100.,rabbit,true)==100. and b.hurt(outside,100.,rabbit,true)==100.,"behind only")
	check(b.hurt(goat,100.,owl,true)==100. and b.hurt(friend,100.,rabbit)==100.,"magic and melee bypass")
	for i in 90:b.advance()
	check(not goat.guarding() and b.hurt(goat,100.,rabbit,true)==100.,"shield expires")
	for i in 137:b.advance()
	check(goat.guarding(),"shield repeats")

func swarm():
	reset()
	var mouse=unit(4,0.)
	var front=unit(4,76.)
	var foe=unit(0,130.,0.,true)
	b.index_allies(side)
	check(not b.can_throw(mouse,foe),"no two-mouse volley")
	var helper=unit(4,-14.,-45.)
	var wall=unit(0,65.,26.)
	b.index_allies(side)
	check(b.can_throw(mouse,foe),"pack")
	front.x=mouse.x
	check(b.can_throw(mouse,foe),"mixed pin")
	wall.dead=true
	check(not b.can_throw(mouse,foe),"no pin")
	front.x+=76.*d
	foe.stun=2.
	front.cd=2.
	helper.cd=2.
	for i in 8:b.advance()
	check(mouse.throwing and b.bolts.size()==1 and foe.hp==foe.cap,"travel")
	helper.dead=true
	mouse.dead=true
	for i in 14:b.advance()
	check(is_equal_approx(foe.cap-foe.hp,B.Units.damage(4,0)*B.Units.PERKS.snow_power),"released ball survives thrower")
	front.cd=0.
	b.advance()
	check(not front.throwing,"back to melee")
	reset()
	for i in 3:
		var rat=unit(4,0.,i*32.)
		rat.x=(B.WORLD-B.GATE-110. if side==0 else B.GATE+110.)
	b.defense=[5.,5.]
	for i in 10:b.advance()
	check(b.bolts.is_empty() and b.towers[1-side]==B.BASE,"no ranged siege")

func elephant():
	reset()
	var beast=unit(9,0.)
	var foe=unit(4,520.,0.,true)
	foe.stun=12.
	var start=foe.x
	for i in 168:b.advance()
	check(beast.rush_used and beast.strike==1,"charge replaces first attack")
	check((foe.x-start)*d>30. and is_equal_approx(foe.cap-foe.hp,B.Units.damage(9,4)),"push and damage")
	for i in 150:b.advance()
	check(beast.strike>=3 and (foe.x-start)*d>80.,"third hit stomp")
	reset()
	beast=unit(9,0.)
	beast.momentum=B.Units.PERKS.rush_distance
	var pike=unit(5,148.,0.,true)
	for i in 12:b.advance()
	check(beast.rush_used and beast.stun>0. and beast.rush_time<0. and beast.brace_until==0.,"pike interrupt")
	check(pike.hp==pike.cap,"interrupted attack cancelled")
	reset()
	beast=unit(9,0.)
	beast.momentum=B.Units.PERKS.rush_distance
	unit(0,148.,0.,true)
	b.advance()
	b.displace(beast,40.,1.)
	check(is_equal_approx(beast.stun,.35) and is_equal_approx(beast.x,1814.),"resistance")
	reset()
	beast=unit(9,0.)
	beast.rank_scale=B.Encounter.BOSS.scale
	beast.momentum=B.Units.PERKS.rush_distance
	unit(0,148.,0.,true)
	b.advance()
	check(beast.rush_time<0.,"boss cannot rush")
	reset()
	beast=unit(9,0.)
	unit(4,120.,0.,true)
	b.advance()
	check(beast.pending and beast.rush_time<0.,"no momentum")

func _initialize():
	for i in 2:
		side=i
		d=1-2*i
		shield()
		swarm()
		elephant()
	print("Frontline rule errors ",errors)
	quit(errors)
