extends SceneTree
const Sim=preload("res://scripts/battle.gd")
const Tower=preload("res://scripts/tower.gd")
func _initialize():
	for level in range(1,7):
		var b=Sim.new()
		var roster=Tower.stage(level).loadout
		b.configure(level,roster)
		b.start()
		b.rng.seed=824
		b.press(roster[0])
		var count=[0,0,0,0,0,0,0,0,0,0]
		var fired=[0,0]
		b.event.connect(func(kind,s,other,v):
			if kind=="spawn" and s.team==1:count[s.type]+=1
			if kind=="cannon":fired[1-s.team]+=1)
		var peak=0
		for i in 18001:
			b.selected[0]=roster[b.bought[0]%roster.size()]
			b.advance()
			peak=maxi(peak,b.team[0].size()+b.team[1].size())
			if b.won>=0:break
			if b.shout[0]<.01 and b.team[0].size()>=3:
				for s in b.team[0]:
					if s.pending:
						b.rally(0)
						break
		print("Level ",level," winner=",b.won," seconds=",int(b.elapsed)," hp=",b.towers," peak=",peak," troops ",count," shots ",fired)
	quit()