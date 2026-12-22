extends SceneTree
const Battle=preload("res://scripts/battle.gd")
var errors=0
func add(b,t,x,y):
	var s=Battle.Soldier.new()
	s.team=t
	s.dir=1 if t==0 else -1
	s.type=0
	s.id=b.serial
	b.serial+=1
	s.x=x
	s.y=y
	s.hp=50000
	s.cap=s.hp
	b.team[t].append(s)
	return s
func check(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1
func trial(t,edge,wall):
	var b=Battle.new()
	b.wave=1
	b.gold=[0,0]
	b.rng.seed=123
	var dir=1-2*t
	var inward=1 if edge==444 else -1
	for j in (7 if wall else 1):
		add(b,t,1600.,edge+inward*j*41).stun=30.
	var s=add(b,t,1600-dir*115,edge)
	var reverse=0
	var drift=0.
	for frame in 150:
		b.advance()
		if (s.x-s.previous.x)*dir<-.001:reverse+=1
		if frame>=60:drift+=absf(s.y-s.previous.y)
	print("y=",edge," wall=",wall," reverse_ticks=",reverse," y_travel_after_2s=",snappedf(drift,.01)," progress=",snappedf((s.x-1600)*dir,.01))
	check(reverse==0 and drift<.01,"jitter")
	if wall:
		check((s.x-1600)*dir<0,"stopped")
		var x=s.x
		b.team[t][0].dead=true
		for frame in 45:b.advance()
		check((s.x-x)*dir>100,"resume")
	else:check((s.x-1600)*dir>100,"pass")
func melee_queue():
	var b=Battle.new()
	b.wave=1
	b.gold=[0,0]
	b.rng.seed=123
	var first=add(b,0,1600.,570.)
	var foe=add(b,1,1676.,570.)
	for i in 6:add(b,0,1554.-46.*i,570.)
	var reverse=0
	for frame in 180:
		b.advance()
		for s in b.team[0]:
			if s.x<s.previous.x-.001:reverse+=1
	check(reverse==0 and first.strike>0 and foe.strike>0,"contact jitter or stalled attacks")
	check(first.x==1600. and first.y==570.,"front line displaced")
	print("melee_queue reverse_ticks=",reverse," strikes=",first.strike,"/",foe.strike)

func _initialize():
	melee_queue()
	for wall in [true,false]:
		trial(0,444,wall)
		trial(1,701,wall)
	quit(errors)