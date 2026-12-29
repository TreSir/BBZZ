@tool
extends Line2D
# Keep the golden bowstring locked to the evaluated bow tips and nock/rebound markers.
# Supports live editor scrubbing, AnimationPlayer.seek(), and crisp subpixel rendering.
@export var top:Marker2D
@export var pull:Marker2D
@export var bottom:Marker2D
@export var free_string:Marker2D
@export var arrow:Polygon2D

var sheen:Line2D

func _ready():
	if not has_node("Sheen"):
		sheen=Line2D.new()
		sheen.name="Sheen"
		sheen.width=1.5
		sheen.default_color=Color("fff6cc")
		sheen.antialiased=true
		sheen.begin_cap_mode=Line2D.LINE_CAP_ROUND
		sheen.end_cap_mode=Line2D.LINE_CAP_ROUND
		sheen.joint_mode=Line2D.LINE_JOINT_ROUND
		add_child(sheen)
	else:
		sheen=get_node("Sheen")
	var player=get_node("../AnimationPlayer")
	if not player.mixer_applied.is_connected(sync):player.mixer_applied.connect(sync)
	set_process(Engine.is_editor_hint())
	sync()

func _process(_dt):
	sync()

func sync():
	if not (top and pull and bottom and free_string and arrow):return
	var middle=pull if arrow.visible else free_string
	var pts=PackedVector2Array([to_local(top.global_position),to_local(middle.global_position),to_local(bottom.global_position)])
	points=pts
	if sheen:sheen.points=pts
