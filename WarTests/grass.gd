extends SceneTree
const Contact=preload("res://scripts/grass_contact.gd")
const Rules=preload("res://scripts/battle.gd")
var failed=false

func expect(ok,msg):
	if not ok:
		failed=true
		push_error(msg)

func _initialize():
	var c=Contact.new()
	var b=Rules.new()
	var s=Rules.Soldier.new()
	s.id=1
	s.type=0
	s.walk=true
	s.x=804.
	s.y=Contact.TOP+20*Contact.CELL+4
	b.team[0].append(s)
	for dir in [-1,1]:
		c.reset()
		s.dir=dir
		b.ticks=2
		c.advance(b,2*Rules.STEP)
		var sample=c.field.get_pixel(100,20)
		expect(sample.r>.65 and (sample.g-.5)*dir>.1,"foot pressure and lean")
		expect(c.cursor>0 and c.field.get_pixel(100,20+Contact.ROWS).r>.6,"step")
		var leaves=c.cursor
		c.advance(b,2*Rules.STEP)
		expect(c.cursor==leaves,"duplicate step")
		s.x+=300.
		for i in range(4,100,2):
			b.ticks=i
			c.advance(b,i*Rules.STEP)
			if i==14:
				expect(c.field.get_pixel(100,20+Contact.ROWS).r>c.field.get_pixel(100,20).r,"lingering prints")
		expect(c.field.get_pixel(100,20+Contact.ROWS).r<.03,"grass recovery")
		s.x-=300.
	c.reset()
	s.type=2
	s.age=0.
	c.advance(b,0.)
	expect(c.cursor==0 and c.strides.is_empty(),"hovering")
	var hover=c.field.get_pixel(100,20)
	expect(hover.r==0. and absf(hover.g-.5)>.05,"hover bends tips only")
	b.team[0].clear()
	c.impact(Vector2(804.,Rules.BOTTOM),119.,0.)
	c.advance(b,.22)
	expect(c.field.get_pixel(110,37).b>.35 and c.cursor>0,"ground shock")
	expect(c.field.get_pixel(100,Contact.ROWS).r==0.,"clip to atlas")
	c.reset()
	expect(c.waves.is_empty() and c.cursor==0 and c.field.get_pixel(110,37).b==0.,"reset")
	c.free()
	if not failed:print("grass contacts OK")
	quit(1 if failed else 0)
