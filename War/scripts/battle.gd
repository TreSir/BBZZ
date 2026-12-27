extends RefCounted
const Tower=preload("res://scripts/tower.gd")
const ROLES=["重盾前排","突击近战","连锁法术","大型群攻","集群近战","反大型","弓箭射手","后排刺客","群体治疗","大型攻城","残血猎手"]
const SKILLS=["盾墙","突击","星弹连锁","狂暴进化","鼠群壮胆","破甲突刺","疾风连射","影遁","生命祈愿","践踏与破城","嗜血追猎"]
const CRYSTAL_RANGE=490.
const CRYSTAL_POWER=64
const CRYSTAL_RATE=1.15
signal event(kind,source,other,value)
# Damage by target armour (light / heavy). The last field is structure damage.
const UNITS=[
	{"name":"山羊盾卫","desc":"抵挡四成远程伤害，每三击眩晕敌人。","cost":60,"gain":9,"food":2,"armor":1,"hp":310,"power":[26,15],"rate":1.25,"speed":124,"reach":76,"wind":.25,"size":82,"siege":14},
	{"name":"狐面剑士","desc":"移速快，突进首击增伤，擅长追击法师。","cost":30,"gain":6,"food":1,"armor":0,"hp":112,"power":[24,10],"rate":.94,"speed":169,"reach":64,"wind":.24,"size":86,"siege":11},
	{"name":"星羽法师","desc":"远程破重甲，每第三发星弹连锁两人。","cost":75,"gain":8,"food":2,"armor":0,"hp":103,"power":[24,51],"rate":1.42,"speed":116,"reach":336,"wind":.30,"size":72,"siege":21},
	{"name":"小雪怪","desc":"存活 12 秒并参与 2 次击杀，进化为狂暴雪怪。","cost":120,"gain":8,"food":3,"armor":1,"hp":384,"power":[53,35],"rate":1.55,"speed":130,"reach":98,"wind":.42,"size":115,"siege":48},
	{"name":"雪球鼠","desc":"附近每多一只友方雪球鼠，攻速提高 5%，最多提高 30%。","cost":20,"gain":4,"food":1,"armor":0,"hp":72,"power":[14,6],"rate":.97,"speed":152,"reach":59,"wind":.21,"size":56,"siege":7},
	{"name":"冰角鹿枪兵","desc":"可隔着友军突刺，对雪怪和巨象额外造成 60% 伤害。","cost":45,"gain":7,"food":1,"armor":0,"hp":116,"power":[19,24],"rate":1.24,"speed":122,"reach":155,"wind":.27,"size":95,"siege":10},
	{"name":"雪兔弓手","desc":"远射压制轻甲，每第四次攻击敌兵时连续射出三箭。","cost":65,"gain":8,"food":2,"armor":0,"hp":98,"power":[23,9],"rate":1.02,"speed":122,"reach":389,"wind":.23,"size":82,"siege":11},
	{"name":"暗影鼬","desc":"首次接战越过前排突袭附近的法师、弓手或灵羊，首击增伤。","cost":90,"gain":8,"food":2,"armor":0,"hp":152,"power":[43,15],"rate":.86,"speed":175,"reach":72,"wind":.19,"size":75,"siege":10},
	{"name":"铃兰灵羊","desc":"每 3 秒治疗附近最虚弱的友军及两名同伴，重复治疗效果递减。","cost":100,"gain":8,"food":3,"armor":0,"hp":143,"power":[8,5],"rate":1.5,"speed":114,"reach":240,"wind":.29,"size":83,"siege":5},
	{"name":"冰川巨象","desc":"每第三击践踏并击退敌群。对水晶造成三倍攻城伤害。","cost":300,"gain":12,"food":6,"armor":1,"hp":936,"power":[77,69],"rate":1.84,"speed":85,"reach":126,"wind":.51,"size":148,"siege":50},
	{"name":"幽牙猎狼","desc":"优先扑咬生命≤40% 的近敌，增伤 60%，击杀回复 20% 最大生命。","cost":70,"gain":7,"food":2,"armor":0,"hp":166,"power":[31,16],"rate":.88,"speed":185,"reach":78,"wind":.22,"size":85,"siege":10}]
const WORLD=3680.
const VIEW=1600.
const GATE=226.
const BASE=3400
const PERIOD=30.
const FOOD=60
const TRAIN=.05
const HOLD_DELAY=.16
const ENEMY_TRAIN=.5
const MAX_INCOME=2400
const TIME_LIMIT=600.
const LEGION_SKILLS=preload("res://scripts/legion_skills.gd").DATA
const SHOUT_CD=LEGION_SKILLS.rally.cooldown
var legion_skill="rally"

func activate_legion_skill():
	if not wave or won>=0 or shout[0]>.00001:return false
	if legion_skill=="rally":return rally(0)
	var data=LEGION_SKILLS[legion_skill]
	var affected=false
	for s:Soldier in team[0]:
		if s.dead:continue
		match legion_skill:
			"ward":
				s.barrier_max=s.cap*data.ratio
				s.barrier=s.barrier_max
				s.barrier_time=data.duration
			"renew":
				if s.hp>=s.cap:continue
				s.hp=minf(s.cap,s.hp+s.cap*data.ratio)
				s.renew_time=data.visual_time
		affected=true
	if affected:shout[0]=data.cooldown
	return affected

const STEP=1./30.
const FOOT_X=46.
const FOOT_Y=24.
const TOP=444.
const BOTTOM=701.
class Soldier:
	var team:int
	var type:int
	var ranged:=false
	var id:int
	var row:int
	var x:float
	var hp:float
	var cap:float
	var cd:=0.0
	var wind:=0.0
	var target:WeakRef
	var action:=0.0
	var step:=0.0
	var previous_step:=0.0
	var walk:=false
	var pass_y:=-1.
	var pass_until:=-INF
	var retry_at:=0
	var stun:=0.0
	var strike:=0
	var shield_bash:=false
	var evo:=0
	var leap:=true
	var dir:int
	var dead:=false
	var flash:=0.0
	var y:float
	var pending:=false
	var special_attack:=false
	var siege_attack:=false
	var age:=0.
	var assists:={}
	var credit:=0
	var buff:=0.
	var barrier:=0.
	var barrier_max:=0.
	var barrier_time:=0.
	var barrier_flash:=0.
	var renew_time:=0.
	var focus:WeakRef
	var scan:=0.
	var prayer:=0.
	var treated:=-10.
	var surround:=0
	var lock:WeakRef
	var previous:=Vector2.ZERO
	var strength:=1.
var wave=0
var remaining=PERIOD
var elapsed=0.
var ticks=0
var team=[[],[]]
var towers=[BASE,BASE]
var gold=[600,600]
var income=[600,600]
var left=[FOOD,FOOD]
var selected=[-1,0]
var pressed=false
var cooldown=[0.,0.]
var repeat_span=TRAIN
var bought=[0,0]
const SLOTS=Tower.SLOTS
static func blank_roster():
	var roster=[]
	roster.resize(UNITS.size())
	roster.fill(0)
	return roster
var history=[blank_roster(),blank_roster()]
var level=1
var route=Tower.STAGES[0].plan
var route_index=0
var cannons=[]
var allowed=Tower.DEFAULT.duplicate()
var ai_timer=0.
var evolved=[0,0]
var kills=[0,0]
var shout=[18.,18.]
var won=-1
var serial=0
var bolts=[]
var defense=[0.,0.]
var rng=RandomNumberGenerator.new()
# A strip and its two neighbours contain every possible contact.
const STRIP=128.
var nearby=[]

func _init():
	for i in ceili(WORLD/STRIP)+2:nearby.append([])

func index_allies(t:int):
	for strip in nearby:strip.clear()
	for s:Soldier in team[t]:
		var i=floori(s.x/STRIP)
		nearby[i].append(s)
		nearby[i+1].append(s)
		nearby[i+2].append(s)

func allies_at(x):
	return nearby[floori(x/STRIP)+1]

func configure(floor_id:int,roster:Array,skill:String=""):
	level=floor_id
	var stage=Tower.stage(level)
	route=stage.plan
	legion_skill=skill if LEGION_SKILLS.has(skill) else "rally"
	shout[0]=LEGION_SKILLS[legion_skill].initial
	allowed=roster.duplicate()
	gold[1]=Tower.funds(level)
	income[1]=mini(MAX_INCOME,Tower.funds(level))

func start():
	if wave or won>=0:return
	wave=1
	think()
	recruit(1)

func press(k):
	if not wave or k<0 or k>=UNITS.size() or not allowed.has(k) or won>=0:return
	selected[0]=k
	pressed=true
	# An explicit tap is a new order. TRAIN only spaces repeats during a hold.
	cooldown[0]=0.
	recruit(0)
	if cooldown[0]>0.:
		repeat_span=HOLD_DELAY
		cooldown[0]=HOLD_DELAY

func release():
	pressed=false

func affordable(t,k):
	return k>=0 and gold[t]>=UNITS[k].cost and left[t]>=UNITS[k].food

func payday():
	wave+=1
	remaining=PERIOD
	history=[blank_roster(),blank_roster()]
	for t in 2:
		left[t]=FOOD
		gold[t]+=income[t]
		bought[t]=0
	ai_timer=0.
	route_index=0
	event.emit("pay",null,null,income[0])

func think():
	# A visible, per-stage tactic. Never inspect the player's selected slot.
	if gold[1]<20 or not left[1]:return
	for offset in route.size():
		var j=(route_index+offset)%route.size()
		if affordable(1,route[j]):
			selected[1]=route[j]
			route_index=(j+1)%route.size()
			return

func recruit(t):
	var k=selected[t]
	if (t==0 and not pressed) or cooldown[t]>.00001 or not affordable(t,k):return
	var data=UNITS[k]
	gold[t]-=data.cost
	left[t]-=data.food
	income[t]=mini(MAX_INCOME,income[t]+data.gain)
	if t==0:
		repeat_span=TRAIN
		cooldown[t]+=TRAIN
	else:cooldown[t]=ENEMY_TRAIN
	history[t][k]+=1
	var s=Soldier.new()
	s.type=k
	s.ranged=data.reach>200
	s.team=t
	s.dir=1 if t==0 else -1
	s.id=serial
	serial+=1
	s.row=[3,1,5,2,4,0,6][(bought[t]+wave-1)%7]
	s.y=451+s.row*41+rng.randf_range(-4,4)
	s.x=GATE if t==0 else WORLD-GATE
	s.previous=Vector2(s.x,s.y)
	s.strength=Tower.strength(level) if t==1 else 1.
	s.cap=roundf(data.hp*s.strength)
	s.hp=s.cap
	s.cd=.15
	team[t].append(s)
	bought[t]+=1
	event.emit("spawn",s,null,0)

func rally(t):
	if not wave or shout[t]>.00001 or won>=0 or team[t].is_empty():return false
	shout[t]=SHOUT_CD
	for s:Soldier in team[t]:
		s.buff=LEGION_SKILLS.rally.duration
		s.cd*=.5
		event.emit("boost",s,null,0)
	return true

func hurt(s,amount,source,ranged=false):
	if s.dead:return 0.
	if ranged and s.type==0:amount*=.60
	if s.buff>0:amount*=.75
	if s.barrier>0:
		var absorbed=minf(s.barrier,amount)
		s.barrier-=absorbed
		s.barrier_flash=.22
		amount-=absorbed
		if amount<=0.:return 0.
	if source and source.type==3 and not source.evo:
		s.assists[source.id]=weakref(source)
	s.hp-=amount
	s.flash=.105
	if s.hp<=0:
		s.dead=true
		s.target=null
		kills[1-s.team]+=1
		for ref in s.assists.values():
			var a=ref.get_ref()
			if a and not a.dead:a.credit+=1
		event.emit("fall",s,source,0)
	return amount

func damage_crystal(s:Soldier,amount:int):
	var enemy=1-s.team
	towers[enemy]=maxi(0,towers[enemy]-amount)
	event.emit("siege",s,null,amount)

func impact(s:Soldier):
	var target=s.target.get_ref() if s.target else null
	if s.target and not target:return
	var enemy=1-s.team
	var data=UNITS[s.type]
	var scale=s.strength*(1.22 if s.evo else 1.)
	if target==null:
		var dmg=roundi(data.siege*scale*(3 if s.type==9 else 1))
		if s.type in [2,6,8]:
			# A null bolt target means the far crystal. Siege never spends or
			# advances a soldier combo, and a released shot survives its caster.
			var distance=absf((GATE if s.team else WORLD-GATE)-s.x)
			var travel=distance/700.+.08 if s.type==2 else distance/835.+.06
			travel=ceilf(travel/STEP)*STEP
			bolts.append([s,null,dmg,travel,false])
			event.emit("bolt" if s.type==2 else ("arrow" if s.type==6 else "seed"),s,null,travel)
		else:
			damage_crystal(s,dmg)
		return
	if target.dead or absf(target.x-s.x)>data.reach+72:return
	s.strike+=1
	var power=float(data.power[UNITS[target.type].armor])*scale
	if s.type==5 and (target.type==3 or target.type==9):power*=1.60
	if s.type==7 and s.strike==1:power*=1.65
	if s.type==6 or s.type==8:
		var travel=absf(target.x-s.x)/835.+.06
		for i in (3 if s.type==6 and s.strike%4==0 else 1):
			bolts.append([s,target,power,travel+i*.105,false])
			event.emit("arrow" if s.type==6 else "seed",s,target,travel+i*.105)
		return
	if s.type==9 and s.strike%3==0:
		event.emit("stomp",s,target,0)
		var n=0
		for unit:Soldier in team[enemy]:
			if unit.dead or absf(unit.x-target.x)>139 or absf(unit.y-target.y)>105:continue
			if unit!=target:hurt(unit,power*.55,s)
			unit.x=clampf(unit.x+s.dir*(16. if unit.type==9 else 52.),GATE,WORLD-GATE)
			unit.stun=.32
			n+=1
			if n==6:break
	if s.type==2:
		bolts.append([s,target,power,absf(s.x-target.x)/700.+.08,s.strike%3==0])
		event.emit("bolt",s,target,bolts.back()[3])
		return
	if s.type==1:
		if s.strike==1:power*=1.35
		if target.type==2:power*=1.55
	if s.type==0 and s.strike%3==0:
		target.stun=.62
		power*=1.35
	if s.type==3:
		var more=3 if s.evo else 2
		var radius=145. if s.evo else 94.
		for unit in team[enemy]:
			if unit==target or unit.dead:continue
			if absf(unit.x-target.x)<radius and absf(unit.y-target.y)<radius*.8:
				hurt(unit,float(data.power[UNITS[unit.type].armor])*scale*(.56 if s.evo else .44),s)
				more-=1
				if more==0:break
	if s.type==10 and target.hp<=target.cap*.4:
		power*=1.6
		event.emit("rend",s,target,0)
	var dealt=hurt(target,power,s)
	if s.type==10 and target.dead:
		s.hp=minf(s.cap,s.hp+s.cap*.2)
		event.emit("heal",s,s,s.cap*.2)
	event.emit("hit",s,target,roundi(dealt))

func heal(s:Soldier):
	var patient:Soldier
	var low=1.
	for u:Soldier in team[s.team]:
		if u==s or u.dead or u.hp>=u.cap or absf(u.x-s.x)>350. or absf(u.y-s.y)>173.:continue
		var fraction=u.hp/u.cap
		if fraction<low:
			low=fraction
			patient=u
	if not patient:
		s.prayer=.35
		return
	s.prayer=3.
	var group=[patient]
	for u:Soldier in team[s.team]:
		if u==patient or u==s or u.dead or u.hp>=u.cap:continue
		if absf(u.x-patient.x)<148. and absf(u.y-patient.y)<109.:
			group.append(u)
			if group.size()==3:break
	for u:Soldier in group:
		var amount=(46. if u==patient else 26.)*(.35 if elapsed-u.treated<2.4 else 1.)
		u.hp=minf(u.cap,u.hp+amount)
		u.treated=elapsed
		event.emit("heal",u,s,amount)

func find_enemy(s:Soldier)->Soldier:
	if s.lock:
		var locked=s.lock.get_ref()
		if locked and not locked.dead and absf(locked.x-s.x)<220.:return locked
		s.lock=null
	var best:=INF
	var target:Soldier
	var current:Soldier=s.focus.get_ref() if s.focus else null
	for u:Soldier in team[1-s.team]:
		if u.dead:continue
		var dx:=(u.x-s.x)*s.dir
		if dx< -93. or dx>550.:continue
		var score:=absf(dx)+absf(s.y-u.y)*.62
		if u==current:score-=12.
		if s.type==10 and u.hp<=u.cap*.4 and absf(dx)<=UNITS[10].reach and absf(s.y-u.y)<64.:score-=140.
		if score<best:
			best=score
			target=u
	if s.type==7 and target and s.leap and absf(target.x-s.x)<175.:
		s.leap=false
		var far=0.
		for u:Soldier in team[1-s.team]:
			if u.dead or (u.type!=2 and u.type!=6 and u.type!=8):continue
			var gap=(u.x-s.x)*s.dir
			if gap>far and gap<548. and absf(u.y-s.y)<=164.:
				target=u
				far=gap
		if far>0.:
			s.x=target.x-s.dir*61.
			s.y=target.y
			s.lock=weakref(target)
			event.emit("blink",s,target,0)
	if current!=target or (not target and s.focus):s.focus=weakref(target) if target else null
	s.scan=.10 if target else .24
	return target

# Commit to one free lane. If both sides are occupied, queue in place.
func choose_pass(s:Soldier,blocker:Soldier):
	var up=blocker.y-FOOT_Y-4.
	var down=blocker.y+FOOT_Y+4.
	var can_up=up>=TOP
	var can_down=down<=BOTTOM
	for u:Soldier in allies_at(s.x):
		if u==s or u.dead or u==blocker:continue
		var dx:=(u.x-s.x)*s.dir
		if dx< -FOOT_X or dx>FOOT_X+26.:continue
		if u.ranged and not s.ranged:continue
		var y=u.pass_y if u.pass_y>=0. else u.y
		if absf(y-up)<FOOT_Y or absf(u.y-up)<FOOT_Y:can_up=false
		if absf(y-down)<FOOT_Y or absf(u.y-down)<FOOT_Y:can_down=false
		if not can_up and not can_down:return
	if not can_up and not can_down:return
	var prefer_up=s.y<blocker.y or (s.y==blocker.y and s.id%2==0)
	s.pass_y=up if can_up and (prefer_up or not can_down) else down
	s.pass_until=blocker.x*s.dir+FOOT_X

func march(s:Soldier,step_x:float,dt:float,victim:Soldier):
	var blocker:Soldier
	var travel:=step_x
	for u:Soldier in allies_at(s.x):
		if u==s or u.dead or absf(u.y-s.y)>=FOOT_Y:continue
		if u.ranged and not s.ranged:continue
		var dx:=(u.x-s.x)*s.dir
		if dx<0. or (dx==0. and u.id>s.id) or dx>=FOOT_X+travel:continue
		# The oval footprint lets a diagonal neighbour clear the corner.
		var lateral:=(u.y-s.y)/FOOT_Y
		var room:=dx-FOOT_X*sqrt(1.-lateral*lateral)
		if room<travel:
			travel=maxf(room,0.)
			blocker=u
			if travel==0.:break
	if blocker and travel<.1 and s.pass_y<0. and ticks>=s.retry_at:
		s.retry_at=ticks+8
		choose_pass(s,blocker)
	var y0:=s.y
	if s.pass_y>=0.:
		s.y=move_toward(s.y,s.pass_y,dt*84.)
		if s.y==s.pass_y:s.pass_y=-1.
	elif not blocker and victim and s.dir*s.x>=s.pass_until and UNITS[s.type].reach<200 and absf(victim.x-s.x)<245. and absf(victim.y-s.y)>56.:
		s.y=move_toward(s.y,victim.y,dt*58.)
	s.x+=s.dir*travel
	var stride:=maxf(travel,absf(s.y-y0))
	if stride>.1:
		s.step+=stride*.057
		s.walk=true

func update_soldier(s:Soldier,dt:float):
	if s.dead:return
	var data=UNITS[s.type]
	s.flash=maxf(0,s.flash-dt)
	s.stun=maxf(0,s.stun-dt)
	s.buff=maxf(0,s.buff-dt)
	if s.barrier_time>0.:
		s.barrier_time=maxf(0.,s.barrier_time-dt)
		if s.barrier_time<.00001:
			s.barrier_time=0.
			s.barrier=0.
	if s.barrier_flash>0.:s.barrier_flash=maxf(0.,s.barrier_flash-dt)
	if s.renew_time>0.:s.renew_time=maxf(0.,s.renew_time-dt)
	s.age+=dt
	if s.type==3 and s.evo==0 and s.age>=11.999999 and s.credit>=2:
		s.evo=1
		s.cap+=50.
		s.hp+=50.
		evolved[s.team]+=1
		event.emit("evolve",s,null,1)
	s.walk=false
	if s.stun>0:return
	if s.type==8:
		s.prayer-=dt
		if s.prayer<=0:heal(s)
	if s.type==4 and (ticks+s.id)%9==0:
		s.surround=0
		for u:Soldier in allies_at(s.x):
			if u!=s and u.type==4 and not u.dead and absf(u.x-s.x)<124. and absf(u.y-s.y)<108.:
				s.surround+=1
				if s.surround==6:break
	var pace:=(1.35 if s.buff>0 else 1.)*(1.15 if s.evo else 1.)
	var tick:=dt*pace
	s.cd-=tick*(1.+.05*s.surround)
	s.action=maxf(0,s.action-tick)
	if s.pending:
		s.wind-=tick
		if s.wind<=0:
			s.pending=false
			impact(s)
			s.target=null
		return
	var fort_dist=WORLD-GATE-s.x if not s.team else s.x-GATE
	s.scan-=dt
	var victim:Soldier=s.focus.get_ref() if s.focus else null
	if s.scan<=0 or (s.focus and (not victim or victim.dead)):
		victim=find_enemy(s)
	var distance=absf(victim.x-s.x) if victim else fort_dist
	if victim and (victim.x-s.x)*s.dir< -data.reach:distance=data.reach
	var reach=data.reach
	if s.type==1 and victim and s.leap and distance>reach and distance<(274 if victim.type==2 else 165):
		s.leap=false
		s.x+=s.dir*(distance-reach+3.)
		distance=absf(s.x-victim.x)
		event.emit("dash",s,victim,0)
	if distance<=reach+.001:
		s.pass_y=-1.
		s.pass_until=-INF
		if victim and reach<200 and absf(victim.y-s.y)>64.:
			s.y=move_toward(s.y,victim.y,dt*58.)
			s.step+=dt*58.*.057
			s.walk=true
			return
		if s.cd<=0:
			s.target=weakref(victim) if victim else null
			# Keep the selected animation through impact, even off camera.
			match s.type:
				0:s.shield_bash=victim!=null and s.strike%3==2
				4:s.special_attack=s.surround>0
				5:s.special_attack=victim!=null and victim.type in [3,9]
				6:s.special_attack=victim!=null and s.strike%4==3
				7:s.special_attack=victim!=null and s.strike==0
				9:
					s.siege_attack=victim==null
					s.special_attack=victim!=null and s.strike%3==2
			s.wind=data.wind
			s.pending=true
			s.action=data.wind*2.
			s.cd=data.rate
	elif s.action<=.08:
		march(s,minf(data.speed*tick,distance-reach),dt,victim)

func advance():
	if won>=0 or wave==0:return
	var dt=STEP
	ticks+=1
	for line in team:
		for live:Soldier in line:
			live.previous=Vector2(live.x,live.y)
			live.previous_step=live.step
	elapsed=ticks*STEP
	remaining=wave*PERIOD-elapsed
	if elapsed>=TIME_LIMIT:
		won=2 if towers[0]==towers[1] else int(towers[1]>towers[0])
		return
	if remaining<=.000001:payday()
	ai_timer-=dt
	for t in 2:
		shout[t]=maxf(0.,shout[t]-dt)
		# Carry the fractional interval across simulation ticks while holding.
		# Never bank missed orders when unaffordable or after releasing.
		if t==0 and pressed and cooldown[t]>0.:
			cooldown[t]-=dt
		else:cooldown[t]=maxf(0.,cooldown[t]-dt)
		if t==1 and cooldown[t]<=.00001 and ai_timer<=0:
			think()
			ai_timer=.4
		recruit(t)
		cooldown[t]=maxf(0.,cooldown[t])
		defense[t]-=dt
		if defense[t]<=0:
			var near=CRYSTAL_RANGE
			var mark:Soldier=null
			for foe:Soldier in team[1-t]:
				var gap=(foe.x if t==0 else WORLD-foe.x)-GATE
				if not foe.dead and gap<=near:
					near=gap
					mark=foe
			if mark:
				defense[t]=CRYSTAL_RATE
				var delay=.17+near/1480.
				cannons.append([mark,delay])
				event.emit("cannon",mark,null,delay)
	for i in range(cannons.size()-1,-1,-1):
		var shell=cannons[i]
		shell[1]-=dt
		if shell[1]<=0:
			if not shell[0].dead:
				hurt(shell[0],CRYSTAL_POWER,null)
				event.emit("defend",shell[0],null,0)
			cannons.remove_at(i)
	if shout[1]<=.00001 and ticks%15==0 and team[1].size()>=3:
		for s:Soldier in team[1]:
			if s.pending:
				rally(1)
				break
	for i in range(bolts.size()-1,-1,-1):
		var shot=bolts[i]
		shot[3]-=dt
		if shot[3]<=.000001:
			var target=shot[1]
			if target==null:
				damage_crystal(shot[0],shot[2])
			elif not target.dead:
				var dealt=hurt(target,shot[2],shot[0],true)
				event.emit("hit",shot[0],target,roundi(dealt))
				if shot[4]:
					var extra=2
					for u:Soldier in team[target.team]:
						if u!=target and not u.dead and absf(u.x-target.x)<160 and absf(u.y-target.y)<104:
							hurt(u,shot[2]*.72*UNITS[2].power[UNITS[u.type].armor]/UNITS[2].power[UNITS[target.type].armor],shot[0],true)
							event.emit("chain",target,u,3-extra)
							extra-=1
							if extra==0:break
			bolts.remove_at(i)
	var first=0 if rng.randf()<.5 else 1
	for t in [first,1-first]:
		index_allies(t)
		for s:Soldier in team[t]:update_soldier(s,dt)
	for t in 2:
		for i in range(team[t].size()-1,-1,-1):
			if team[t][i].dead:team[t].remove_at(i)
	if towers[0]<=0 or towers[1]<=0:
		won=2 if towers[0]==towers[1] else int(towers[0]<=0)
