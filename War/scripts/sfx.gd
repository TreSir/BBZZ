extends Node

# All clips are single recordings, played at their original pitch and speed.
# [gain in dB, minimum real time between triggers in ms, channel group]
enum { FIELD, CUE, UI, MOUSE }
const BANK={
	"mouse_down":[-7,0,MOUSE], "mouse_up":[-13,0,MOUSE],
	"middle_down":[-9,0,MOUSE], "middle_up":[-13,0,MOUSE],
	"tap":[-10,45,UI], "back":[-11,45,UI], "lock":[-10,65,UI],
	"equip":[-11,58,UI], "blocked":[-10,420,UI],
	"tick":[-12,250,CUE], "start":[-6,350,CUE], "pay":[-6,500,CUE],
	"rally":[-4,600,CUE], "ready":[-10,800,CUE], "evolve":[-9,1350,CUE],
	"warning":[-9,4200,CUE], "break":[-10,700,CUE],
	"victory":[-5,800,CUE], "defeat":[-6,800,CUE], "draw":[-7,800,CUE],
	"step":[-21,265,FIELD], "fall":[-19,335,FIELD],
	"shield":[-13,176,FIELD], "block":[-15,235,FIELD], "blade":[-14,137,FIELD],
	"dash":[-12,280,FIELD], "bolt":[-14,215,FIELD], "spark":[-16,210,FIELD],
	"chain":[-15,375,FIELD], "slam":[-11,330,FIELD], "paw":[-17,155,FIELD],
	"thrust":[-14,195,FIELD], "arrow":[-13,180,FIELD], "pierce":[-16,180,FIELD],
	"blink":[-12,380,FIELD], "knife":[-14,180,FIELD], "seed":[-16,255,FIELD],
	"splash":[-16,250,FIELD], "heal":[-14,750,FIELD], "tusk":[-12,275,FIELD],
	"stomp":[-10,560,FIELD], "cannon":[-11,340,FIELD], "burst":[-12,325,FIELD],
	"siege":[-13,340,FIELD],
}
const VARIANTS={"step":3,"blade":2,"paw":2,"equip":2,"mouse_down":3,"mouse_up":3}
const HIT=["shield","blade","spark","slam","paw","thrust","pierce","knife","splash","tusk"]
const BATTLE=preload("res://scripts/battle.gd")
var pools=[[],[],[],[]]
var handling_click=false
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
	for group in [FIELD,CUE,UI,MOUSE]:
		for i in [9,6,3,6][group]:
			var player=AudioStreamPlayer.new()
			player.bus="Battle" if group==FIELD else "Effects"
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
	next_field=0
	next_step=0
	duck_until=0
	field_gain=0.
	AudioServer.set_bus_volume_db(field_bus,0.)

func freeze(value:bool):
	frozen=value
	for group in [FIELD,CUE]:
		for player in pools[group]:
			if player.playing or player.stream_paused:
				player.stream_paused=value

func play(key:String, gain:=0.0):
	if not enabled:return
	var spec=BANK[key]
	var group=spec[2]
	if frozen and group in [FIELD,CUE]:return
	if handling_click and key in ["tap","back","equip","lock"]:return
	var now=Time.get_ticks_msec()
	var gate=key
	if key in ["rally","evolve"] and gain<0.:
		# An enemy signal must never delay our own horn or evolution.
		if now<next_allowed.get(key,0):return
		gate="enemy_"+key
	if now<next_allowed.get(gate,0):return
	# Limit ordinary hits in crowded fights, even at 2x speed.
	var ordinary=group==FIELD and key not in ["stomp","slam","heal","cannon","blink","chain","siege","burst"]
	if ordinary and now<next_field:return
	for player in pools[group]:
		if player.playing or player.stream_paused:continue
		var index=sequence.get(key,0)
		player.stream=clips[key][index]
		player.volume_db=spec[0]+gain
		player.play()
		if gate in ["rally","pay","warning","evolve"]:
			duck_until=maxi(duck_until,now+(1300 if gate=="rally" else 600))
		sequence[key]=(index+1)%clips[key].size()
		next_allowed[gate]=now+spec[1]
		if ordinary:next_field=now+48
		return

func at(key:String,x:float,camera:float,gain:=0.0):
	var distance=absf(x-camera-BATTLE.VIEW*.5)
	if distance>BATTLE.VIEW*.5+280.:return
	play(key,gain-clampf((distance-500.)/45.,0.,13.))

func march(actors:Array,camera:float):
	if not enabled or frozen:return
	var now=Time.get_ticks_msec()
	if now<next_step:return
	next_step=now+120
	for actor in actors:
		if actor.s.walk and actor.visible and absf(actor.s.x-camera-BATTLE.VIEW*.5)<790.:
			at("step",actor.s.x,camera)
			next_step=now+[380,435,360][sequence.get("step",0)]
			return

func battle_event(kind,s,other,camera:float):
	if not enabled or frozen:return
	match kind:
		"spawn":
			if s.team==0:play("equip")
		"pay":play("pay")
		"boost":
			if s.team:at("rally",s.x,camera,-10.)
		"evolve":
			if s.team:at("evolve",s.x,camera,-6.)
			else:play("evolve")
		"hit":
			if s.type==9 and s.strike%3==0:return # stomp has its own event
			var key=HIT[s.type]
			if s.ranged and other.type==0:key="block"
			at(key,other.x,camera)
		"cannon":at("cannon",BATTLE.GATE if s.team else BATTLE.WORLD-BATTLE.GATE,camera)
		"defend":at("burst",s.x,camera)
		"siege":
			if s.team:play("warning")
			at("siege",BATTLE.GATE if s.team else BATTLE.WORLD-BATTLE.GATE,camera)
		"fall","dash","blink","arrow","seed","bolt","heal","chain","stomp":
			at(kind,s.x,camera)

