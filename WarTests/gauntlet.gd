extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Tower=Battle.Tower
var log_file
var failures=0

func _initialize():
	var output="res://../平衡报告"
	var first=1
	var last=Tower.STAGES.size()*Tower.Regions.ROUTES.size()
	var runs=3
	var seed_start=824
	var sweep=false
	var orders=["推荐","枪阵","突袭","法盾"]
	for arg in OS.get_cmdline_user_args():
		if arg=="--festival":orders=["盾炮","鼓法","花火鼓阵"]
		if arg=="--sweep":sweep=true
		if arg.begins_with("--from="):first=maxi(1,int(arg.trim_prefix("--from=")))
		if arg.begins_with("--to="):last=int(arg.trim_prefix("--to="))
		if arg.begins_with("--runs="):runs=clampi(int(arg.trim_prefix("--runs=")),1,1000)
		if arg.begins_with("--seed="):seed_start=int(arg.trim_prefix("--seed="))
		if arg.begins_with("--out="):output=arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	log_file=FileAccess.open(output.path_join("难度曲线.csv" if sweep else "关卡复测.csv"),FileAccess.WRITE)
	if not log_file:
		quit(1)
		return
	log_file.store_string("\ufeff")
	log_file.store_csv_line(["关卡","指挥官","出兵策略","种子","结果","秒数","蓝水晶","红水晶","预警","转阶段","击败特殊单位","获得军资"])
	if sweep:
		if last<first:failures+=1
		for level in range(first,last+1):
			for order in orders:
				for sample in runs:run(level,"rally",order,seed_start+sample)
	else:
		for level in range(1,Tower.STAGES.size()+1):
			run(level,"rally","推荐",seed_start)
		for key in Battle.LEGION_SKILLS:
			for order in ["枪阵","突袭","鼠群"]:
				for sample in 2:run(Tower.STAGES.size(),key,order,seed_start+sample)
	log_file.close()
	quit(failures)

func run(level,key,order,seed_id):
	var b=Battle.new()
	var queue=Tower.stage(level).loadout
	if order=="枪阵":queue=[0,5,5,2,8,5,3,2]
	if order=="鼠群":queue=[4,4,4,4,1]
	if order=="突袭":queue=[1,0,7,5,2,10,4,1]
	if order=="法盾":queue=[2,2,0,0,8]
	if order=="盾炮":queue=[0,0,11,11,8]
	if order=="鼓法":queue=[0,0,2,2,12]
	if order=="花火鼓阵":queue=[0,5,11,12,2]
	b.configure(level,queue,key,[],[key])
	queue=queue.filter(func(k):return k in b.allowed)
	b.rng.seed=seed_id
	var count={"warning":0,"phase":0,"commander_down":0}
	b.combat_event.connect(func(kind,_s,_t,_v):
		if count.has(kind):count[kind]+=1)
	b.start()
	b.pressed=true
	var at=0
	var n=0
	while b.won<0 and b.ticks<18001:
		if b.bought[0]==0:at=0
		for i in queue.size():
			var j=(at+i)%queue.size()
			if b.affordable(0,queue[j]):
				b.selected[0]=queue[j]
				at=j
				break
		n=b.bought[0]
		b.advance()
		if b.bought[0]>n:at=(at+1)%queue.size()
		if b.ticks%15==0 and b.shout[0]<=.00001 and not b.team[0].is_empty():
			var lead=b.team[0][0]
			for unit in b.team[0]:
				if unit.x>lead.x:lead=unit
			for foe in b.team[1]:
				if absf(foe.x-lead.x)<=350.:
					b.activate_legion_skill(Vector2(lead.x,lead.y))
					break
	if b.won<0 or (b.encounter and not b.encounter.unit):failures+=1
	var row=[level,Battle.Commanders.DATA[key].name,order,seed_id,["胜","负","平"][b.won],roundi(b.elapsed),b.towers[0],b.towers[1],count.warning,count.phase,count.commander_down,b.loot_gold]
	log_file.store_csv_line(PackedStringArray(row.map(func(v):return str(v))))
	log_file.flush()
	print(row)
