extends SceneTree

const B=preload("res://scripts/battle.gd")
var b
var failures=0

func check(ok,what):
	if not ok:
		printerr("FAIL ",what)
		failures+=1

func field():
	b=B.new()
	b.automatic_enemy=false
	b.wave=1
	b.allowed=range(B.UNITS.size())
	b.rng.seed=701

func unit(side,k,x):
	b.gold[side]=1000
	b.left[side]=60
	b.cooldown[side]=0.
	b.pressed=true
	b.selected[side]=k
	b.recruit(side)
	b.release()
	var s=b.team[side].back()
	s.x=x
	s.y=550.
	s.cd=90.
	return s

func frost():
	field()
	var caster=unit(0,13,1200.)
	var tank=unit(1,9,1450.)
	for i in 7:
		caster.x+=1
		b.pool_at(caster,tank)
	check(tank.chilled and b.frost_zones[0].size()==6,"pool cap")
	check(is_equal_approx(b.hurt(tank,50.,caster),60.),"single multiplier for overlapping pools")
	tank.control_factor=.5
	check(is_equal_approx(b.hurt(tank,50.,caster),60.),"resistance affects movement only")
	b.index_allies(1)
	var before=tank.x
	b.update_soldier(tank,B.STEP)
	check(is_equal_approx(before-tank.x,B.UNITS[9].speed*B.STEP*.8),"resistant movement")
	tank.y+=85.
	b.refresh_frost(0)
	check(not tank.chilled,"ellipse edge")
	tank.y-=85.
	b.ticks=89
	b.advance_field()
	check(tank.chilled,"inside active pool")
	b.ticks=90
	b.advance_field()
	check(not tank.chilled and b.frost_zones[0].is_empty(),"3s lifetime")
	caster.strike=2
	b.impact(caster)
	check(caster.strike==2 and b.bolts.back().size()==5,"siege preserves charge")

func spikes():
	field()
	var guard=unit(0,14,1400.)
	var other=unit(1,14,1450.)
	b.hurt(guard,1.,other,true,false,true)
	b.hurt(guard,1.,other,false,true,true)
	check(other.hp==other.cap,"ranged / echo immune to retaliation")
	b.hurt(guard,1.,other,false,false,true)
	check(other.stun>0. and other.hp<other.cap and guard.stun==0.,"one retaliation without recursion")
	check(is_equal_approx(b.healing(other,10.),4.),"anti-heal")
	var hp=other.hp
	b.ticks=179
	b.hurt(guard,1.,other,false,false,true)
	check(other.hp==hp,"cooldown")
	b.elapsed=6.
	check(b.healing(other,10.)==10.,"toxin expiry")
	b.ticks=180
	b.hurt(guard,1.,other,false,false,true)
	check(other.hp<hp,"cooldown rearmed")
	other.target=weakref(guard)
	b.impact(other)
	check(guard.toxic_until==9.,"normal hit applies toxin")
	field()
	guard=unit(0,14,1500.)
	var back=unit(0,6,1430.)
	var assassin=unit(1,7,1640.)
	check(b.find_enemy(assassin)==back and assassin.stun>0. and assassin.hp<assassin.cap,"blink triggers guard")

func summons():
	field()
	var cat=unit(0,15,1200.)
	var foe=unit(1,3,1400.)
	var budget=[b.gold[0],b.left[0],b.income[0],b.bought[0]]
	for i in 15:b.advance()
	check(not cat.wisps,"first call delay")
	b.advance()
	check(cat.wisps==1 and b.team[0].back().summoned,"first call at .5s")
	check(budget==[b.gold[0],b.left[0],b.income[0],b.bought[0]],"free summon")
	var pet=b.team[0].back()
	pet.x=foe.x
	b.hurt(pet,100.,foe)
	check(foe.hp<foe.cap and not foe.credit and not b.kills[1] and not cat.wisps,"burst and no farm")
	b.ticks=cat.next_call
	b.advance_field()
	pet=b.team[0].back()
	pet.x=foe.x
	var hp=foe.hp
	b.hurt(cat,5000.,foe)
	check(pet.orphaned and pet.expires-b.ticks==45,"fade after owner loss")
	b.ticks+=45
	b.advance_field()
	check(pet.dead and foe.hp==hp and not b.wisp_count[0],"orphan does not explode")
	field()
	cat=unit(0,15,1200.)
	b.summon(cat)
	pet=b.team[0].back()
	var victims=[]
	for i in 5:victims.append(unit(1,9,pet.x))
	b.hurt(pet,100.,victims[0])
	check(is_equal_approx(victims[0].cap-victims[0].hp,41.2) and victims[3].hp<victims[3].cap and victims[4].hp==victims[4].cap,"four targets maximum, heavy multiplier")
	b.summon(cat)
	pet=b.team[0].back()
	hp=victims[0].hp
	cat.next_call=999
	b.ticks=300
	b.advance_field()
	check(pet.dead and hp==victims[0].hp and not cat.wisps,"natural expiry")
	field()
	var cats=[]
	for i in 7:cats.append(unit(0,15,1200.))
	unit(1,6,1400.)
	for t in [0,15,165,166]:
		b.ticks=t
		b.advance_field()
	check(b.wisp_count[0]==12 and cats[0].wisps==2 and cats[6].wisps==1,"team and owner caps")
	b.dismiss(b.team[0].back(),false)
	b.advance_field()
	check(b.wisp_count[0]==12 and cats[5].wisps==2,"resume after cap")

func wisp_interactions():
	field()
	var cat=unit(1,15,1400.)
	var medic=unit(1,8,1400.)
	var wolf=unit(0,10,1320.)
	wolf.hp=wolf.cap*.5
	b.loot={"limit":5,"tag":"caster","gold":60}
	b.summon(cat)
	var pet=b.team[1].back()
	pet.hp=1.
	b.heal(medic)
	check(pet.hp==1.,"healer skips wisps")
	pet.target=weakref(wolf)
	b.impact(pet)
	check(not pet.last_contact,"no echo of pet attack")
	var hp=wolf.hp
	wolf.target=weakref(pet)
	b.impact(wolf)
	check(pet.dead and is_equal_approx(hp-wolf.hp,20.*B.Units.MATRIX.magic[B.UNITS[10].armor]),"no wolf healing")
	check(b.drops.is_empty() and not b.kills[0],"no loot or kill points")
	b.summon(cat)
	pet=b.team[1].back()
	var towers=b.towers.duplicate()
	b.impact(pet)
	check(b.towers[0]==towers[0]-8 and not pet.dead,"pet siege without detonation")

func _initialize():
	frost()
	spikes()
	summons()
	wisp_interactions()
	print("Frost rules errors ",failures)
	quit(int(failures>0))
