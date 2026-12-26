extends Node2D
# Clusters ride a common gust but tumble on different axes. Draw behind the lane.
var clock=0.
var phase=0
var frame=-1

func pose(t):
	if not visible or frame==floori(t*40.):return
	clock=t
	frame=floori(t*40.)
	queue_redraw()

func _draw():
	var wind=clock*137.+48.*sin(clock*1.6)
	for i in 42:
		var seed=i*47.31
		var layer=1.+.19*(i%3)
		var u=fposmod(clock*(.109+.012*(i%4))+seed,1.)
		var opacity=sin(PI*u)*(.6+.4*cos(clock*.81+floori(i/14.)*2.))
		if opacity<.035:continue
		var x=fposmod(seed*27.-wind*layer+23.*sin(u*TAU+seed),2020.)-20.
		var y=118.+249.*u+23.*sin(seed+clock*2.37)
		var p=Vector2(x,y)
		var axis=Vector2.from_angle(.82*sin(clock*2.+seed)-.43)*layer*5.
		var wing=axis.orthogonal()*(.09+.55*absf(cos(clock*3.7+seed)))
		var tint=Color("ff94be") if phase<2 or i%3 else Color("ffda7d")
		draw_colored_polygon([p-axis,p+wing,p+axis,p-wing],Color(tint,opacity))
		draw_colored_polygon([p-axis,p+wing,p+axis*.76],Color(Color("fff6df"),opacity))
