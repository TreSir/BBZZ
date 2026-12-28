extends SceneTree
const Battle=preload("res://scripts/battle.gd")
var b
var failures=0

func check(ok,label):
	if not ok:
		push_error(label)
		failures+=1

func field():
	b=Battle.new()
	b.wave=1
	b.automatic_enemy=false

func unit(kind,x,side=0):
	var actor=Battle.Soldier.new()
	actor.team=side
	actor.dir=1 if side==0 else -1
	actor.type=kind
	actor.x=x
	actor.y=550.
	actor.cap=500.
	actor.hp=actor.cap
	actor.stun=10.
	actor.id=b.serial
	b.serial+=1
	b.team[side].append(actor)
	return actor

func bounce():
	field()
	var gunner=unit(11,1200.)
	var front=unit(0,1500.,1)
	var rear=[]
	for i in 5:rear.append(unit(6,1636.+i,1))
	var outside=unit(6,1800.,1)
	gunner.strike=2
	gunner.special_attack=true
	gunner.target=weakref(front)
	b.impact(gunner)
	gunner.dead=true
	front.dead=true
	for i in 22:
		b.advance()
		if b.fuses.size():break
	check(b.fuses.size()==1,"round survives first target and caster")
	front.x+=210.
	for i in Battle.BOUNCE_TICKS-1:b.advance()
	check(rear[0].hp==500. and b.fuses.size()==1,"no early detonation")
	b.advance()
	check(b.fuses.is_empty() and outside.hp==500.,"fixed landing point")
	check(rear.filter(func(a):return a.hp<500.).size()==4,"four-target limit")

func chorus():
	field()
	var frog=unit(12,1300.)
	var duet=unit(12,1310.)
	var guard=unit(0,1520.,1)
	var mage=unit(2,1400.)
	var bow=unit(6,1320.)
	var far=unit(3,940.)
	var old=unit(3,1350.)
	b.remember_hit(far,guard,200.,false)
	b.remember_hit(old,guard,200.,false)
	old.contact_at=-2.2
	b.remember_hit(mage,guard,100.,true)
	b.remember_hit(bow,guard,40.,true)
	b.remember_hit(frog,guard,200.,true)
	b.borrow_hit(frog)
	b.borrow_hit(duet)
	b.borrow_hit(frog)
	check(b.bolts.size()==2,"expires, respects range, never reuses a hit")
	check(b.bolts[0][0]==mage and b.bolts[0][2]==62.,"strongest first, bounded")
	check(b.bolts[1][0]==bow and b.bolts[1][2]==32.,"second unique hit")
	guard.guard_started=0.
	for i in Battle.ECHO_TICKS-1:b.advance()
	check(guard.hp==500.,"echo delay")
	b.advance()
	check(is_equal_approx(guard.hp,500.-62.-32.*(1.-Battle.Units.PERKS.guard_self)),"magic bypasses guard, arrows do not")
	b.borrow_hit(frog)
	check(b.bolts.is_empty(),"no recursive echo")
	b.remember_hit(mage,guard,80.,true)
	guard.dead=true
	b.borrow_hit(frog)
	check(b.bolts.is_empty(),"skip dead target")

func secondary():
	field()
	var frog=unit(12,1300.)
	var lance=unit(5,1450.)
	var beast=unit(9,1500.,1)
	b.remember_hit(lance,beast,40.,false)
	b.borrow_hit(frog)
	for i in Battle.ECHO_TICKS-1:b.advance()
	beast.rush_time=.1
	b.advance()
	check(beast.hp==468. and beast.rush_time>=0.,"borrow damage without interrupt")
	for k in [11,12]:
		var actor=unit(k,3260.)
		actor.strike=2
		actor.special_attack=true
		b.impact(actor)
		check(actor.strike==2 and b.bolts.back()[1]==null and b.bolts.back().size()==5,"siege does not consume combo")

func _initialize():
	bounce()
	chorus()
	secondary()
	print("Festival rules errors ",failures)
	quit(failures)
