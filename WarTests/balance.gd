extends SceneTree
# Run the live combat code with two scripted buyers, symmetric budgets and mirrored sides.
const Battle=preload("res://scripts/battle.gd")
const SQUADS=[
	{"name":"盾法","order":[0,0,2,2,8]},
	{"name":"法盾","order":[2,2,0,0,8]},
	{"name":"鼠群","order":[4,4,4,1,4,10]},
	{"name":"破阵","order":[3,5,7,1]},
	{"name":"攻城","order":[9,5,6,6]},
	{"name":"盾炮","order":[0,0,11,11,8]},
	{"name":"鼓法","order":[0,0,2,2,12]},
	{"name":"花火鼓阵","order":[0,5,11,12,2]},
	{"name":"霜火","order":[0,13,11,3,11]},
	{"name":"棘灯","order":[14,15,14,15,13]},
	{"name":"弓阵","order":[0,6,6,6,8]}
]
var repeats=3
var first_seed=701
var total=0
var log_file
var report={}
var end_health=0
var out_dir="res://../平衡报告"

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):repeats=clampi(arg.get_slice("=",1).to_int(),1,1000)
		if arg.begins_with("--seed="):first_seed=arg.get_slice("=",1).to_int()
		if arg.begins_with("--out="):out_dir=arg.trim_prefix("--out=")
	if Battle.UNITS.is_empty() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))!=OK:
		quit(1)
		return
	log_file=FileAccess.open(out_dir.path_join("对局.csv"),FileAccess.WRITE)
	if not log_file:
		quit(1)
		return
	log_file.store_string("\ufeff")
	log_file.store_csv_line(["场景","种子","左方","右方","获胜方","秒数","左水晶","右水晶","左存活","右存活","左余血","右余血","左军饷","右军饷","左花费","右花费","左施法","右施法"])
	var singles=[]
	for i in Battle.UNITS.size():singles.append({"name":Battle.UNITS[i].name,"order":[i]})
	for budget in [360,600,900]:
		matrix("%d 金"%budget,singles)
	matrix("等人口",singles)
	matrix("混编与顺序",SQUADS)
	for mode in ["速攻技能","接战技能","指挥官"]:
		var skills=[]
		for key in Battle.LEGION_SKILLS:
			var title=Battle.Commanders.DATA[key].name if mode=="指挥官" else Battle.LEGION_SKILLS[key].name
			var order=[1,7,2,4,6] if mode=="速攻技能" else [0,3,2,6,8]
			skills.append({"name":title,"skill":key,"order":order})
		matrix(mode,skills)
	log_file.close()
	var html=FileAccess.get_file_as_string("res://../WarTests/balance_view.html")
	var page=FileAccess.open(out_dir.path_join("克制热力图.html"),FileAccess.WRITE)
	if not page or not html.contains("__REPORT__"):
		quit(1)
		return
	page.store_string(html.replace("__REPORT__",JSON.stringify({"runs":repeats,"seed":first_seed,"total":total,"modes":report}).replace("<","\\u003c")))
	page.close()
	print("Balance: ",total," battles, ",ProjectSettings.globalize_path(out_dir))
	quit()

func matrix(mode,builds):
	var names=[]
	var rows=[]
	for build in builds:
		names.append(build.name)
		var row=[]
		for other in builds:row.append([0,0,0,0])
		rows.append(row)
	for i in builds.size():
		for j in range(i+1,builds.size()):
			for sample in repeats:
				for flip in 2:
					var left=i if flip==0 else j
					var right=j if flip==0 else i
					var winner=duel(mode,builds[left],builds[right],first_seed+sample)
					rows[left][right][winner]+=1
					rows[left][right][3]+=end_health
					rows[right][left][3]-=end_health
					rows[right][left][2 if winner==2 else 1-winner]+=1
	report[mode]={"names":names,"rows":rows}
	print(mode," ",total)

func buy(b,side,order,spent):
	var idx=0
	while b.left[side]>0:
		var chosen=-1
		for offset in order.size():
			var next=(idx+offset)%order.size()
			if b.affordable(side,order[next]):
				chosen=order[next]
				idx=(next+1)%order.size()
				break
		if chosen<0:return
		b.selected[side]=chosen
		b.cooldown[side]=0.
		b.pressed=true
		var count=b.bought[side]
		b.recruit(side)
		b.release()
		if b.bought[side]==count:break
		spent[side]+=Battle.UNITS[chosen].cost

func duel(mode,left,right,seed_value):
	var b=Battle.new()
	b.automatic_enemy=false
	var roster=[]
	for k in left.order:
		if k not in roster:roster.append(k)
	var builds=[left,right]
	# Disable stage handicaps before applying independent leader passives.
	b.configure(1,roster,"",[],[left.skill,right.skill] if mode=="指挥官" else [])
	var budget=int(mode.get_slice(" ",0)) if mode.ends_with(" 金") else (900 if mode.ends_with("技能") else 600)
	b.gold=[budget,budget]
	b.rng.seed=seed_value
	var multi=mode in ["混编与顺序","指挥官"]
	var active=left.has("skill")
	var casts=[0,0]
	for side in 2:
		if mode=="等人口":
			b.gold[side]=100000
			b.left[side]=12
		if active:
			b.shout[side]=Battle.LEGION_SKILLS[builds[side].skill].initial
	b.start()
	var spent=[0,0]
	var wave=0
	var winner=2
	var limit=210 if multi else 90
	while b.ticks<limit*30:
		if wave!=b.wave and wave<(5 if multi else 1):
			wave=b.wave
			for side in 2:buy(b,side,builds[side].order,spent)
		if active and b.ticks%15==0:
			for side in 2:
				if b.shout[side]>.00001:continue
				var lead=null
				for s in b.team[side]:
					if lead==null or (s.x-lead.x)*s.dir>0:lead=s
				if not lead:continue
				if mode!="速攻技能":
					var nearby=false
					for enemy in b.team[1-side]:
						if absf(lead.x-enemy.x)<350.:
							nearby=true
							break
					if not nearby:continue
				if b.cast(side,builds[side].skill,Vector2(lead.x,lead.y)):casts[side]+=1
		b.advance()
		if b.won>=0:
			winner=b.won
			break
		if (not multi or b.elapsed>=150.) and (b.team[0].size()==b.wisp_count[0] or b.team[1].size()==b.wisp_count[1]) and b.bolts.is_empty() and b.cannons.is_empty() and b.fuses.is_empty():
			if b.team[0].size()-b.wisp_count[0]!=b.team[1].size()-b.wisp_count[1]:winner=int(b.team[0].size()==b.wisp_count[0])
			break
	if b.ticks>=limit*30 and b.won<0 and b.towers[0]!=b.towers[1]:winner=int(b.towers[1]>b.towers[0])
	var hp=[0.,0.]
	for side in 2:
		for u in b.team[side]:
			if not u.summoned:hp[side]+=u.hp
	end_health=roundi(hp[0])-roundi(hp[1])
	var values=[mode,seed_value,left.name,right.name,["左","右","平"][winner],snappedf(b.elapsed,.1),b.towers[0],b.towers[1],b.team[0].size()-b.wisp_count[0],b.team[1].size()-b.wisp_count[1],roundi(hp[0]),roundi(hp[1]),b.income[0],b.income[1],spent[0],spent[1],casts[0],casts[1]]
	log_file.store_csv_line(PackedStringArray(values.map(func(v):return str(v))))
	total+=1
	return winner
