extends RefCounted
const Rules=preload("res://scripts/battle.gd")
const FLASH=preload("res://fx/order_flash.gdshader")
var glow=[]
var zoom=[]
var age=[]
var widths=[]
const PITCH=900./Rules.SLOTS
var clock=0.
var payout=preload("res://scripts/payday_fx.gd").new()
var gains=[]
var costs=[]
var last_income=0
var last_food=0

func setup(ui):
	for i in Rules.SLOTS:
		var node=ColorRect.new()
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
		node.material=ShaderMaterial.new()
		node.material.shader=FLASH
		node.hide()
		ui.add_child(node)
		glow.append(node)
		zoom.append(0.)
		age.append(1.)
		widths.append(PITCH)

func clear(b):
	zoom.fill(0.)
	widths.fill(PITCH)
	age.fill(1.)
	costs.clear()
	payout.clear()
	gains.clear()
	last_income=b.income[b.local_side]
	last_food=b.left[b.local_side]
	hide()

func hide():
	for node in glow:node.hide()

func deploy(b,id):
	var i=b.allowed.find(id)
	if i<0:return
	if age[i]>=.17:age[i]=0.
	var d=Rules.UNITS[id]
	var gain=b.income[b.local_side]-last_income
	last_income=b.income[b.local_side]
	last_food=b.left[b.local_side]
	# Keep a single legible running total during a rapid sequence of purchases.
	if costs.is_empty() or costs[0]>.62:costs=[0.,0,0,0]
	costs[0]=0.
	costs[1]-=d.cost
	costs[2]+=gain
	costs[3]-=d.food

func payday(b,amount):
	payout.collect(amount,maxi(0,b.left[b.local_side]-last_food))
	gains=[-payout.FLIGHT,payout.gold,0,payout.food]
	last_food=b.left[b.local_side]
	last_income=b.income[b.local_side]
	costs.clear()

func advance(ui,b,dt):
	clock+=dt
	payout.advance(ui.game.sfx,dt)
	var hot=ui.at(ui.mouse)
	var selected=b.allowed.find(b.selected[b.local_side]) if b.pressed else -1
	var sum=0.
	for i in Rules.SLOTS:
		age[i]+=dt
		var target=selected==i or (selected<0 and hot is int and i==hot)
		var z=1. if target else 0.
		zoom[i]=lerpf(zoom[i],z,1.-exp(-dt*19.))
		widths[i]=zoom[i]*13.+maxf(0.,1.-age[i]/.26)*5.
		sum+=widths[i]
	# Share the extra space among all other cards, keeping both ends anchored.
	for i in Rules.SLOTS:widths[i]+=PITCH-sum/Rules.SLOTS
	for row in [costs,gains]:
		if row.is_empty():continue
		row[0]+=dt
		if row[0]>1.12:row.clear()

func paint(ui,b):
	var x=249.
	var offset=ui.game.transition.bottom
	for slot in Rules.SLOTS:
		var w=widths[slot]
		var down=slot<b.allowed.size() and b.pressed and b.selected[b.local_side]==b.allowed[slot]
		var height=clampf(143.+(w-PITCH)*.75,133.,154.)
		var kick=sin(minf(age[slot]/.24,1.)*PI)*8.
		var face=height*82./133.
		var r=Rect2(x+(w-face)*.5,877.-height-kick,face,height)
		ui.draw_set_transform(r.position+offset+Vector2(0,ui.game.transition.card_drop(slot)),0.,r.size/Vector2(82,133))
		ui.card(slot)
		ui.draw_set_transform(offset)
		if slot<b.allowed.size():ui.boxes[slot]=Rect2(x,r.position.y-3,w,884-r.position.y)
		x+=w
		var node=glow[slot]
		node.visible=not (ui.game.pause or ui.game.settings_open or ui.game.result) and (zoom[slot]>.015 or age[slot]<.46)
		if node.visible:
			node.size=r.size+Vector2(36,86)
			node.position=r.position-Vector2(18,68)
			node.material.set_shader_parameter("card_size",r.size)
			node.material.set_shader_parameter("age",minf(age[slot],1.))
			node.material.set_shader_parameter("hover",zoom[slot])
			node.material.set_shader_parameter("phase",clock)
			node.material.set_shader_parameter("accent",ui.accent(b.allowed[slot]) if slot<b.allowed.size() else ui.AQUA)
			node.material.set_shader_parameter("held",down and b.affordable(b.local_side,b.selected[b.local_side]))
			node.material.set_shader_parameter("charge",1.-b.cooldown[b.local_side]/b.repeat_span)

func draw_deltas(ui):
	for row in [gains,costs]:
		if row.is_empty():continue
		var t=row[0]
		if t<0.:continue
		var alpha=1.-smoothstep(.68,1.12,t)
		var y=680.-18.*smoothstep(0.,.27,t)-19.*t
		if row==gains and not costs.is_empty():y-=45.
		var x=19.
		for i in 3:
			var amount=row[i+1]
			if amount==0:continue
			var text="%+d"%amount
			var size=23+roundi(4.*exp(-t*11.))
			var ink=Color("a8ff94" if amount>0 else "ffbf8a",alpha)
			ui.art(["coins","income","population"][i],Rect2(x,y-25,32,31),Color(1,1,1,alpha))
			x+=35
			ui.draw_string_outline(ui.bold,Vector2(x,y),text,0,-1,size,7,Color("301711",alpha))
			ui.draw_string(ui.bold,Vector2(x,y),text,0,-1,size,ink)
			x+=ui.bold.get_string_size(text,0,-1,size).x+13
