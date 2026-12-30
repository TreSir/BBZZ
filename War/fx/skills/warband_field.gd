extends "res://fx/skills/warband.gd"
const Rules=preload("res://scripts/battle.gd")
const LIMIT=128
const Penguin=preload("res://fx/skills/penguin.gd")
const Porcupine=preload("res://fx/skills/porcupine.gd")
const Lynx=preload("res://fx/skills/lynx.gd")
var ice_nodes=[]

# This pool is separate from impact culling: a live slow zone must stay visible.
func sync_ice(game):
	var n=0
	for side in game.b.frost_zones:
		for zone in side:
			if n==ice_nodes.size():
				var ice=Penguin.make_pool()
				ice.z_index=-1
				game.ground_fx.add_child(ice)
				ice_nodes.append(ice)
			var ice=ice_nodes[n]
			ice.position=zone.point
			ice.visible=true
			Penguin.sample_pool(ice,ice_phase(zone,game))
			n+=1
	for i in range(n,ice_nodes.size()):ice_nodes[i].hide()

func ice_phase(zone,game)->float:
	return ((game.b.ticks-zone.born)*Rules.STEP+game.accumulator)/Rules.Units.PERKS.frost_duration

func statuses(c,ground,game):
	if not game.b:return
	for side in game.b.frost_zones:
		for zone in side:
			Penguin.paint(self,c,"frost_pool",zone.point,zone.point,1,ice_phase(zone,game),ground,crowded)
	for actor in game.all_actors:
		if not actor.visible:continue
		var s:Rules.Soldier=actor.s
		if ground and s.chilled:
			Penguin.paint(self,c,"frost_ring",actor.position,actor.position,s.dir,fmod(s.age+game.accumulator,1.),true,crowded)
		elif not ground and s.toxic_until>game.b.elapsed:
			var u=1.-(s.toxic_until-game.b.elapsed-game.accumulator)/Rules.Units.PERKS.toxic_duration
			Porcupine.paint(self,c,"toxic",actor.position,actor.position-Vector2(0,actor.h*.54),s.dir,u,false,crowded)
const Firework=preload("res://fx/skills/firework.gd")
const Drummer=preload("res://fx/skills/drummer.gd")
const Melee=preload("res://fx/skills/melee_field.gd")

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
	var source_height:float
	var source_id:int

var active:Array[Action]=[]
var pool:Array[Action]=[]

func give_back(i):
	var item=active.pop_at(i)
	item.follows=null
	pool.append(item)

func clear():
	for ice in ice_nodes:ice.hide()
	feathers.clear()
	vfx.clear()
	while not active.is_empty():give_back(active.size()-1)

func advance(step):
	for i in range(active.size()-1,-1,-1):
		var item=active[i]
		item.age+=step
		if item.age>=item.duration or (item.follows and item.follows.dead and item.kind not in ["festival","pool_ball"]):
			give_back(i)

func add(kind,p,q,dir,duration,tier=0,height=80.,target=null,delay=0.,damage=0,caster=null):
	if active.size()>=LIMIT:return
	var item=Action.new() if pool.is_empty() else pool.pop_back()
	item.compact=false
	if active.size()>=9 and kind not in ["arrow","seed","blink","number","snowball","beat","echo","shell","festival","chill","pool_ball","ember"]:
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
	item.source_height=Rules.height(caster) if caster else 0.
	if not caster and kind in ["chill","pool_ball"]:item.source_height=Rules.UNITS[Rules.PENGUIN].size
	if not caster and kind in ["ember","summon_cast"]:item.source_height=Rules.UNITS[Rules.LYNX].size
	item.source_id=caster.id if caster else -1
	active.append(item)

func projectile(s,target,deadline,crystal_point:=Vector2.ZERO):
	if target==null:
		add("arrow" if s.type==6 else "seed",Vector2(s.x,s.y),crystal_point,s.dir,deadline,0,0.)
		return
	var travel=absf(target.x-s.x)/835.+.06
	var delay=maxf(0.,deadline-travel)
	var tier=1+roundi(delay/.105) if s.type==6 and s.strike%4==0 else 0
	add("arrow" if s.type==6 else "seed",Vector2(s.x,s.y),Vector2.ZERO,s.dir,travel,tier,Rules.height(target),target,delay)

func crystal_hit(s,point:Vector2,power):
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
	var h=Rules.height(target)
	match s.type:
		4:add("club",p,q,s.dir,.28,s.surround,h,null,0.,power)
		5:add("lance",p,q,s.dir,.4,int(target.type==3 or target.type==9),h,null,0.,power)
		6:add("feather",p,q,s.dir,.26,0,h,null,0.,power)
		7:add("knife",p,q,s.dir,.36,int(s.strike==1),h,null,0.,power)
		8:add("bud",p,q,s.dir,.32,0,h,null,0.,power)
		9:
			if s.strike%3!=0:add("tusk",p,q,s.dir,.39,0,h,null,0.,power)
			elif power>=56:add("number",p,q,s.dir,.27,0,h,null,0.,power)

func windups(c,actors,interpolation):
	for actor in actors:
		if not actor.visible:continue
		var s:Rules.Soldier=actor.s
		if not s.pending or s.stun>0.:continue
		var pace=(1.35 if s.buff>0. else 1.)*(1.15 if s.evo else 1.)
		var u=1.-maxf(0.,s.wind-interpolation*pace)/Rules.UNITS[s.type].wind
		if s.summoned:continue
		if s.type==Rules.PENGUIN:
			Penguin.paint(self,c,"pool_wind" if s.special_attack else "chill_wind",actor.position,actor.position,s.dir,u,false,crowded,Rules.height(s))
		elif s.type==Rules.PORCUPINE:
			Porcupine.paint(self,c,"thorn_wind",actor.position,actor.position,s.dir,u,false,crowded)
		elif s.type==Rules.LYNX:
			Lynx.paint(self,c,"ember_wind",actor.position,actor.position,s.dir,u,false,crowded,Rules.height(s))
		elif s.throwing:
			var tip=Vector2(-24.,-20.).lerp(Vector2(-17.,-42.),smoothstep(0.,.64,u))
			tip=tip.lerp(Vector2(1.,-53.),smoothstep(.64,.9,u))
			tip=tip.lerp(Vector2(21.,-34.),smoothstep(.9,1.,u))
			snow_orb(c,actor.position+tip*Vector2(s.dir,1.),smoothstep(.0,.52,u))
		elif s.type==Rules.PANDA:
			Firework.paint(self,c,"lit_fuse" if s.special_attack else "fuse",actor.position,actor.position,s.dir,u,false,crowded)
		elif s.type==Rules.DRUMMER and s.special_attack:
			var p=actor.position+Vector2(s.dir*21,-27)
			var ci=vfx.item_for(c,true,"lance",3,1.0,2)
			vfx.quad(ci,p,32.*u,18.*u,MINT,u,0.0)
		elif s.type>=4 and s.type<=9:windup(c,s.type,actor.position,s.dir,u,s.special_attack)
		elif s.type==0 or s.type==3 or s.type==10:Melee.windup(self,c,actor,s,u)

func paint_pass(c,ground,game):
	spring=game.land.spring
	crowded=active.size()>18 or game.all_actors.size()>90
	if ground:
		feathers.clear_back()
		vfx.clear_back()
		for actor in game.all_actors:
			if not actor.visible or actor.s.type!=6 or not actor.s.pending or actor.s.stun>0.:continue
			var s:Rules.Soldier=actor.s
			var pace=(1.35 if s.buff>0. else 1.)*(1.15 if s.evo else 1.)
			var u=1.-maxf(0.,s.wind-game.accumulator*pace)/Rules.UNITS[6].wind
			WindFeather.draw_bow(self,c,actor.position,s.dir,u,s.special_attack,true)
	else:
		feathers.clear_front()
		vfx.clear_front()
		lights=game.spell_lights
		windups(c,game.all_actors,game.accumulator)
	statuses(c,ground,game)
	for item in active:
		if item.kind=="number":continue
		if ground and item.kind in ["arrow","seed","feather","bud"]:continue
		var t=item.age+game.accumulator
		if t<0. or t>=item.duration:continue
		var q=item.end
		if item.follows:q=Vector2(item.follows.x,item.follows.y)
		if absf(q.x-game.cam_display-800.)>1460.:continue
		var u=t/item.duration
		if item.kind in ["shell","festival","pop","bounce","fireworks"]:
			Firework.paint(self,c,item.kind,item.origin,q-Vector2(0.,item.height*.47),item.side,u,ground,item.compact or crowded)
		elif item.kind in ["beat","beat_hit","echo","echo_hit","resonate"]:
			Drummer.paint(self,c,item.kind,item.origin,q-Vector2(0.,item.height*.47),item.side,u,ground,item.compact or crowded)
		elif item.kind in ["chill","pool_ball","chill_hit"]:
			if not ground:Penguin.paint(self,c,item.kind,item.origin,q-Vector2(0,item.height*.47),item.side,u,false,item.compact or crowded,item.source_height)
		elif item.kind in ["thorn_hit","thorns_burst"]:
			if not ground or item.kind=="thorns_burst":Porcupine.paint(self,c,item.kind,item.origin,q-Vector2(0,item.height*.47),item.side,u,ground,item.compact or crowded)
		elif item.kind in ["ember","ember_hit","summon_cast","summon_pop","wisp_hit","wisp_mist"]:
			var caster=game.sprites.get(item.source_id) if item.kind=="summon_cast" and not ground else null
			Lynx.paint(self,c,item.kind,item.origin,q-Vector2(0,item.height*.47),item.side,u,ground,item.compact or crowded,item.source_height,caster)
		elif item.compact:
			if not ground:echo_hit(c,item,q,u)
		elif item.kind in ["snowball","powder","icebreak","cover"]:
			frontline(c,item,q,u,ground)
		else:
			paint_skill(c,item.kind,item.origin,q,t,item.duration,item.side,item.tier,item.height,ground)
		if not ground and not item.compact and item.damage>=56 and t<.27:
			game.ui.number(c,q-Vector2(22.,item.height*.47+36.+32.*t/.27),str(item.damage),1.-t/.27)
	lights=null

func echo_hit(c,item:Action,q:Vector2,u:float):
	var center=q-Vector2(0.,item.height*.47)
	var color=GOLD
	match item.kind:
		"stomp","lance","tusk","cover","icebreak","powder":color=ICE
		"bloom","bud","feather","pinions":color=MINT
		"knife":color=PINK
	if item.kind=="stomp":
		var gi=vfx.item_for(c,true,"burst",0,1.0,1)
		vfx.quad(gi,q,72.,24.,ICE,u,0.0)
	fx_glint(c,true,center,14.,color,u,u*3.)

func snow_orb(c,p:Vector2,size:float):
	if size<.05:return
	var oi=vfx.item_for(c,true,"lance",2,1.0,2)
	vfx.quad(oi,p,17.*size,17.*size,ICE,0.35,0.0)

func frontline(c,item:Action,q:Vector2,u:float,ground:bool):
	var mid=q-Vector2(0.,item.height*.47)
	var d=item.side
	var a=1.-smoothstep(.15,1.,u)
	match item.kind:
		"snowball":
			if ground:return
			var p=item.origin
			var lift=clampf(absf(mid.x-p.x)*.32,32.,56.)
			var spine=PackedVector2Array()
			for i in 8:
				var f=maxf(0.,u-(7-i)*.038)
				spine.append(p.lerp(mid,f)-Vector2(0.,4.*lift*f*(1.-f)))
			var bi=vfx.item_for(c,true,"beam",2,1.0,0)
			vfx.ribbon(bi,spine,8.0,ICE,u,0.7)
			snow_orb(c,spine[-1],1.0)
		"powder":
			if ground:
				var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
				vfx.quad(gi,q,52.,15.,ICE,u,0.0)
				return
			fx_glint(c,true,mid,20.,ICE,u,.35+u)
			var ci=vfx.item_for(c,true,"burst",3,1.0,1)
			for i in (3 if crowded else 6):
				var v=Vector2.from_angle(i*2.4)*Vector2(d,1.)
				var point=mid+v*(12.+22.*noise(i))*u+Vector2(0.,16.*u*u)
				vfx.quad(ci,point,11.,11.,Color("d8f4ff"),u,i)
		"cover":
			if ground:
				var bi=vfx.item_for(c,false,"slash",2,-1.0,-1)
				vfx.quad(bi,mid+Vector2(10.*d,0.),36.,32.,ICE,u,0.0,float(d))
				return
			var tip=mid+Vector2(11.*d,0.)
			var b=vfx.item_for(c,true,"beam",2,1.0,0)
			vfx.beam(b,item.origin,tip,5.5,ICE,u)
			var fi=vfx.item_for(c,true,"slash",2,1.0,2)
			vfx.quad(fi,tip,38.,34.,ICE,u,0.0,float(d))
		"icebreak":
			var broken=item.tier==1
			var force=.65 if broken else 1.
			var col=GOLD if broken else ICE
			if ground:
				var gi=vfx.item_for(c,false,"quake",5,0.0,-2)
				vfx.quad(gi,q,128.*force,34.*force,col,u,0.0,float(d))
				return
			var at=q-Vector2(0.,47.)
			shine(at,col,a*.81)
			fx_glint(c,true,at,42.*force,col,u,.26+u)
			for i in (5 if crowded else 10):
				var v=Vector2((.15+noise(i))*d,-.31-noise(i+9))*(115.*force)
				if i%4==0 or broken:v.x*=-.56
				var p=at+v*u+Vector2(0.,110.*u*u)
				fx_shard(c,true,p,v.normalized().rotated(u*2.2)*12.,4.6,col if i%2 else BLUE,u)
