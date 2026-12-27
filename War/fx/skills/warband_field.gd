extends "res://fx/skills/warband.gd"
const Rules=preload("res://scripts/battle.gd")
const LIMIT=128
const Melee=preload("res://fx/skills/melee_field.gd")
const IMPACTS=preload("res://fx/skills/impacts.tres")
const SHEET=preload("res://fx/skills/impacts.png")

class Action:
	var kind:String
	var origin:Vector2
	var end:Vector2
	var age:float
	var duration:float
	var side:int
	var tier:int
	var height:float
	var follows:Rules.Soldier
	var damage:int
	var compact:bool

var active:Array[Action]=[]
var pool:Array[Action]=[]

func give_back(i):
	var item=active.pop_at(i)
	item.follows=null
	pool.append(item)

func clear():
	while not active.is_empty():give_back(active.size()-1)

func advance(step):
	for i in range(active.size()-1,-1,-1):
		var item=active[i]
		item.age+=step
		if item.age>=item.duration or (item.follows and item.follows.dead):
			give_back(i)

func add(kind,p,q,dir,duration,tier=0,height=80.,target=null,delay=0.,damage=0):
	if active.size()>=LIMIT:return
	var item=Action.new() if pool.is_empty() else pool.pop_back()
	# Keep one detailed instance at overlapping contact points. Commit the
	# choice at birth so a growing field doesn't change an existing effect.
	item.compact=false
	if active.size()>=9 and kind not in ["arrow","seed","blink","number"]:
		var at=Vector2(target.x,target.y) if target else q
		for previous in active:
			if previous.compact:continue
			if previous.kind!=kind and not (kind in ["club","knife","lance","tusk"] and previous.kind in ["club","knife","lance","tusk"]):continue
			var there=Vector2(previous.follows.x,previous.follows.y) if previous.follows else previous.end
			if there.distance_squared_to(at)<(15000. if kind in ["stomp","bloom"] else 8000.):
				item.compact=true
				break
	item.kind=kind
	item.origin=p
	item.end=q
	item.age=-delay
	item.duration=duration
	item.side=dir
	item.tier=tier
	item.height=height
	item.follows=target
	item.damage=damage
	active.append(item)

# The simulation emits all arrows on the same tick, each with a separate impact
# deadline. Convert those deadlines into launches without changing damage timing.
func projectile(s,target,deadline,crystal_point:=Vector2.ZERO):
	if target==null:
		add("arrow" if s.type==6 else "seed",Vector2(s.x,s.y),crystal_point,s.dir,deadline,0,0.)
		return
	var travel=absf(target.x-s.x)/835.+.06
	var delay=maxf(0.,deadline-travel)
	var tier=1+roundi(delay/.105) if s.type==6 and s.strike%4==0 else 0
	add("arrow" if s.type==6 else "seed",Vector2(s.x,s.y),Vector2.ZERO,s.dir,travel,tier,Rules.UNITS[target.type].size,target,delay)

func crystal_hit(s,point:Vector2,power):
	# The contact is already in world coordinates, no soldier chest offset.
	var p=Vector2(s.x,s.y)
	match s.type:
		4:add("club",p,point,s.dir,.28,s.surround,0.,null,0.,power)
		5:add("lance",p,point,s.dir,.4,0,0.,null,0.,power)
		6:add("feather",p,point,s.dir,.26,0,0.,null,0.,power)
		7:add("knife",p,point,s.dir,.36,0,0.,null,0.,power)
		8:add("bud",p,point,s.dir,.32,0,0.,null,0.,power)
		9:add("tusk",p,point,s.dir,.39,1,0.,null,0.,power)

func hit(s,target,power):
	var p=Vector2(s.x,s.y)
	var q=Vector2(target.x,target.y)
	var h=Rules.UNITS[target.type].size*(1.2 if target.evo else 1.)
	match s.type:
		4:add("club",p,q,s.dir,.28,s.surround,h,null,0.,power)
		5:add("lance",p,q,s.dir,.4,int(target.type==3 or target.type==9),h,null,0.,power)
		6:add("feather",p,q,s.dir,.26,0,h,null,0.,power)
		7:add("knife",p,q,s.dir,.36,int(s.strike==1),h,null,0.,power)
		8:add("bud",p,q,s.dir,.32,0,h,null,0.,power)
		9:
			# Stomp's contact position was captured before the knockback.
			if s.strike%3!=0:add("tusk",p,q,s.dir,.39,0,h,null,0.,power)
			elif power>=56:add("number",p,q,s.dir,.27,0,h,null,0.,power)

func windups(c,actors,interpolation):
	for actor in actors:
		if not actor.visible:continue
		var s:Rules.Soldier=actor.s
		if not s.pending or s.stun>0.:continue
		var pace=(1.35 if s.buff>0. else 1.)*(1.15 if s.evo else 1.)
		var u=1.-maxf(0.,s.wind-interpolation*pace)/Rules.UNITS[s.type].wind
		if s.type>=4 and s.type<=9:windup(c,s.type,actor.position,s.dir,u,s.special_attack)
		elif s.type==0 or s.type==3 or s.type==10:Melee.windup(c,actor,s,u)

func paint_pass(c,ground,game):
	spring=game.land.spring
	crowded=active.size()>18 or game.all_actors.size()>90
	if not ground:
		lights=game.spell_lights
		windups(c,game.all_actors,game.accumulator)
	for item in active:
		if ground and item.kind!="blink" and item.kind!="bloom" and item.kind!="stomp":continue
		var t=item.age+game.accumulator
		if t<0. or t>=item.duration:continue
		var q=item.end
		if item.follows:q=Vector2(item.follows.x,item.follows.y)
		if absf(q.x-game.cam_display-800.)>1460.:continue
		if item.compact:
			if not ground:echo_hit(c,item,q,t/item.duration)
		elif not crowded or not paint_cached(c,item,q,t/item.duration,ground):
			paint_skill(c,item.kind,item.origin,q,t,item.duration,item.side,item.tier,item.height,ground)
		if not ground and not item.compact and item.damage>=56 and t<.27:
			game.ui.number(c,q-Vector2(22.,item.height*.47+36.+32.*t/.27),str(item.damage),1.-t/.27)
	lights=null

func echo_hit(c,item:Action,q:Vector2,u:float):
	var center=q-Vector2(0.,item.height*.47)
	var color=GOLD
	match item.kind:
		"stomp","lance","tusk":color=ICE
		"bloom","bud","feather":color=MINT
		"knife":color=PINK
	var a=1.-smoothstep(.16,.8,u)
	if item.kind=="bloom":
		if a<.01:return
		center.y-=u*item.height*.8
		c.draw_line(center-Vector2(6,0),center+Vector2(6,0),Color(MINT,a),3.)
		c.draw_line(center-Vector2(0,6),center+Vector2(0,6),Color(MINT,a),3.)
	elif item.kind=="stomp":
		halo(c,q,Vector2(112,31),Color(ICE,a))
	glint(c,center,12.*a,color,a,u*3.)

# The atlas only covers effects anchored to one point. Projectiles, spears
# and blinks still follow both world positions at the live render rate.
func paint_cached(c:CanvasItem,item:Action,q:Vector2,u:float,ground:bool)->bool:
	var at:=q-Vector2(0,item.height*.47)
	var key:=item.kind
	var scale_xy:=Vector2.ONE*(.82 if active.size()>30 else 1.)
	var dir:=item.side
	match item.kind:
		"stomp":
			key=("ice_floor_grass" if spring else "ice_floor") if ground else "ice_front"
			at=q
			dir=1
			if not ground:shine(at,GOLD,.94*(1.-smoothstep(.06,.42,u)))
		"bloom":
			key="roots" if ground else "petals"
			at=q
			dir=1
			scale_xy=Vector2(clampf(item.height*.54,32.,53.)/44.28,(item.height+28.)/110. if not ground else 1.)
			if not ground:shine(at-Vector2(0.,item.height*.57+u*19.),MINT,.42*(1.-smoothstep(.41,1.,u)))
		"club":
			if item.tier>0:
				key="pack"
				scale_xy=Vector2.ONE*((1.+item.tier*.054)/1.054)
				shine(at,AMBER,.36*(1.-smoothstep(.04,.54,u)))
		"knife":
			if item.tier>0:key="cross"
			shine(at,PINK,.42*(1.-smoothstep(.05,.76,u)))
		"tusk":
			if item.tier>0:key="ram"
			shine(at,ICE,.47*(1.-smoothstep(.13,.86,u)))
		"bud","feather":pass
		"number":return true
		_:return false
	IMPACTS.paint(c,SHEET,key,at,dir,u,scale_xy)
	return true

func missile_art(c,tip,v,n,tier,seed,u,inner,outer):
	if not crowded:
		super(c,tip,v,n,tier,seed,u,inner,outer)
		return
	var key="seed" if seed else ("gold" if tier==2 else ("volley" if tier>0 else "arrow"))
	IMPACTS.paint(c,SHEET,key,tip,1,u,Vector2.ONE,v.angle())
