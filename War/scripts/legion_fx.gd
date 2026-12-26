extends Node2D
const AURA=preload("res://fx/legion_aura.gdshader")
const SKILLS=preload("res://scripts/battle.gd").LEGION_SKILLS
const DURATION=[SKILLS.rally.duration,SKILLS.ward.duration,SKILLS.renew.visual_time]
const LIMIT=36
var pool=[]
var used=0
var occupied={}

func clear():
	for i in used:pool[i].hide()
	used=0

func update(actors):
	var n=0
	occupied.clear()
	for actor in actors:
		if not actor.visible:continue
		var s=actor.s
		if s.team!=0 or s.dead:continue
		var mode=0
		var left=s.buff
		if s.barrier>0. or s.barrier_flash>0.:
			mode=1
			left=s.barrier_time if s.barrier>0. else s.barrier_flash
		elif s.renew_time>0.:
			mode=2
			left=s.renew_time
		if left<=0.:continue
		# In a crowd, share the large aura. Every unit retains its own status bar.
		var cell=Vector2i(actor.position/Vector2(68,52))
		if occupied.has(cell):continue
		occupied[cell]=true
		if n==pool.size():
			var node=ColorRect.new()
			node.mouse_filter=Control.MOUSE_FILTER_IGNORE
			node.material=ShaderMaterial.new()
			node.material.shader=AURA
			add_child(node)
			pool.append(node)
		var aura=pool[n]
		var h=maxf(74.,actor.h*actor.grow)
		var size=h*1.74
		aura.size=Vector2.ONE*size
		aura.position=actor.position-Vector2(size*.5,size*.58+h*.5)
		aura.material.set_shader_parameter("state",Vector4(mode,left,s.barrier_flash/.22,s.id*.81))
		aura.material.set_shader_parameter("age",DURATION[mode]-left)
		aura.show()
		n+=1
		if n==LIMIT:break
	for i in range(n,used):pool[i].hide()
	used=n
