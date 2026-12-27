extends "res://fx/skills/fox_ink.gd"

# Only the presentation crosses the opponent. The simulation keeps its melee slot.
const Poses=preload("res://scripts/poses.gd")
const ECHO=preload("res://fx/skills/echo.gdshader")
const UNIT=.35
const IMPACTS=preload("res://fx/skills/impacts.tres")
const SHEET=preload("res://fx/skills/impacts.png")
const FX_SCALE=Vector2.ONE/IMPACTS.RIG_SCALE
var crowded=false
var echoes=[]
var start_age=0.
var hit_age=-1.
var origin=Vector2.ZERO
var destination=Vector2.ZERO
var contact=Vector2.ZERO
var cross=false
var waiting=false
var pace=1.
var end_point=Vector2.ZERO

func setup(art):
	for i in 4:
		var shadow_art=Sprite2D.new()
		shadow_art.texture=art.texture
		shadow_art.hframes=art.hframes
		shadow_art.vframes=art.vframes
		shadow_art.centered=false
		shadow_art.offset=art.offset
		shadow_art.scale=art.scale/UNIT
		shadow_art.frame=Poses.SPECIAL+i*2
		shadow_art.z_index=-3
		shadow_art.material=ShaderMaterial.new()
		shadow_art.material.shader=ECHO
		add_child(shadow_art)
		echoes.append(shadow_art)

func launch(s,victim):
	start_age=s.age
	hit_age=-1.
	scale=Vector2(s.dir,1.)*UNIT
	origin=s.previous
	cross=s.pending or (absf(victim.y-s.y)<=64. and s.cd<=0.)
	waiting=not cross
	destination=Vector2(victim.x+s.dir*102.,victim.y) if cross else Vector2(s.x,s.y)
	pace=1.35 if s.buff>0. else 1.
	show()

func landed(s,victim,height):
	hit_age=s.age
	contact=Vector2(victim.x,victim.y-height*.46)

func present(actor,age):
	var t=(age-start_age)*pace
	var dt=(age-hit_age)*pace if hit_age>=0. else -1.
	if dt>.59 or (hit_age<0. and t>.64):
		hide()
		return
	var run=clampf(t/.145,0.,1.)
	var back=smoothstep(.073,.218,dt) if hit_age>=0. else smoothstep(.27,.46,t)
	var reverse=cross and run>=1. and back<.5
	var goal=actor.position
	var landing=destination if cross else goal
	var current=origin.lerp(landing,run).lerp(goal,back)
	current.y-=12.*sin(run*PI)+10.*sin(back*PI)
	actor.position=current
	actor.body.scale.x=actor.s.dir*(-1. if reverse else 1.)
	position=origin-current
	var finish=(landing-origin)/scale
	for i in echoes.size():
		var u=(t-.033*i)/(.34-i*.023)
		var echo=echoes[i]
		echo.visible=u>0. and u<1.
		if echo.visible:
			echo.position=finish*(i*.223)-Vector2(45.*u,28.*sin(i*.223*PI))
			echo.material.set_shader_parameter("age",u)
	# The ink brush faces left. Mirror only the strike on a short frontal rush.
	var face=1. if cross else -1.
	front.scale.x=face
	bloom.scale.x=face
	var mark=(contact-origin)/scale*Vector2(face,1.)
	grip=mark+Vector2(153.,16.)
	sample_hit(dt,mark)
	end_point=finish
	sample(t)

func paint(c,over):
	if not over:
		if crowded:
			if clock<.74:IMPACTS.paint(c,SHEET,"dash_launch",Vector2(-51,0),1,clock/.74,FX_SCALE)
			if clock>=.14 and clock<.88:
				IMPACTS.paint(c,SHEET,"dash_land",end_point+Vector2(31,0),1,(clock-.14)/.74,FX_SCALE)
		else:
			dust(c,Vector2(-51,0),clock,1.,.89)
			dust(c,end_point+Vector2(31,0),clock-.14,-1.,.6)
		streams(c,clock,Vector2.ZERO,end_point)
		return
	if since_hit<0.:return
	halo(c,grip,Vector2.ONE*88,Color(FIRE,.86*(1.-smoothstep(.04,.32,since_hit))))
	if crowded:IMPACTS.paint(c,SHEET,"dash_cut",impact_point,1,since_hit/.59,FX_SCALE)
	else:cut(c,since_hit)
