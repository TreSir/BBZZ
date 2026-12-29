extends RefCounted
# Shared by the battle and the skill viewer.
# True 2.5D depth-wrapped "Frostgale Pierce" effect:
#   UNDER pass (behind actors & projected on ground plane):
#     - Ground perspective shockwave & wind wake at target's feet
#     - Far half of exit/entry slipstream rings & upper Mach cone (cooler/dimmer)
#     - Background tumbling feather-blades & back wind-cutter streaks
#   OVER pass (in front of actors):
#     - Near half of exit/entry rings & lower Mach cone (brighter/sharper)
#     - Horizontal piercing lance flash & cross-cut
#     - Foreground larger tumbling feather-blades & crisp speed needles
# Progress `u` rides inside vertex COLOR.a (pause/slow-mo/2x/scrub/pool safe).
const WIND=preload("res://fx/skills/wind_feather.gdshader")
const PIERCE_SHADER=preload("res://fx/skills/gale_pierce.gdshader")
const FEATHER_SHADER=preload("res://fx/skills/gale_feather.gdshader")

const JADE=Color("009e87")
const MINT=Color("42f5c5")
const GOLD=Color("ffc842")
const CREAM=Color("fffbe0")
const CYAN=Color("58ecff")
const DEEP_TEAL=Color("14999c")

const N=15
var front_parent:RID
var back_parent:RID

var canvas:RID
var mat:ShaderMaterial

var front_pierce_canvas:RID
var front_pierce_mat:ShaderMaterial
var front_feather_canvas:RID
var front_feather_mat:ShaderMaterial

var back_pierce_canvas:RID
var back_pierce_mat:ShaderMaterial
var ground_pierce_canvas:RID
var ground_pierce_mat:ShaderMaterial
var back_feather_canvas:RID

var idx=PackedInt32Array()
var points=PackedVector2Array()
var uv=PackedVector2Array()
var tint=PackedColorArray()
var quad_idx=PackedInt32Array([0,1,2,2,1,3])

func clear():
	clear_back()
	clear_front()

func clear_back():
	for item in [back_pierce_canvas,ground_pierce_canvas,back_feather_canvas]:
		if item.is_valid():RenderingServer.canvas_item_clear(item)

func clear_front():
	for item in [canvas,front_pierce_canvas,front_feather_canvas]:
		if item.is_valid():RenderingServer.canvas_item_clear(item)

func release():
	for item in [canvas,front_pierce_canvas,front_feather_canvas,back_pierce_canvas,ground_pierce_canvas,back_feather_canvas]:
		if item.is_valid():RenderingServer.free_rid(item)
	canvas=RID()
	front_pierce_canvas=RID()
	front_feather_canvas=RID()
	back_pierce_canvas=RID()
	ground_pierce_canvas=RID()
	back_feather_canvas=RID()
	front_parent=RID()
	back_parent=RID()

func init_mats():
	if not mat:
		mat=ShaderMaterial.new(); mat.shader=WIND
	if not front_pierce_mat:
		front_pierce_mat=ShaderMaterial.new()
		front_pierce_mat.shader=PIERCE_SHADER
		front_pierce_mat.set_shader_parameter("layer_mode",1.0)
	if not back_pierce_mat:
		back_pierce_mat=ShaderMaterial.new()
		back_pierce_mat.shader=PIERCE_SHADER
		back_pierce_mat.set_shader_parameter("layer_mode",-1.0)
	if not ground_pierce_mat:
		ground_pierce_mat=ShaderMaterial.new()
		ground_pierce_mat.shader=PIERCE_SHADER
		ground_pierce_mat.set_shader_parameter("layer_mode",0.0)
	if not front_feather_mat:
		front_feather_mat=ShaderMaterial.new(); front_feather_mat.shader=FEATHER_SHADER

func ensure_front(c):
	var p=c.get_canvas_item()
	if canvas.is_valid() and p==front_parent:return
	init_mats()
	front_parent=p
	if not canvas.is_valid():
		canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(canvas,-1)
		RenderingServer.canvas_item_set_material(canvas,mat.get_rid())
		idx.clear(); uv.clear()
		for i in N:
			var j=2*i
			idx.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
		for i in N+1:
			for edge in [-1.,1.]:uv.append(Vector2(float(i)/N,edge))
		points.resize(uv.size())
		tint.resize(uv.size())
	if not front_feather_canvas.is_valid():
		front_feather_canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(front_feather_canvas,0)
		RenderingServer.canvas_item_set_material(front_feather_canvas,front_feather_mat.get_rid())
	if not front_pierce_canvas.is_valid():
		front_pierce_canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(front_pierce_canvas,1)
		RenderingServer.canvas_item_set_material(front_pierce_canvas,front_pierce_mat.get_rid())
	for item in [canvas,front_feather_canvas,front_pierce_canvas]:
		RenderingServer.canvas_item_set_parent(item,front_parent)

func ensure_back(c):
	var p=c.get_canvas_item()
	if back_pierce_canvas.is_valid() and p==back_parent:return
	init_mats()
	back_parent=p
	if not ground_pierce_canvas.is_valid():
		ground_pierce_canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(ground_pierce_canvas,-2)
		RenderingServer.canvas_item_set_material(ground_pierce_canvas,ground_pierce_mat.get_rid())
	if not back_pierce_canvas.is_valid():
		back_pierce_canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(back_pierce_canvas,-1)
		RenderingServer.canvas_item_set_material(back_pierce_canvas,back_pierce_mat.get_rid())
	if not back_feather_canvas.is_valid():
		back_feather_canvas=RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_z_index(back_feather_canvas,0)
		RenderingServer.canvas_item_set_material(back_feather_canvas,front_feather_mat.get_rid())
	for item in [ground_pierce_canvas,back_pierce_canvas,back_feather_canvas]:
		RenderingServer.canvas_item_set_parent(item,back_parent)

func ribbon(c,p:Vector2,q:Vector2,peak:float,u:float,tier:int):
	if u<.018 or p.distance_squared_to(q)<900.:return
	ensure_front(c)
	var start=maxf(0.,u-(.62 if tier else .29))
	var width=[7.,12.,14.,16.][tier]*smoothstep(.0,.17,u)
	var ink=[JADE,JADE,Color("ff8720"),Color("00cdbd")][tier]
	tint.fill(Color(ink,u))
	for i in N+1:
		var t=float(i)/N
		var a=lerpf(start,u,t)
		var pos=p.lerp(q,a)-Vector2(0.,peak*sin(PI*a))
		var side=(q-p-Vector2(0.,peak*PI*cos(PI*a))).normalized().orthogonal()
		var span=side*width*(.26+.74*sin(t*PI*.83))
		points[2*i]=pos-span
		points[2*i+1]=pos+span
	RenderingServer.canvas_item_add_triangle_array(canvas,idx,points,tint,uv)

func add_pierce_quad(c,target:RID,center:Vector2,half_w:float,half_h:float,d:int,col:Color,u:float,tilt:float=0.0):
	var rx=Vector2.from_angle(tilt)*half_w
	var ry=Vector2.from_angle(tilt+PI*0.5)*half_h
	var pts=PackedVector2Array([center-rx-ry,center+rx-ry,center-rx+ry,center+rx+ry])
	var sx=float(d)
	var uvs=PackedVector2Array([Vector2(-sx,-1.),Vector2(sx,-1.),Vector2(-sx,1.),Vector2(sx,1.)])
	var vcol=Color(col.r,col.g,col.b,clampf(u,0.001,0.999))
	RenderingServer.canvas_item_add_triangle_array(target,quad_idx,pts,PackedColorArray([vcol,vcol,vcol,vcol]),uvs)

func add_feather_blade(target:RID,center:Vector2,angle:float,length:float,half_w:float,col:Color,u:float,flip_y:float=1.0):
	var dir=Vector2.from_angle(angle)
	var n=dir.orthogonal()*half_w
	var p0=center-dir*(length*0.42)
	var p1=center+dir*(length*0.58)
	var pts=PackedVector2Array([p0-n,p0+n,p1-n,p1+n])
	var uvs=PackedVector2Array([Vector2(0.,-flip_y),Vector2(0.,flip_y),Vector2(1.,-flip_y),Vector2(1.,flip_y)])
	var vcol=Color(col.r,col.g,col.b,clampf(u,0.001,0.999))
	RenderingServer.canvas_item_add_triangle_array(target,quad_idx,pts,PackedColorArray([vcol,vcol,vcol,vcol]),uvs)

# Sleek bow charge wrapping cleanly around the arrow shaft (front arc over, back arc behind!)
static func draw_bow(b,c,p:Vector2,d:int,u:float,big:bool,under:bool=false):
	var a=smoothstep(0.,.90,u)
	var bow=p+Vector2(d*30.,-39.)
	var orbit_ang=u*TAU*0.85
	var front_orbit=sin(orbit_ang)>=0.0
	var blade_pos=bow+Vector2(d*(-4.+cos(orbit_ang)*10.),sin(orbit_ang)*21.)
	if under:
		if not big or b.crowded:return
		b.feathers.ensure_back(c)
		b.sweep(c,bow+Vector2(-d*6.,0.),Vector2(10.,26.)*(1.-0.3*a),-PI*0.5 if d>0 else PI*0.5,PI,1.9*a,Color(DEEP_TEAL,0.72*a))
		if not front_orbit:
			b.feathers.add_feather_blade(b.feathers.back_feather_canvas,blade_pos,orbit_ang*0.5+float(d>0)*0.2+(PI if d<0 else 0.),17.,4.2,DEEP_TEAL,lerpf(0.35,0.12,a),-1.0)
		return
	b.feathers.ensure_front(c)
	b.glint(c,bow,11.*a,MINT,a,u*2.4)
	if not big:return
	if not b.crowded:
		for i in 2:
			var f=fposmod(u+i*0.45,1.0)
			var rx=lerpf(22.,6.,f)
			var ry=lerpf(30.,11.,f)
			var offset=Vector2(d*lerpf(-10.,14.,f),0.)
			b.sweep(c,bow+offset,Vector2(rx*0.42,ry),i*1.9+u*5.5,PI*1.35,2.2*(1.-f*0.35),Color(CYAN if i==0 else GOLD,sin(f*PI)*a))
		var needle_len=lerpf(26.,10.,a)
		for j in [-1,0,1]:
			var start=bow+Vector2(-d*(16.+absf(j)*10.)*(1.-a*0.6),j*14.*(1.-a*0.72))
			b.trail(c,bow+Vector2(d*8.*a,0.),start-Vector2(d*needle_len,0.),2.1*a,Color(CREAM if j==0 else MINT,a))
		b.shine(bow,CYAN,.42*a)
	if front_orbit:
		b.feathers.add_feather_blade(b.feathers.front_feather_canvas,blade_pos,orbit_ang*0.5+float(d>0)*0.2+(PI if d<0 else 0.),23.5,5.6,MINT,lerpf(0.35,0.12,a),1.0)

# True 2.5D depth-wrapped "Frostgale Pierce" burst!
# Splits rings, Mach cone, ground wake, and tumbling feather-blades across
# UNDER (behind the target + floor) and OVER (in front of the target)!
static func burst(b,c,p:Vector2,d:int,u:float,ground:bool=false,feet_y:float=0.0):
	if u<0. or u>=.98:return
	var fade=1.-smoothstep(.25,.96,u)
	var ease=1.-pow(1.-minf(1.,u*2.2),3.)
	var tilt=0.05*float(d)
	var center=p+Vector2(d*14.*ease,0.)
	var feet=Vector2(p.x+d*10.*ease,feet_y)

	# 8 tumbling feather-blades with explicit 3D depth Z (-1 = behind actor, +1 = near camera!)
	# [depth_z, spread_y, speed_x, len, hw, spin, lag, color]
	var specs=[
		[-1.0, -48.0, 114.0, 25.0, 5.6, -2.6, 0.00, DEEP_TEAL], # far upper behind cape!
		[-1.0, -18.0, 134.0, 22.0, 4.9, -1.8, 0.04, JADE],      # far mid-back behind body!
		[-1.0,  26.0,  86.0, 21.0, 4.8,  2.9, 0.07, DEEP_TEAL], # far lower behind legs!
		[-1.0, -60.0,  78.0, 20.0, 4.5, -3.4, 0.09, JADE],      # far high trailing!
		[ 1.0,  42.0, 108.0, 34.0, 7.6,  2.8, 0.01, MINT],      # near big lower sweeping across!
		[ 1.0, -28.0, 126.0, 31.0, 7.0, -1.9, 0.03, GOLD],      # near golden hero blade!
		[ 1.0,  14.0, 146.0, 27.0, 6.2,  1.5, 0.02, CYAN],      # near fastest center blade!
		[ 1.0,  52.0,  88.0, 24.0, 5.6,  3.2, 0.06, MINT],      # near low foreground!
	]

	if ground:
		b.feathers.ensure_back(c)
		# Projected ground perspective shockwave anchored right at the target's feet!
		b.feathers.add_pierce_quad(c,b.feathers.ground_pierce_canvas,feet,104.+ease*32.,25.+ease*7.,d,MINT,u,0.0)
		if b.crowded:return
		# Far half of exit/entry slipstream rings & upper Mach cone BEHIND target!
		b.feathers.add_pierce_quad(c,b.feathers.back_pierce_canvas,center,98.+ease*24.,74.+ease*14.,d,MINT,u,tilt)
		# Far-side tumbling feather-blades behind target (smaller & cooler for aerial perspective!)
		for i in specs.size():
			var sp=specs[i]
			if sp[0]>=0.0:continue
			var lu=(u-sp[6])/(1.0-sp[6])
			if lu<=0.0 or lu>=0.98:continue
			var out=1.-pow(1.-minf(1.,lu*1.6),3.)
			var pos=p+Vector2(float(d)*(10.0+sp[2]*out),sp[1]*out+lu*lu*8.0)
			var rot=atan2(sp[1]*0.48,float(d)*sp[2])+sp[5]*lu*(1.-lu*0.45)
			var s=lerpf(0.68,0.92,sin(minf(1.,lu*1.8)*PI*0.5))*(1.-lu*0.30)
			b.feathers.add_feather_blade(b.feathers.back_feather_canvas,pos,rot,sp[3]*s,sp[4]*s,sp[7],lu,-1.0)
		# Far-side subtle velocity needle passing behind target
		for k in 3:
			var sy=-12.0-float(k)*18.0
			var prog=clampf((u-k*0.03)*1.6,0.0,1.0)
			var travel=1.-pow(1.-prog,3.)
			var tip=p+Vector2(float(d)*(18.0+(76.+k*24.)*travel),sy*travel)
			b.trail(c,tip,tip-Vector2(float(d)*(20.0-prog*10.0),sy*0.14),1.0*(1.-prog*0.4),Color(CYAN,(1.-smoothstep(0.15,0.90,prog))*0.65))
		return

	# === OVER PASS (IN FRONT OF TARGET) ===
	b.feathers.ensure_front(c)
	b.feathers.add_pierce_quad(c,b.feathers.front_pierce_canvas,center,98.+ease*24.,74.+ease*14.,d,MINT,u,tilt)
	if b.crowded:
		b.shine(p,CYAN,.52*fade)
		return
	b.shine(p+Vector2(d*18.*ease,0.),MINT,.88*fade)

	# Near-side larger brighter tumbling feather-blades sweeping in front of target!
	for i in specs.size():
		var sp=specs[i]
		if sp[0]<0.0:continue
		var lu=(u-sp[6])/(1.0-sp[6])
		if lu<=0.0 or lu>=0.98:continue
		var out=1.-pow(1.-minf(1.,lu*1.6),3.)
		var pos=p+Vector2(float(d)*(16.0+sp[2]*out),sp[1]*out+lu*lu*12.0)
		var rot=atan2(sp[1]*0.48,float(d)*sp[2])+sp[5]*lu*(1.-lu*0.45)
		var s=lerpf(0.88,1.22,sin(minf(1.,lu*1.8)*PI*0.5))*(1.-lu*0.26)
		b.feathers.add_feather_blade(b.feathers.front_feather_canvas,pos,rot,sp[3]*s,sp[4]*s,sp[7],lu,1.0)

	# Crisp near-side velocity needles & wind dust
	for k in 4:
		var sy=(b.noise(k+3.1)-0.32)*58.0
		var speed=92.0+b.noise(k+11.4)*78.0
		var prog=clampf((u-k*0.025)*1.6,0.0,1.0)
		var travel=1.-pow(1.-prog,3.)
		var tip=p+Vector2(float(d)*(22.0+speed*travel),sy*travel+prog*prog*5.0)
		var seg_len=(22.0+b.noise(k+7.7)*18.0)*(1.0-prog*0.65)
		b.trail(c,tip,tip-Vector2(float(d)*seg_len,sy*0.14),1.25*(1.-prog*0.5),Color(CREAM if k%2==0 else CYAN,(1.-smoothstep(0.15,0.92,prog))*0.92))

	for m in 7:
		var th=b.noise(m+21.0)*1.30-0.65
		var dist=(30.0+b.noise(m+31.0)*88.0)*(1.-pow(1.-u,3.))
		var gp=p+Vector2(float(d)*cos(th)*dist,sin(th)*dist+u*u*24.0-12.0*u)
		var ga=(1.-smoothstep(0.24,0.95,u))*(0.55+0.45*b.noise(m+40.0))
		b.star(c,gp,3.8*ga,Color(CREAM if m%3==0 else GOLD,ga),th+u*5.0)