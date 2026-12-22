extends SceneTree
func _initialize():
	for build in [[0],[1],[2],[3],[0,0,0,0,2,2,2,2,1,1],[3,3,2,2,1,1,1],[1,1,1,1,0,0,2,2,3]]:
		var b=load("res://scripts/battle.gd").new()
		b.rng.seed=701
		b.start()
		b.press(build[0])
		var peak=0
		for i in 18001:
			b.selected[0]=build[b.bought[0]%build.size()]
			b.advance()
			peak=maxi(peak,b.team[0].size()+b.team[1].size())
			if b.won>=0:break
			if b.shout[0]<.01 and b.team[0].size()>=3:
				for s in b.team[0]:
					if s.pending:
						b.rally(0)
						break
		print(build,"   winner=",b.won,"   seconds=",int(b.elapsed)," towers=",b.towers," kills=",b.kills," peak=",peak," evolved ",b.evolved," income ",b.income)
	quit()