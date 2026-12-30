extends RefCounted
const Tower=preload("res://scripts/tower.gd")
const SKILLS=["坚壁防线","突击","星弹连锁","狂暴进化","鼠群围攻","破甲突刺","疾风连射","影遁","生命祈愿","冰川推进","嗜血追猎","隔山花火","借影三拍","玄冰霜池","毒棘反震","双生灯偶"]
const PENGUIN=13
const PORCUPINE=14
const LYNX=15
const PANDA=11
const DRUMMER=12
const BOUNCE_TICKS=14
const ECHO_TICKS=11
const RUSH_WIND=.4
const RUSH_IMPACT=.6
const RUSH_END=.9
const CRYSTAL_RANGE=490.
const CRYSTAL_POWER=64
const CRYSTAL_RATE=1.15
signal event(kind,source,other,value)
# Gameplay listeners must not depend on visual events or camera visibility.
signal combat_event(kind:String,source,target,value)
var stat_cache=[[],[]]
const Encounter=preload("res://scripts/encounter.gd")
var encounter
var loot={}
var drops_this_wave=0
var loot_gold=0
var drops=[]
const Units=preload("res://scripts/unit_rules.gd")
static var UNITS=Units.catalog()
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
const Commanders=preload("res://scripts/commanders.gd")
var leaders=["",""]
var cannon_power=[CRYSTAL_POWER,CRYSTAL_POWER]

func activate_legion_skill(point:=Vector2.INF):
	return cast(0,legion_skill,point)

func cast(side:int,key:String,point:=Vector2.INF):
	if not LEGION_SKILLS.has(key) or side not in [0,1]:return false
	if not wave or won>=0 or shout[side]>.00001:return false
	if key=="rally":return rally(side)
	var data=LEGION_SKILLS[key]
	if data.has("radius") and (not point.is_finite() or point.x<0 or point.x>WORLD or point.y<TOP or point.y>BOTTOM):return false
	var affected=false
	for s:Soldier in team[side]:
		if s.dead:continue
		if data.has("radius") and point.distance_to(Vector2(s.x,s.y))>data.radius:continue
		match key:
			"ward","bastion":
				s.barrier_max=s.cap*data.ratio
				s.barrier=s.barrier_max
				s.barrier_time=data.duration
			"renew":
				if s.hp>=s.cap:continue
				s.hp+=healing(s,s.cap*data.ratio)
				s.renew_time=data.visual_time
		affected=true
	if affected:
		shout[side]=data.cooldown
		combat_event.emit("skill",side,point,key)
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
	var guard_started:=-10.
	var guard_ready:=0.
	var guard_hit:=-10.
	var throwing:=false
	var momentum:=0.
	var rush_used:=false
	var rush_time:=-1.
	var brace_until:=0.
	var chilled:=false
	var toxic_until:=-1.
	var thorn_ready:=0
	var tech_started:=-10.
	var next_call:=-1
	var wisps:=0
	var summoned:=false
	var owner:WeakRef
	var expires:=0
	var orphaned:=false
	var last_contact:WeakRef
	var contact_at:=-INF
	var contact_power:=0.
	var contact_ranged:=false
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
	var speed_factor:=1.
	var rank_scale:=1.
	var control_factor:=1.
	func guarding()->bool:
		return type==0 and age-guard_started<Units.PERKS.guard_duration-.00001
var wave=0
var remaining=PERIOD
var elapsed=0.
var ticks=0
var team=[[],[]]
var wisp_count=[0,0]
var frost_zones=[[],[]]
static var WISP={"name":"晶光小偶","armor":"light","attack":"magic","role":"suppression","tags":["wisp"],"hint":"贴身自爆","cost":0,"food":0,"gain":0,"desc":"被击杀时碎裂，最多溅射4个敌人。自然消散不爆炸。","reach":Units.PERKS.summon_reach,"wind":Units.PERKS.summon_wind,"rate":Units.PERKS.summon_rate,"speed":Units.PERKS.summon_speed,"siege":Units.PERKS.summon_siege}
static func height(s:Soldier)->float:
	return Units.PERKS.summon_size if s.summoned else UNITS[s.type].size*s.rank_scale*(1.2 if s.evo else 1.)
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
var automatic_enemy=true
var duel=false
var local_side=0
var squads=[[],[]]
var holding=[false,false]

func configure_duel(side:int,rosters:Array,keys:Array,match_seed:int):
	duel=true
	automatic_enemy=false
	local_side=side
	level=7
	squads=rosters.duplicate(true)
	allowed=squads[side]
	for t in 2:equip_leader(t,keys[t],[])
	legion_skill=leaders[side]
	rng.seed=match_seed

# Both peers apply the same bounded action on the host's numbered step.
# The side comes from the connection, never from the command payload.
enum TestAction { GOLD, PAY, FOOD_CAP, CRYSTAL, HEAL, SKILL }

func test_order(side:int,action:int)->bool:
	if won>=0 or side not in [0,1]:return false
	var delta=0
	match action:
		TestAction.GOLD,TestAction.PAY:
			delta=1000 if action==TestAction.GOLD else income[side]
			gold[side]+=delta
		TestAction.FOOD_CAP:
			delta=FOOD-left[side]
			left[side]=FOOD
		TestAction.CRYSTAL:towers[side]=BASE
		TestAction.HEAL:
			for unit in team[side]:
				if not unit.dead and unit.hp<unit.cap:
					unit.hp=unit.cap
					delta+=1
		TestAction.SKILL:shout[side]=0.
		_:return false
	combat_event.emit("test_action",side,action,delta)
	return true

func duel_order(side:int,kind:String,arg:int=0,y:int=0):
	if not duel or not wave or won>=0:return false
	match kind:
		"test":return test_order(side,arg)
		"up":holding[side]=false
		"down":
			if not squads[side].has(arg):return false
			selected[side]=arg
			holding[side]=true
			cooldown[side]=0.
			recruit(side)
			if cooldown[side]>0.:cooldown[side]=HOLD_DELAY
		"cast":
			return cast(side,leaders[side],Vector2(arg,y) if arg>=0 else Vector2.INF)
		_:return false
	pressed=holding[local_side]
	if side==local_side and kind=="down":repeat_span=HOLD_DELAY
	return true
var enemy_strength=1.
var ai_timer=0.
var evolved=[0,0]
var kills=[0,0]
var shout=[18.,18.]
var won=-1
var serial=0
var bolts=[]
var fuses=[]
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

func configure(floor_id:int,roster:Array,skill:String="",effects:Array=[],commanders:Array=[]):
	level=floor_id
	var stage=Tower.stage(level)
	route=stage.plan
	encounter=Encounter.new(stage.encounter,Tower.terrain_key(level)) if stage.has("encounter") else null
	legion_skill=skill if LEGION_SKILLS.has(skill) else "rally"
	shout[0]=LEGION_SKILLS[legion_skill].initial
	allowed=Tower.deployed(level,roster)
	loot=stage.get("loot",{})
	if automatic_enemy:
		var difficulty=Tower.difficulty(level)
		gold[1]=difficulty.opening
		income[1]=mini(MAX_INCOME,difficulty.pay)
		enemy_strength=difficulty.strength
	for side in 2:
		equip_leader(side,commanders[side] if side<commanders.size() else "",effects)

func equip_leader(side:int,key:String,effects:Array):
	var all_effects=effects.duplicate()
	Commanders.apply(self,side,key,all_effects)
	if side==0 and leaders[side]!="":legion_skill=leaders[side]
	stat_cache[side].clear()
	for k in UNITS.size():stat_cache[side].append(Units.modifiers(k,side,all_effects))

func start():
	if wave or won>=0:return
	wave=1
	combat_event.emit("start",null,null,level)
	if automatic_enemy:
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
	drops_this_wave=0
	remaining=PERIOD
	history=[blank_roster(),blank_roster()]
	for t in 2:
		left[t]=FOOD
		gold[t]+=income[t]
		bought[t]=0
	ai_timer=0.
	route_index=0
	combat_event.emit("payday",null,null,wave)
	event.emit("pay",null,null,income[local_side])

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
	if duel:
		if not holding[t] or k not in squads[t]:return
	elif t==0 and (not pressed or k not in allowed):return
	if cooldown[t]>.00001 or not affordable(t,k):return
	var data=UNITS[k]
	gold[t]-=data.cost
	left[t]-=data.food
	income[t]=mini(MAX_INCOME,income[t]+data.gain)
	if duel:
		if t==local_side:repeat_span=TRAIN
		cooldown[t]+=TRAIN
	elif t==0:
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
	s.strength=enemy_strength if t==1 else 1.
	var hp_scale=s.strength
	if not stat_cache[t].is_empty():
		var stats=stat_cache[t][k]
		hp_scale*=stats.health
		s.strength*=stats.damage
		s.speed_factor=stats.speed
	s.cap=roundf(data.hp*hp_scale)
	s.hp=s.cap
	s.cd=.15
	if encounter:encounter.promote(self,s)
	team[t].append(s)
	bought[t]+=1
	combat_event.emit("spawn",s,null,data.cost)
	event.emit("spawn",s,null,0)

func rally(t):
	if not wave or shout[t]>.00001 or won>=0 or team[t].is_empty():return false
	shout[t]=SHOUT_CD
	for s:Soldier in team[t]:
		s.buff=LEGION_SKILLS.rally.duration
		s.cd*=.5
		event.emit("boost",s,null,0)
	combat_event.emit("skill",t,Vector2.INF,"rally")
	return true

func covering_guard(s:Soldier)->Soldier:
	if s.guarding():return s
	var best:Soldier
	var depth=Units.PERKS.guard_depth
	for ally:Soldier in team[s.team]:
		if ally.type!=0 or ally.dead or not ally.guarding():continue
		var gap=(ally.x-s.x)*s.dir
		if gap>0. and gap<=depth and absf(ally.y-s.y)<=Units.PERKS.guard_width:
			best=ally
			depth=gap
	return best

# The same elliptical footprint is used for the painted area and its hit test.
static func inside(s:Soldier,p:Vector2,r:float)->bool:
	var dx=s.x-p.x
	var dy=(s.y-p.y)/.78
	return dx*dx+dy*dy<=r*r

func refresh_frost(side:int):
	for foe:Soldier in team[1-side]:
		foe.chilled=false
		for zone in frost_zones[side]:
			if inside(foe,zone.point,Units.PERKS.frost_radius):
				foe.chilled=true
				break

func pool_at(s:Soldier,victim:Soldier):
	var zones=frost_zones[s.team]
	if zones.size()>=Units.PERKS.frost_cap:zones.pop_front()
	var pos=Vector2(victim.x,victim.y)
	zones.append({"point":pos,"born":ticks})
	refresh_frost(s.team)
	event.emit("frost_pool",s,victim,pos)

func trigger_thorns(s:Soldier):
	if s.dead or ticks<s.thorn_ready:return
	s.thorn_ready=ticks+roundi(Units.PERKS.thorns_cd/STEP)
	s.tech_started=s.age
	event.emit("thorns_burst",s,null,0)
	var p=Vector2(s.x,s.y)
	for foe:Soldier in team[1-s.team]:
		if foe.dead or not inside(foe,p,Units.PERKS.thorns_radius):continue
		foe.toxic_until=elapsed+Units.PERKS.toxic_duration
		var direction=signf(foe.x-s.x) if foe.x!=s.x else s.dir
		var push=Units.PERKS.thorns_push*direction*(.4 if "large" in UNITS[foe.type].tags else 1.)
		displace(foe,push,Units.PERKS.thorns_stun)
		hurt(foe,Units.PERKS.thorns_power*Units.MATRIX.thrust[UNITS[foe.type].armor]*s.strength,s)

func ambush_landing(s:Soldier):
	var p=Vector2(s.x,s.y)
	for guard:Soldier in team[1-s.team]:
		if guard.type==PORCUPINE and inside(guard,p,Units.PERKS.thorns_trigger_range):
			trigger_thorns(guard)
			if s.dead:break

func healing(s:Soldier,amount:float)->float:
	if elapsed<s.toxic_until:amount*=1.-Units.PERKS.toxic_cut
	return minf(s.cap-s.hp,amount)

# Wisps share their summoner's light armour, never a purchasable roster slot.
func summon(owner:Soldier):
	var side=owner.team
	var pet=Soldier.new()
	pet.type=LYNX
	pet.summoned=true
	pet.owner=weakref(owner)
	pet.id=serial
	serial+=1
	pet.team=side
	pet.dir=owner.dir
	pet.x=clampf(owner.x+owner.dir*53.,GATE,WORLD-GATE)
	pet.y=clampf(owner.y+(-21. if owner.wisps==0 else 21.),TOP,BOTTOM)
	pet.previous=Vector2(pet.x,pet.y)
	pet.hp=Units.PERKS.summon_hp
	pet.cap=pet.hp
	pet.cd=.18
	pet.expires=ticks+roundi(Units.PERKS.summon_life/STEP)
	owner.wisps+=1
	wisp_count[side]+=1
	owner.tech_started=owner.age
	owner.next_call=ticks+roundi(Units.PERKS.summon_cd/STEP)
	team[side].append(pet)
	event.emit("spawn",pet,null,0)
	event.emit("summon_cast",owner,pet,0)

func dismiss(pet:Soldier,killed:bool):
	pet.dead=true
	pet.target=null
	var master=pet.owner.get_ref()
	if master:master.wisps-=1
	wisp_count[pet.team]-=1
	var explode=killed and not pet.orphaned
	event.emit("summon_pop" if explode else "wisp_mist",pet,null,0)
	if not explode:return
	# Mark dead before splash. Nearby enemy wisps may legitimately chain.
	var left_to_hit=int(Units.PERKS.summon_pop_targets)
	var p=Vector2(pet.x,pet.y)
	for victim:Soldier in team[1-pet.team]:
		if victim.dead or not inside(victim,p,Units.PERKS.summon_pop_radius):continue
		hurt(victim,Units.PERKS.summon_pop_power*Units.MATRIX.magic[UNITS[victim.type].armor],pet)
		left_to_hit-=1
		if left_to_hit==0:break

func advance_field():
	for t in 2:
		var zones=frost_zones[t]
		if not zones.is_empty():
			while not zones.is_empty() and ticks-zones.front().born>=roundi(Units.PERKS.frost_duration/STEP):
				zones.pop_front()
			refresh_frost(t)
		if wisp_count[t]:
			for s:Soldier in team[t]:
				if s.summoned and not s.dead and ticks>=s.expires:dismiss(s,false)
		if history[t][LYNX]==0:continue
		# Freeze the iteration length so a newborn cannot itself summon.
		for i in team[t].size():
			var s:Soldier=team[t][i]
			if s.type!=LYNX or s.summoned or s.dead or s.stun>0.:continue
			if s.next_call<0:
				var engaged=absf((GATE if t else WORLD-GATE)-s.x)<=320.
				if not engaged:
					for foe:Soldier in team[1-t]:
						if not foe.dead and absf(foe.x-s.x)<=UNITS[LYNX].reach:
							engaged=true
							break
				if engaged:s.next_call=ticks+roundi(Units.PERKS.summon_first_delay/STEP)
			elif ticks>=s.next_call and s.wisps<Units.PERKS.summon_cap and wisp_count[t]<Units.PERKS.team_summon_cap:
				summon(s)

func hurt(s,amount,source,ranged=false,echo=false,direct=false):
	if s.dead:return 0.
	if s.chilled:amount*=1.+Units.PERKS.frost_vuln
	var counter=direct and s.type==PORCUPINE and source and not ranged and not echo
	if ranged and (not source or UNITS[source.type].attack!="magic"):
		var guard=covering_guard(s)
		if guard:
			amount*=1.-(Units.PERKS.guard_self if guard==s else Units.PERKS.guard_ally)
			guard.guard_hit=guard.age
			event.emit("intercept",guard,s,0)
	if not echo and s.rush_time>=0. and s.rush_time<RUSH_IMPACT and source and source.type==5:
		s.rush_time=-1.
		s.brace_until=0.
		s.stun=maxf(s.stun,.34)
		event.emit("break_rush",s,source,0)
	if s.buff>0:amount*=.75
	if s.barrier>0:
		var absorbed=minf(s.barrier,amount)
		s.barrier-=absorbed
		s.barrier_flash=.22
		amount-=absorbed
		if amount<=0.:
			if counter:trigger_thorns(s)
			return 0.
	if (not s.summoned or Units.PERKS.summon_evolution_credit) and not echo and source and source.type==3 and not source.evo:
		s.assists[source.id]=weakref(source)
	s.hp-=amount
	combat_event.emit("damage",source,s,amount)
	s.flash=.105
	if s.hp<=0:
		s.dead=true
		s.target=null
		for ref in s.assists.values():
			var a=ref.get_ref()
			if a and not a.dead:a.credit+=1
		if s.summoned:
			dismiss(s,true)
			return amount
		if s.type==LYNX and s.wisps>0:
			for pet:Soldier in team[s.team]:
				if pet.summoned and not pet.dead and pet.owner.get_ref()==s:
					pet.orphaned=true
					pet.expires=mini(pet.expires,ticks+roundi(Units.PERKS.summon_fade_on_owner_death/STEP))
		kills[1-s.team]+=1
		combat_event.emit("kill",source,s,amount)
		if not loot.is_empty() and s.team==1 and source and source.team==0 and drops_this_wave<loot.limit and loot.tag in UNITS[s.type].tags:
			drops_this_wave+=1
			drops.append({"pos":Vector2(s.x,s.y),"gold":loot.gold,"born":ticks})
			combat_event.emit("drop",source,s,loot.gold)
		event.emit("fall",s,source,0)
	elif counter:trigger_thorns(s)
	if encounter:encounter.on_damage(self,s)
	return amount

func damage_crystal(s:Soldier,amount:int):
	var enemy=1-s.team
	if enemy==1 and encounter and encounter.boss and encounter.unit and not encounter.unit.dead:return
	towers[enemy]=maxi(0,towers[enemy]-amount)
	combat_event.emit("siege",s,enemy,amount)
	event.emit("siege",s,null,amount)

# Only direct attacks are borrowable. The target is weak so a pair of
# soldiers trading blows cannot keep one another alive after the battle.
func remember_hit(s:Soldier,target:Soldier,power:float,ranged:bool):
	if s.type==DRUMMER or s.dead or s.summoned:return
	if not s.last_contact or s.last_contact.get_ref()!=target:
		s.last_contact=weakref(target)
	s.contact_at=elapsed
	s.contact_power=power
	s.contact_ranged=ranged

func borrow_hit(s:Soldier):
	var partner:Soldier
	var victim:Soldier
	var best=0.
	for ally:Soldier in team[s.team]:
		if ally.dead or ally.type==DRUMMER or not ally.last_contact or elapsed-ally.contact_at>Units.PERKS.echo_window:continue
		if Vector2(ally.x-s.x,ally.y-s.y).length_squared()>Units.PERKS.echo_range*Units.PERKS.echo_range:continue
		var mark=ally.last_contact.get_ref()
		if not mark or mark.dead or ally.contact_power<=best:continue
		partner=ally
		victim=mark
		best=ally.contact_power
	if not partner:return
	# One real attack can only be echoed once, even by multiple drummers.
	partner.last_contact=null
	var power=minf(Units.PERKS.echo_cap,best*Units.PERKS.echo_power)
	bolts.append([partner,victim,power,ECHO_TICKS*STEP,false,"echo",partner.contact_ranged])
	event.emit("resonate",s,partner,0)
	event.emit("echo",partner,victim,ECHO_TICKS*STEP)

func light_fuse(s:Soldier,target:Soldier):
	# Lock the explosion on the ground behind the first contact. No retarget
	# during the second arc, even when the front line moves or dies.
	var point=Vector2(clampf(target.x+s.dir*Units.PERKS.festival_range,GATE,WORLD-GATE),target.y)
	fuses.append([s,point,ticks+BOUNCE_TICKS])
	event.emit("bounce",s,target,point)

func resolve_fuses():
	while not fuses.is_empty() and fuses.front()[2]<=ticks:
		var fuse=fuses.pop_front()
		var s:Soldier=fuse[0]
		var at:Vector2=fuse[1]
		var remaining=int(Units.PERKS.festival_targets)
		event.emit("fireworks",s,null,at)
		for foe:Soldier in team[1-s.team]:
			if foe.dead or at.distance_squared_to(Vector2(foe.x,foe.y))>Units.PERKS.festival_radius*Units.PERKS.festival_radius:continue
			hurt(foe,Units.damage(PANDA,foe.type)*s.strength*Units.PERKS.festival_power,s,true)
			remaining-=1
			if remaining==0:break

func impact(s:Soldier):
	var target=s.target.get_ref() if s.target else null
	if s.target and not target:return
	var enemy=1-s.team
	var data=WISP if s.summoned else UNITS[s.type]
	var scale=s.strength*(Units.PERKS.evolve_power if s.evo else 1.)
	if target==null:
		var dmg=roundi(data.siege*scale*(Units.PERKS.siege_bonus if s.type==9 else 1.))
		if not s.summoned and s.type in [2,6,8,PANDA,DRUMMER,PENGUIN,LYNX]:
			# A null bolt target means the far crystal. Siege never spends or
			# advances a soldier combo, and a released shot survives its caster.
			var distance=absf((GATE if s.team else WORLD-GATE)-s.x)
			var travel=distance/700.+.08 if s.type==2 else distance/835.+.06
			if s.type==PANDA:travel=distance/710.+.12
			travel=ceilf(travel/STEP)*STEP
			bolts.append([s,null,dmg,travel,false])
			event.emit({2:"bolt",6:"arrow",8:"seed",PANDA:"shell",DRUMMER:"beat",PENGUIN:"chill",LYNX:"ember"}[s.type],s,null,travel)
		else:
			damage_crystal(s,dmg)
		return
	if target.dead or absf(target.x-s.x)>(Units.PERKS.snow_reach if s.throwing else data.reach)+72:return
	s.strike+=1
	if s.summoned:
		var amount=Units.PERKS.summon_base*Units.MATRIX.magic[UNITS[target.type].armor]
		var hit=hurt(target,amount,s,false,false,true)
		event.emit("wisp_hit",s,target,roundi(hit))
		return
	var power=Units.damage(s.type,target.type)*scale
	if s.type in [PENGUIN,LYNX]:
		var travel=ceilf((absf(target.x-s.x)/835.+.06)/STEP)*STEP
		var kind="ember" if s.type==LYNX else ("pool_ball" if s.special_attack else "chill")
		bolts.append([s,target,power,travel,false,kind])
		event.emit(kind,s,target,travel)
		return
	if s.type==PORCUPINE:target.toxic_until=elapsed+Units.PERKS.toxic_duration
	if s.type==1 and target.summoned:power=Units.against(1,"light")*scale
	if s.type in [PANDA,DRUMMER]:
		var panda=s.type==PANDA
		var travel=absf(target.x-s.x)/(710. if panda else 835.)+(.12 if panda else .06)
		travel=ceilf(travel/STEP)*STEP
		var kind=("festival" if s.special_attack else "shell") if panda else "beat"
		bolts.append([s,target,power,travel,false,kind])
		event.emit(kind,s,target,travel)
		if not panda and s.special_attack:borrow_hit(s)
		return
	if s.throwing:
		var travel=ceilf((absf(target.x-s.x)/680.+.13)/STEP)*STEP
		bolts.append([s,target,power*Units.PERKS.snow_power,travel,false])
		event.emit("snowball",s,target,travel)
		return
	if s.type==7 and s.strike==1:
		power*=Units.PERKS.ambush_back if not target.summoned and "back" in UNITS[target.type].tags else Units.PERKS.ambush
	if s.type==6 or s.type==8:
		var travel=absf(target.x-s.x)/835.+.06
		for i in (3 if s.type==6 and s.strike%4==0 else 1):
			var shot=[s,target,power,travel+i*.105,false]
			if i==2:shot.append("pinions")
			bolts.append(shot)
			event.emit("arrow" if s.type==6 else "seed",s,target,travel+i*.105)
		return
	if s.type==9 and s.strike%3==0:
		event.emit("stomp",s,target,0)
		var n=0
		for unit:Soldier in team[enemy]:
			if unit.dead or absf(unit.x-target.x)>139 or absf(unit.y-target.y)>105:continue
			if unit!=target:hurt(unit,Units.damage(s.type,unit.type)*scale*.55,s)
			displace(unit,s.dir*(16. if unit.type==9 else 52.),.32)
			n+=1
			if n==6:break
	if s.type==2:
		bolts.append([s,target,power,absf(s.x-target.x)/700.+.08,s.strike%3==0])
		event.emit("bolt",s,target,bolts.back()[3])
		return
	if s.type==1:
		if s.strike==1:power*=Units.PERKS.charge
	if s.type==0 and s.strike%3==0:
		displace(target,0.,Units.PERKS.bash_stun)
		power*=Units.PERKS.bash_power
	if s.type==3:
		var more=3 if s.evo else 2
		var radius=145. if s.evo else 94.
		for unit in team[enemy]:
			if unit==target or unit.dead:continue
			if absf(unit.x-target.x)<radius and absf(unit.y-target.y)<radius*.8:
				hurt(unit,Units.damage(s.type,unit.type)*scale*(Units.PERKS.evolve_splash if s.evo else Units.PERKS.splash),s)
				more-=1
				if more==0:break
	if s.type==10 and target.hp<=target.cap*Units.PERKS.execute_threshold:
		power*=Units.PERKS.execute
		event.emit("rend",s,target,0)
	remember_hit(s,target,power,false)
	var dealt=hurt(target,power,s,false,false,true)
	if s.type==10 and target.dead and (not target.summoned or Units.PERKS.summon_kill_heal) and not s.dead:
		var gained=healing(s,s.cap*Units.PERKS.kill_heal)
		s.hp+=gained
		event.emit("heal",s,s,gained)
	event.emit("hit",s,target,roundi(dealt))

func heal(s:Soldier):
	var patient:Soldier
	var low=1.
	for u:Soldier in team[s.team]:
		if u==s or u.dead or u.summoned or u.hp>=u.cap or absf(u.x-s.x)>350. or absf(u.y-s.y)>173.:continue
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
		if u==patient or u==s or u.dead or u.summoned or u.hp>=u.cap:continue
		if absf(u.x-patient.x)<148. and absf(u.y-patient.y)<109.:
			group.append(u)
			if group.size()==3:break
	for u:Soldier in group:
		var power=Units.PERKS.heal_primary if u==patient else Units.PERKS.heal_secondary
		if elapsed-u.treated<2.4:power*=Units.PERKS.heal_repeat
		var amount=healing(u,power)
		u.hp+=amount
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
		if s.type==10 and u.hp<=u.cap*Units.PERKS.execute_threshold and absf(dx)<=UNITS[10].reach and absf(s.y-u.y)<64.:score-=140.
		if score<best:
			best=score
			target=u
	if s.type==7 and target and s.leap and absf(target.x-s.x)<175.:
		s.leap=false
		var far=0.
		for u:Soldier in team[1-s.team]:
			if u.dead or u.summoned or "back" not in UNITS[u.type].tags:continue
			var gap=(u.x-s.x)*s.dir
			if gap>far and gap<Units.PERKS.ambush_reach and absf(u.y-s.y)<=164.:
				target=u
				far=gap
		if far>0.:
			s.x=target.x-s.dir*61.
			s.y=target.y
			s.lock=weakref(target)
			event.emit("blink",s,target,0)
			ambush_landing(s)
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
		if s.summoned or u.summoned or (u.ranged and not s.ranged):continue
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
		if s.summoned or u.summoned or (u.ranged and not s.ranged):continue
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
	elif not blocker and victim and s.dir*s.x>=s.pass_until and (s.summoned or UNITS[s.type].reach<200) and absf(victim.x-s.x)<245. and absf(victim.y-s.y)>56.:
		s.y=move_toward(s.y,victim.y,dt*58.)
	s.x+=s.dir*travel
	if s.type==9 and not s.rush_used:s.momentum=minf(Units.PERKS.rush_distance,s.momentum+travel)
	var stride:=maxf(travel,absf(s.y-y0))
	if stride>.1:
		s.step+=stride*.057
		s.walk=true

func displace(s:Soldier,dx:float,seconds:float):
	var factor=s.control_factor*(1.-Units.PERKS.rush_resist if s.brace_until>elapsed else 1.)
	s.x=clampf(s.x+dx*factor,GATE,WORLD-GATE)
	s.stun=maxf(s.stun,seconds*factor)

# Three living mice need a melee ally (including another mouse) holding the front.
func can_throw(s:Soldier,victim:Soldier)->bool:
	var count=1
	var pinned=false
	for u:Soldier in allies_at(s.x):
		if u==s or u.dead or u.ranged or absf(u.x-s.x)>=124. or absf(u.y-s.y)>=108.:continue
		if u.type==4:count+=1
		if (u.x-s.x)*s.dir>0. and absf(u.x-victim.x)<=UNITS[u.type].reach+6. and absf(u.y-victim.y)<=64.:pinned=true
		if pinned and count>=3:return true
	return false

func advance_rush(s:Soldier,dt:float):
	var before=s.rush_time
	s.rush_time+=dt
	if before<RUSH_IMPACT:
		var stride=clampf(s.rush_time-RUSH_WIND,0.,.2)-clampf(before-RUSH_WIND,0.,.2)
		if stride>0.:
			var move=stride*280.
			for foe:Soldier in team[1-s.team]:
				var gap=(foe.x-s.x)*s.dir
				if not foe.dead and gap>=0. and absf(foe.y-s.y)<=64.:move=minf(move,maxf(0.,gap-68.))
			if move>0.:march(s,move,dt,null)
		if s.rush_time>=RUSH_IMPACT:
			var count=0
			var primary:Soldier
			var nearest=INF
			for foe:Soldier in team[1-s.team]:
				var gap=(foe.x-s.x)*s.dir
				if foe.dead or gap< -18. or gap>132. or absf(foe.y-s.y)>84.:continue
				if gap<nearest:
					nearest=gap
					primary=foe
				displace(foe,s.dir*Units.PERKS.rush_push*(.4 if foe.type==9 else 1.),.25)
				count+=1
				if count==4:break
			# The leading tusk lands the first normal attack. No free extra strike.
			if primary:
				s.strike+=1
				s.cd=UNITS[9].rate-UNITS[9].wind-(RUSH_END-RUSH_IMPACT)
				var power=Units.damage(9,primary.type)*s.strength
				remember_hit(s,primary,power,false)
				hurt(primary,power,s,false,false,true)
			event.emit("rush_impact",s,null,count)
	if s.rush_time>=RUSH_END-.00001:s.rush_time=-1.

func update_soldier(s:Soldier,dt:float):
	if s.dead:return
	var data=WISP if s.summoned else UNITS[s.type]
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
	if s.toxic_until>0. and elapsed>=s.toxic_until:s.toxic_until=-1.
	if s.type==3 and s.evo==0 and s.age+.000001>=Units.PERKS.evolve_seconds and s.credit>=Units.PERKS.evolve_kills:
		s.evo=1
		s.cap+=Units.PERKS.evolve_health
		s.hp+=Units.PERKS.evolve_health
		evolved[s.team]+=1
		combat_event.emit("evolve",s,null,1)
		event.emit("evolve",s,null,1)
	s.walk=false
	if s.stun>0 or s.orphaned:return
	if s.rush_time>=0.:
		advance_rush(s,dt)
		return
	if s.type==8:
		s.prayer-=dt
		if s.prayer<=0:heal(s)
	if s.type==4 and (ticks+s.id)%9==0:
		s.surround=0
		for u:Soldier in allies_at(s.x):
			if u!=s and u.type==4 and not u.dead and absf(u.x-s.x)<124. and absf(u.y-s.y)<108.:
				s.surround+=1
				if s.surround==Units.PERKS.swarm_cap:break
	var pace:float=(1.35 if s.buff>0 else 1.)*(Units.PERKS.evolve_speed if s.evo else 1.)
	var tick:=dt*pace
	s.cd-=tick*(1.+Units.PERKS.swarm_speed*s.surround)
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
		if s.dead or s.stun>0.:return
	var distance=absf(victim.x-s.x) if victim else fort_dist
	if victim and (victim.x-s.x)*s.dir< -data.reach:distance=data.reach
	var reach=data.reach
	if s.type==0 and victim and distance<=395. and elapsed>=s.guard_ready:
		s.guard_started=s.age
		s.guard_ready=elapsed+Units.PERKS.guard_period
		event.emit("guard_up",s,null,0)
	if s.type==9 and not s.rush_used and victim and distance<=150. and absf(victim.y-s.y)<=64.:
		s.rush_used=true
		if s.rank_scale==1. and s.strike==0 and s.momentum>=Units.PERKS.rush_distance and (victim.x-s.x)*s.dir>reach*.6:
			s.rush_time=0.
			s.brace_until=elapsed+1.4
			s.pass_y=-1.
			event.emit("rush",s,victim,0)
			return
	var toss=s.type==4 and victim and distance>reach and distance<=Units.PERKS.snow_reach and (victim.x-s.x)*s.dir>0. and absf(victim.y-s.y)<=86. and can_throw(s,victim)
	if toss:reach=Units.PERKS.snow_reach
	if s.type==1 and victim and s.leap and distance>reach and distance<(274 if not victim.summoned and "caster" in UNITS[victim.type].tags else 165):
		s.leap=false
		s.x+=s.dir*(distance-reach+3.)
		distance=absf(s.x-victim.x)
		event.emit("dash",s,victim,0)
		ambush_landing(s)
		if s.dead or s.stun>0.:return
	if distance<=reach+.001:
		s.pass_y=-1.
		s.pass_until=-INF
		if victim and not toss and reach<200 and absf(victim.y-s.y)>64.:
			s.y=move_toward(s.y,victim.y,dt*58.)
			s.step+=dt*58.*.057
			s.walk=true
			return
		if s.cd<=0:
			s.target=weakref(victim) if victim else null
			# Keep the selected animation through impact, even off camera.
			match s.type:
				0:s.shield_bash=victim!=null and s.strike%3==2
				4:
					s.throwing=toss
					s.special_attack=s.surround>0
				5:s.special_attack=victim!=null and "large" in UNITS[victim.type].tags
				6:s.special_attack=victim!=null and s.strike%4==3
				7:s.special_attack=victim!=null and s.strike==0
				PANDA,DRUMMER,PENGUIN:s.special_attack=victim!=null and s.strike%3==2
				9:
					s.siege_attack=victim==null
					s.special_attack=victim!=null and s.strike%3==2
			s.wind=data.wind
			s.pending=true
			s.action=data.wind*2.
			s.cd=data.rate
	elif s.action<=.08:
		var slow=1.-Units.PERKS.frost_slow*minf(1.,s.control_factor) if s.chilled else 1.
		march(s,minf(data.speed*s.speed_factor*tick*slow,distance-reach),dt,victim)

const PICKUP_TICKS=24
func collect_drops():
	while not drops.is_empty() and ticks-drops[0].born>=PICKUP_TICKS:
		var item=drops.pop_front()
		gold[0]+=item.gold
		loot_gold+=item.gold
		combat_event.emit("pickup",0,item.pos,item.gold)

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
	collect_drops()
	ai_timer-=dt
	for t in 2:
		shout[t]=maxf(0.,shout[t]-dt)
		# Carry the fractional interval across simulation ticks while holding.
		# Never bank missed orders when unaffordable or after releasing.
		if (holding[t] if duel else t==0 and pressed) and cooldown[t]>0.:
			cooldown[t]-=dt
		else:cooldown[t]=maxf(0.,cooldown[t]-dt)
		if t==1 and automatic_enemy and cooldown[t]<=.00001 and ai_timer<=0:
			think()
			ai_timer=.4
		if duel or t==0 or automatic_enemy:recruit(t)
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
				cannons.append([mark,delay,cannon_power[t]])
				event.emit("cannon",mark,null,delay)
	for i in range(cannons.size()-1,-1,-1):
		var shell=cannons[i]
		shell[1]-=dt
		if shell[1]<=0:
			if not shell[0].dead:
				hurt(shell[0],shell[2],null)
				event.emit("defend",shell[0],null,0)
			cannons.remove_at(i)
	if automatic_enemy and shout[1]<=.00001 and ticks%15==0 and team[1].size()>=3:
		for s:Soldier in team[1]:
			if s.pending:
				rally(1)
				break
	advance_field()
	resolve_fuses()
	for i in range(bolts.size()-1,-1,-1):
		var shot=bolts[i]
		shot[3]-=dt
		if shot[3]<=.000001:
			var target=shot[1]
			if target==null:
				damage_crystal(shot[0],shot[2])
			elif shot.size()>5 and shot[5]=="echo":
				if not target.dead:
					var dealt=hurt(target,shot[2],shot[0],shot[6],true)
					event.emit("echo_hit",shot[0],target,roundi(dealt))
			elif not target.dead:
				remember_hit(shot[0],target,shot[2],true)
				var dealt=hurt(target,shot[2],shot[0],true)
				var hit="snow_hit" if shot[0].type==4 else "hit"
				if shot[0].type==PANDA:hit="pop"
				elif shot[0].type==DRUMMER:hit="beat_hit"
				elif shot[0].type==PENGUIN:hit="chill_hit"
				elif shot[0].type==LYNX:hit="ember_hit"
				event.emit(hit,shot[0],target,roundi(dealt))
				if shot.size()>5 and shot[5]=="pinions":
					event.emit("pinions",shot[0],target,0)
				if shot[4]:
					var extra=2
					for u:Soldier in team[target.team]:
						if u!=target and not u.dead and absf(u.x-target.x)<160 and absf(u.y-target.y)<104:
							hurt(u,shot[2]*Units.PERKS.chain_ratio*Units.damage(2,u.type)/Units.damage(2,target.type),shot[0],true)
							event.emit("chain",target,u,3-extra)
							extra-=1
							if extra==0:break
			if shot.size()>5 and shot[5]=="pool_ball":pool_at(shot[0],target)
			if shot.size()>5 and shot[5]=="festival":light_fuse(shot[0],target)
			bolts.remove_at(i)
	if encounter:encounter.advance(self,dt)
	var first=0 if rng.randf()<.5 else 1
	for t in [first,1-first]:
		index_allies(t)
		for s:Soldier in team[t]:update_soldier(s,dt)
	for t in 2:
		for i in range(team[t].size()-1,-1,-1):
			if team[t][i].dead:team[t].remove_at(i)
	if towers[0]<=0 or towers[1]<=0:
		won=2 if towers[0]==towers[1] else int(towers[0]<=0)
