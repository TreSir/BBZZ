extends SceneTree
const Rules=preload("res://scripts/battle.gd")
var errors=0
func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1
func _initialize():
	var b=Rules.new()
	b.start()
	b.gold[0]=5000
	b.press(4)
	for j in 30:b.advance()
	var before=b.bought[0]
	for j in 30:b.advance()
	expect(b.bought[0]-before==20,"20 recruits per second after hold delay")
	b.release()
	before=b.bought[0]
	for j in 6:b.advance()
	expect(b.bought[0]==before,"release stops repeating")
	b=Rules.new()
	b.start()
	b.rng.seed=71
	b.press(0)
	for j in 8:b.advance()
	expect(b.history[0].slice(0,4)==[4,0,0,0] and b.gold[0]==360 and b.income[0]==636 and b.left[0]==52,"4 shields")
	b.press(2)
	for j in 8:b.advance()
	expect(b.history[0].slice(0,4)==[4,0,4,0] and b.gold[0]==60 and b.income[0]==668 and b.left[0]==44,"4 mages")
	b.release()
	for j in 883:b.advance()
	expect(b.ticks==899 and b.gold[0]==60,"no trickle")
	b.advance()
	expect(b.wave==2 and b.ticks==900 and b.gold[0]==728 and b.left[0]==60 and not b.pressed,"30s exact, no interest, hold")
	b.press(3)
	b.advance()
	expect(b.gold[0]==608 and b.income[0]==676 and b.left[0]==57,"restart")
	b.left[0]=1
	for j in 30:b.advance()
	expect(b.gold[0]==608,"population gate")
	b.press(1)
	b.advance()
	expect(b.gold[0]==578 and b.left[0]==0,"cheaper fallback")
	b=Rules.new()
	b.start()
	b.press(3)
	var s=b.team[0][0]
	b.release()
	b.gold[1]=0
	var foe=b.team[1][0]
	b.hurt(foe,9999,s)
	b.cooldown[1]=0.
	b.gold[1]=600
	b.recruit(1)
	b.gold[1]=0
	b.hurt(b.team[1][1],9999,s)
	for j in 359:b.advance()
	expect(s.credit==2 and not s.evo,"survival threshold")
	for j in 2:b.advance()
	expect(s.evo==1 and s.cap==Rules.UNITS[3].hp+50 and b.evolved[0]==1,"evolves once")
	b.press(3)
	b.advance()
	expect(not b.team[0][1].evo,"no inherited evolution")
	b.release()
	b.shout[0]=0.
	expect(b.rally(0) and not b.rally(0),"shout cooldown")
	for j in 151:b.advance()
	expect(s.buff==0. and b.shout[0]>39.,"buff expires")
	b=Rules.new()
	b.start()
	b.press(0)
	b.release()
	b.team=[[],[]]
	b.ticks=17999
	b.wave=20
	b.towers[0]-=1
	b.advance()
	expect(b.won==1 and b.elapsed==600.,"time limit")
	check_wolf()
	check_shield_bash()
	check_legion()
	print("Rules: ",errors," errors")
	quit(errors)

func check_wolf():
	var b=Rules.new()
	b.configure(1,[2,10])
	b.start()
	b.press(10)
	b.release()
	var wolf=b.team[0][0]
	expect(b.history[0][10]==1 and b.left[0]==58 and b.gold[0]==530 and b.income[0]==607,"wolf recruitment")
	var near=b.team[1][0]
	near.x=wolf.x+20.
	near.y=wolf.y
	var foe=Rules.Soldier.new()
	foe.type=1
	foe.team=1
	foe.cap=200.
	foe.hp=80.
	foe.x=wolf.x+76.
	foe.y=wolf.y+55.
	b.team[1].append(foe)
	wolf.focus=weakref(near)
	expect(b.find_enemy(wolf)==foe,"hunt low health over current target")
	wolf.hp=60.
	wolf.target=weakref(foe)
	b.impact(wolf)
	expect(is_equal_approx(foe.hp,30.4) and wolf.hp==60.,"40 percent threshold and no heal before kill")
	b.impact(wolf)
	expect(foe.dead and is_equal_approx(wolf.hp,93.2),"kill heals 20 percent")
	wolf.hp=wolf.cap-1.
	near.hp=1.
	wolf.target=weakref(near)
	b.impact(wolf)
	expect(wolf.hp==wolf.cap,"heal cap")


func check_shield_bash():
	var b=Rules.new()
	b.configure(2,[0])
	b.start()
	b.press(0)
	b.release()
	b.gold[1]=0
	var guard=b.team[0][0]
	var foe=b.team[1][0]
	guard.x=1500.
	foe.x=1570.
	foe.y=guard.y
	foe.cd=30.
	var previous=0
	for tick in 165:
		b.advance()
		if guard.pending:expect(guard.shield_bash==(guard.strike==2),"heavy wind-up before third hit")
		if guard.strike!=previous:
			previous=guard.strike
			expect(guard.shield_bash==(previous==3),"heavy strike only on third contact")
			expect((foe.stun>0.)==guard.shield_bash,"bash and stun agree")
			if previous==4:break
	expect(previous==4,"shield attack returns to normal")


func check_legion():
	for skill in ["ward","renew"]:
		var b=Rules.new()
		b.configure(1,[0,4],skill)
		b.start()
		expect(b.shout[0]==Rules.LEGION_SKILLS[skill].initial,"skill initial delay")
		b.shout[0]=0.
		expect(not b.activate_legion_skill() and b.shout[0]==0.,"no soldiers")
		b.press(0)
		b.release()
		var s=b.team[0][0]
		if skill=="ward":
			expect(b.activate_legion_skill() and not b.activate_legion_skill(),"ward cooldown")
			expect(is_equal_approx(s.barrier,s.cap*.35),"shield ratio")
			var initial=s.barrier
			s.guard_started=s.age
			b.hurt(s,50.,null,true)
			expect(s.hp==s.cap and is_equal_approx(s.barrier,initial-20.),"raised shield before barrier")
			b.hurt(s,s.barrier+14.,null)
			expect(s.hp==s.cap-14. and s.barrier==0.,"overflow")
			b.shout[0]=0.
			b.activate_legion_skill()
			b.press(4)
			b.release()
			expect(b.team[0][1].barrier==0.,"no buff for later spawns")
			s.stun=8.
			for j in 210:b.update_soldier(s,Rules.STEP)
			expect(s.barrier==0.,"shield expires")
		else:
			expect(not b.activate_legion_skill() and b.shout[0]==0.,"no wounded")
			s.hp=s.cap*.5
			expect(b.activate_legion_skill() and is_equal_approx(s.hp,s.cap*.88),"heal ratio")
			b.shout[0]=0.
			expect(b.activate_legion_skill() and s.hp==s.cap,"heal cap")
		expect(b.shout[0]==Rules.LEGION_SKILLS[skill].cooldown,"cooldown")
