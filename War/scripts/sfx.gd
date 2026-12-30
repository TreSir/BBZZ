extends Node

# Every clip is played at its original pitch and speed.
# All pointer and keyboard actions share one UI click; battle cues keep their own clips.
# [gain in dB, minimum real time between triggers in ms, channel group]
enum { FIELD, CUE, UI, SKILL, CONTACT, ANIMAL }
const BANK={
	"call_frog":[-9,3200,ANIMAL], "call_wolf":[-11,4900,ANIMAL],
	"call_yeti":[-9,5000,ANIMAL], "call_owl":[-10,4100,ANIMAL],
	"call_cat":[-13,4700,ANIMAL], "call_goat":[-14,5500,ANIMAL],
	"call_fox":[-15,3700,ANIMAL], "call_mouse":[-18,4600,ANIMAL],
	"call_deer":[-11,3900,ANIMAL], "call_hare":[-13,4300,ANIMAL],
	"call_weasel":[-14,5100,ANIMAL], "call_sheep":[-15,6000,ANIMAL],
	"call_panda":[-14,4400,ANIMAL], "call_porcupine":[-11,3700,ANIMAL],
	"click":[-9,55,UI],
	"hide_hit":[-12,109,CONTACT],"plate_hit":[-15,156,CONTACT],
	"weight_hit":[-10,237,CONTACT],"frost_hit":[-14,187,CONTACT],
	"gem_hit":[-16,280,CONTACT],"arc_hit":[-15,198,CONTACT],
	"flinch":[-12,1150,CONTACT],"huff":[-10,1450,CONTACT],
	"tick":[-10,250,CUE], "start":[-6,350,CUE], "pay":[-7,120,CUE],
	"rally":[-7,600,CUE], "evolve":[-9,1350,CUE],
	"warning":[-9,4200,CUE], "break":[-10,700,CUE],
	"victory":[-8,800,CUE], "defeat":[-9,800,CUE], "draw":[-7,800,CUE],
	"grass":[-20,250,FIELD], "step":[-22,250,FIELD], "fall":[-19,335,FIELD],
	"bash":[-8,295,FIELD], "bite":[-13,225,FIELD], "shield":[-13,176,FIELD], "block":[-15,235,FIELD], "blade":[-16,137,FIELD],
	"dash":[-12,280,FIELD], "bolt":[-18,285,FIELD], "spark":[-16,210,FIELD],
	"chain":[-17,375,FIELD], "slam":[-11,330,FIELD], "paw":[-17,155,FIELD],
	"thrust":[-14,195,FIELD], "arrow":[-13,180,FIELD], "pierce":[-16,180,FIELD],
	"blink":[-12,380,FIELD], "knife":[-14,180,FIELD], "seed":[-16,255,FIELD],
	"splash":[-16,250,FIELD], "heal":[-16,750,FIELD], "tusk":[-12,275,FIELD],
	"stomp":[-12,560,FIELD], "cannon":[-11,340,FIELD], "burst":[-12,325,FIELD],
	"siege":[-13,340,FIELD],
	"scurry":[-17,685,SKILL], "frost_lance":[-13,335,SKILL],
	"volley":[-13,385,SKILL], "shade_cut":[-15,440,SKILL],
	"lily_bloom":[-15,820,SKILL], "glacier_quake":[-15,785,SKILL],
	"battering":[-13,470,SKILL],
	"panda_shot":[-12,200,FIELD], "festival":[-12,365,SKILL],
	"frost_cast":[-16,180,FIELD],"frost_pool":[-11,405,SKILL],
	"quill_jab":[-15,145,FIELD],"quill_burst":[-12,410,SKILL],
	"lantern_cast":[-15,550,SKILL],"wisp_pop":[-13,290,SKILL],"wisp_shot":[-16,210,FIELD],
	"frog_beat":[-16,195,FIELD], "drum_echo":[-11,430,SKILL],
}
const VARIANTS={"tick":3,"grass":3,"step":3,"blade":2,"paw":2,"hide_hit":3,"plate_hit":2,"weight_hit":2,"flinch":2}
const HIT=["shield","blade","spark","slam","paw","thrust","pierce","knife","splash","tusk","bite","burst","spark","frost_cast","quill_jab","wisp_shot"]
const BATTLE=preload("res://scripts/battle.gd")
var pools=[[],[],[],[],[],[]]
var next_call:=0
var next_roar:=0
var next_contact:=0
var next_reaction:=0
var clips={}
var next_allowed={}
var sequence={}
var next_field=0
var next_step=0
var frozen=false
var enabled=true
var duck_until=0
var field_gain=0.
var field_bus:int

func _ready():
	field_bus=AudioServer.get_bus_index("Battle")
	for key in BANK:
		var variations=[]
		for i in VARIANTS.get(key,1):
			var suffix="" if i==0 else str(i+1)
			var clip=load("res://audio/"+key+suffix+".wav") as AudioStreamWAV
			variations.append(clip)
		clips[key]=variations
	# Reserve a small, bounded pool for skills when every ordinary hit voice is in use.
	for group in [FIELD,CUE,UI,SKILL,CONTACT,ANIMAL]:
		for i in [9,6,3,4,5,2][group]:
			var player=AudioStreamPlayer.new()
			player.bus="Battle" if group in [FIELD,SKILL,CONTACT,ANIMAL] else "Effects"
			add_child(player)
			pools[group].append(player)

func _process(delta):
	# Briefly lower the battlefield under a horn, payday or home warning.
	if frozen:return
	var target=-7. if Time.get_ticks_msec()<duck_until else 0.
	if field_gain==target:return
	field_gain=move_toward(field_gain,target,delta*(240. if target<0. else 18.))
	AudioServer.set_bus_volume_db(field_bus,field_gain)

func stop_all():
	for pool in pools:
		for player in pool:
			player.stop()
			player.stream_paused=false
	next_allowed.clear()
	sequence["tick"]=0
	next_field=0
	next_step=0
	next_contact=0
	next_reaction=0
	next_call=0
	next_roar=0
	duck_until=0
	field_gain=0.
	AudioServer.set_bus_volume_db(field_bus,0.)

func freeze(value:bool):
	frozen=value
	for group in [FIELD,CUE,SKILL,CONTACT,ANIMAL]:
		for player in pools[group]:
			if player.playing or player.stream_paused:
				player.stream_paused=value

func play(key:String, gain:=0.0, start:=0.):
	if not enabled:return
	var spec=BANK[key]
	var group=spec[2]
	if frozen and group!=UI:return
	var now=Time.get_ticks_msec()
	var gate=key
	if key in ["rally","evolve"] and gain<0.:
		# An enemy signal must never delay our own horn or evolution.
		if now<next_allowed.get(key,0):return
		gate="enemy_"+key
	if now<next_allowed.get(gate,0):return
	# Limit ordinary hits in crowded fights, even at 2x speed.
	var ordinary=group==FIELD and key not in ["bash","stomp","slam","heal","cannon","blink","chain","siege","burst"]
	if ordinary and now<next_field:return
	var reaction=key in ["flinch","huff"]
	var roar=key in ["call_wolf","call_yeti"]
	if group==ANIMAL and now<(next_roar if roar else next_call):return
	if group==CONTACT:
		if reaction and now<next_reaction:return
		if not reaction and now<next_contact and key not in ["gem_hit","weight_hit"]:return
	for player in pools[group]:
		if player.playing or player.stream_paused:continue
		var index=sequence.get(key,0)
		player.stream=clips[key][index]
		player.volume_db=spec[0]+gain
		player.play(start)
		if gate in ["rally","pay","warning","evolve"] and (gate!="pay" or gain==0.):
			duck_until=maxi(duck_until,now+(1300 if gate=="rally" else 600))
		sequence[key]=(index+1)%clips[key].size()
		next_allowed[gate]=now+spec[1]
		if ordinary:next_field=now+48
		if group==ANIMAL:
			# Only a rare howl/roar may overlap a short call. Leave the
			# tail clear of incidental effort sounds, even at double speed.
			next_roar=now+(1550 if roar else 300)
			next_call=now+(1900 if roar else 1150)
			next_reaction=maxi(next_reaction,now+(1250 if roar else 615))
		if group==CONTACT:
			if reaction:next_reaction=now+790
			else:next_contact=now+78
		return

func at(key:String,x:float,camera:float,gain:=0.0):
	var distance=absf(x-camera-BATTLE.VIEW*.5)
	if distance>BATTLE.VIEW*.5+280.:return
	play(key,gain-clampf((distance-500.)/45.,0.,13.))

func march(actors:Array,camera:float,spring:bool):
	if not enabled or frozen:return
	var now=Time.get_ticks_msec()
	if now<next_step:return
	next_step=now+120
	for actor in actors:
		if not actor.s.summoned and actor.s.type!=2 and actor.s.walk and actor.visible and absf(actor.s.x-camera-BATTLE.VIEW*.5)<790.:
			var key="grass" if spring else "step"
			at(key,actor.s.x,camera)
			next_step=now+[380,435,360][sequence.get(key,0)]
			return

# Contact is tied to real HP loss, independent of the attacking weapon.
# Shields that absorb everything keep their existing block sound.
func contact(source,victim,amount:float,camera:float):
	if not enabled or frozen or amount<=0.:return
	var now=Time.get_ticks_msec()
	if now<next_contact and now<next_reaction and amount<48.:return
	var distance=absf(victim.x-camera-BATTLE.VIEW*.5)
	if distance>930.:return
	var fraction=amount/maxf(1.,victim.cap)
	var heavy=amount>=48. or fraction>=.36
	var key="hide_hit"
	if victim.summoned or (source and source.type==BATTLE.PENGUIN):key="frost_hit"
	elif heavy:key="weight_hit"
	elif source and BATTLE.UNITS[source.type].attack=="magic":key="arc_hit"
	elif BATTLE.UNITS[victim.type].armor=="heavy" or victim.guarding():key="plate_hit"
	# More room for loud blows. Repeated small pokes sit behind skill cues.
	var gain=clampf(fraction*21.-4.,-4.,1.)-clampf((distance-430.)/70.,0.,8.)
	play(key,gain)
	if victim.summoned or distance>700. or now<next_reaction:return
	if victim.type in [0,3,9,10] and (amount>=32. or fraction>=.14):
		play("huff",gain-2.)
	elif victim.type in [4,6,7,8,11,12,13,14,15] and fraction>=.25:
		play("flinch",gain-3.)

# Trigger once per signature move. Multi-arrow and area events are
# coalesced by the species cooldown without touching simulation RNG.
func animal_event(kind:String,s:BATTLE.Soldier,other,camera:float):
	if not enabled or frozen or not s or s.dead or s.summoned:return
	var key=""
	match kind:
		"kill":
			if s.type==10:key="call_wolf"
		"evolve":key="call_yeti"
		"beat":
			if s.special_attack:key="call_frog"
		"guard_up":key="call_goat"
		"dash":key="call_fox"
		"bolt":
			if other and s.strike%3==0:key="call_owl"
		"snowball":key="call_mouse"
		"hit":
			if s.type==5 and other.type in [3,9]:key="call_deer"
		"arrow":
			if other and s.strike%4==0:key="call_hare"
		"blink":key="call_weasel"
		"heal":
			if other and other.type==8:
				s=other
				key="call_sheep"
		"festival":key="call_panda"
		"thorns_burst":key="call_porcupine"
		"summon_cast":key="call_cat"
	if key.is_empty() or absf(s.x-camera-BATTLE.VIEW*.5)>850.:return
	at(key,s.x,camera,0. if s.team==local_side else -2.)

var local_side=0
func battle_event(kind,s,other,camera:float):
	if not enabled or frozen:return
	if s is BATTLE.Soldier:animal_event(kind,s,other,camera)
	match kind:
		"pay":play("pay")
		"chill","pool_ball":at("frost_cast",s.x,camera)
		"frost_pool":at("frost_pool",other.x,camera)
		"thorns_burst":at("quill_burst",s.x,camera)
		"summon_cast":at("lantern_cast",s.x,camera)
		"summon_pop":at("wisp_pop",s.x,camera)
		"ember":at("wisp_shot",s.x,camera)
		"wisp_hit":at("spark",other.x,camera,-4.)
		"shell","festival":at("panda_shot",s.x,camera)
		"pop":at("burst",other.x,camera,-4.)
		"beat":at("frog_beat",s.x,camera)
		"resonate":at("drum_echo",s.x,camera)
		"boost":
			if s.team!=local_side:at("rally",s.x,camera,-10.)
		"evolve":
			if s.team!=local_side:at("evolve",s.x,camera,-6.)
			else:play("evolve")
		"hit":
			if s.type==9 and s.strike%3==0:return # stomp has its own event
			var key="bash" if s.type==0 and s.shield_bash else HIT[s.type]
			if s.type==4 and s.surround>0:key="scurry"
			elif s.type==5 and other.type in [3,9]:key="frost_lance"
			at(key,other.x,camera)
		"guard_up":at("shield",s.x,camera,-3.)
		"intercept":at("block",s.x,camera)
		"snowball":at("seed",s.x,camera,-3.)
		"snow_hit":at("paw",other.x,camera,-2.)
		"rush":at("tusk",s.x,camera)
		"rush_impact":at("battering",s.x,camera)
		"break_rush":at("block",s.x,camera)
		"cannon":at("cannon",BATTLE.GATE if s.team else BATTLE.WORLD-BATTLE.GATE,camera)
		"defend":at("burst",s.x,camera)
		"siege":
			if s.team!=local_side:play("warning")
			at("gem_hit",BATTLE.GATE if s.team else BATTLE.WORLD-BATTLE.GATE,camera)
			at("battering" if s.type==9 else "siege",BATTLE.GATE if s.team else BATTLE.WORLD-BATTLE.GATE,camera)
		"arrow":
			# All three launches arrive in one tick. The single take has 105 ms spacing.
			at("volley" if other and s.strike%4==0 else "arrow",s.x,camera)
		"heal":
			# This event uses (patient, healer); a wolf's self-heal retains the old cue.
			at("lily_bloom" if other and other.type==8 else "heal",s.x,camera)
		"blink":at("shade_cut",s.x,camera)
		"stomp":at("glacier_quake",s.x,camera)
		"fall","dash","seed","bolt","chain":
			at(kind,s.x,camera)
