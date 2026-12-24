extends Node

const HOME=preload("res://audio/banners.ogg")
const SNOW=preload("res://audio/frostline.ogg")
const GRASS=preload("res://audio/orchard.ogg")
var active=AudioStreamPlayer.new()
var outgoing=AudioStreamPlayer.new()
var stream:AudioStreamOggVorbis:
	get:return active.stream
var playing:bool:
	get:return active.playing
var blend=1.
var gain=0.
var target=0.

func _ready():
	for track in [HOME,SNOW,GRASS]:track.loop=true
	for player in [active,outgoing]:
		player.bus=&"Music"
		add_child(player)
	set_process(false)

func select(track:AudioStreamOggVorbis):
	if playing and stream==track:return
	var old=active
	active=outgoing
	outgoing=old
	# Returning to the previous screen during a fade reverses it in place.
	if playing and stream==track:
		blend=1.-blend
	else:
		active.stop()
		active.stream=track
		blend=0.
		active.volume_db=-70.
		active.play()
	set_process(true)

func stop():
	active.stop()
	outgoing.stop()
	gain=0.
	blend=1.
	set_process(false)

func _process(delta):
	# Fade in real time, independent of battle speed and simulation pauses.
	gain=move_toward(gain,target,delta*(72. if target<gain else 10.))
	blend=minf(1.,blend+delta/.85)
	active.volume_db=gain+linear_to_db(maxf(.0003,sin(blend*PI*.5)))
	if outgoing.playing:
		outgoing.volume_db=gain+linear_to_db(maxf(.0003,cos(blend*PI*.5)))
		if blend>=1.:outgoing.stop()
