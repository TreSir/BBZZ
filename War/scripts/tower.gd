extends RefCounted

const SAVE_FILE="user://snow_pass_v3.cfg"
const UNIT_COUNT=11
const SLOTS=10
const DEFAULT=[0,1,2,3,4,5,6,7,8,9]
const STAGES=[
	{"title":"松林哨口","style":"鼠群突袭","intel":"雪球鼠成群冲锋，狐面剑士紧随其后。","advice":"盾卫保护法师，等敌兵密集再派雪怪。","plan":[4,4,4,1,4,4,1,4,1,1],"start":360,"loadout":[0,2,3,1,4,6]},
	{"title":"鹿角隘道","style":"重盾枪阵","intel":"盾卫挡箭，鹿枪兵隔排攻击大型单位。","advice":"法师先打重甲，剑士趁缺口切入。","plan":[0,0,5,5,1,0,5,1,5,4],"start":435,"loadout":[0,2,1,6,4,8]},
	{"title":"落羽长桥","style":"弓阵压制","intel":"盾卫掩护弓手连射，灵羊在后方治疗。","advice":"先派盾卫挡箭，再用暗影鼬偷袭后排。","plan":[0,0,6,6,6,8,6,1,6],"start":495,"loadout":[0,7,1,6,2,8]},
	{"title":"月影营地","style":"侧袭后排","intel":"剑士和暗影鼬交替突袭，专找远程单位。","advice":"让雪怪顶住近战，少量多次补后排。","plan":[1,1,4,4,7,1,7,0,2,1],"start":540,"loadout":[3,0,4,1,5,8]},
	{"title":"白铃雪谷","style":"雪怪续航","intel":"灵羊保护小雪怪，拖得越久越容易进化。","advice":"鹿枪兵限制雪怪，暗影鼬优先解决治疗。","plan":[3,3,8,0,2,1,8,3,4],"start":600,"loadout":[0,5,7,2,6,1,8]},
	{"title":"冰冠王座","style":"巨象攻城","intel":"巨象领军，法师和弓手掩护，灵羊随队。","advice":"保住鹿枪兵，等双方接战后发动战吼。","plan":[9,5,2,8,6,1,0,7,3,4],"start":660,"loadout":[0,5,2,7,8,3,1,9]}
]
const SPRING_TITLES=["新芽哨站","花篱隘道","溪畔石桥","风车庄园","铃兰牧场","春晖王城"]

static func spring(level:int)->bool:
	return chapter(level)%2==1

static func stage(level:int):
	var i=(level-1)%STAGES.size()
	if not spring(level):return STAGES[i]
	# The route and economy stay compatible with existing saves.
	var data=STAGES[i].duplicate()
	data.title=SPRING_TITLES[i]
	return data
static func chapter(level:int)->int:
	return int((level-1)/float(STAGES.size()))
static func funds(level:int)->int:
	return stage(level).start+mini(600,chapter(level)*45)
static func strength(level:int)->float:
	return 1.+.05*chapter(level)

var unlocked=1
var free_select:bool=ProjectSettings.get_setting("testing/free_select",false)
var level=1
var roster=DEFAULT.duplicate()
var saves=[[],[],[]]
var slot=-1
var page=0
var save_path=SAVE_FILE

func can_play(floor_id:int)->bool:
	return floor_id>=1 and (free_select or floor_id<=unlocked)

func selected_on_page()->int:
	var first=page*STAGES.size()+1
	var last=first+STAGES.size()-1
	return clampi(level,first,last if free_select else mini(last,unlocked))

func valid(raw):
	var result=[]
	if raw is Array:
		for k in raw:
			if k is int and k>=0 and k<UNIT_COUNT and result.size()<SLOTS and not result.has(k):result.append(k)
	return result

func restore():
	var cfg=ConfigFile.new()
	if cfg.load(save_path)==OK:
		unlocked=maxi(1,int(cfg.get_value("progress","open",1)))
		roster=valid(cfg.get_value("army","last",DEFAULT))
		if roster.is_empty():roster=DEFAULT.duplicate()
		for i in saves.size():saves[i]=valid(cfg.get_value("army",str(i),[]))
	level=unlocked
	page=chapter(level)

func save():
	var cfg=ConfigFile.new()
	cfg.set_value("progress","open",unlocked)
	cfg.set_value("army","last",roster)
	for i in saves.size():cfg.set_value("army",str(i),saves[i])
	return cfg.save(save_path)==OK

func win():
	# A skipped floor must never count as clearing all the floors before it.
	if level==unlocked:unlocked+=1
	return save()

func toggle(k):
	slot=-1
	if k in roster:roster.erase(k)
	elif k>=0 and k<UNIT_COUNT and roster.size()<SLOTS:roster.append(k)

func swap_at(i):
	if i>=roster.size():return
	if slot<0:
		slot=i
		return
	var old=roster[slot]
	roster[slot]=roster[i]
	roster[i]=old
	slot=-1

func store_preset(i):
	if roster.is_empty():return "先选择出战兵种"
	saves[i]=roster.duplicate()
	return "已保存阵容 %d"%(i+1) if save() else "写入失败，请检查存档目录"

func load_preset(i):
	if saves[i].is_empty():return "这里还没有保存阵容"
	roster=saves[i].duplicate()
	slot=-1
	return "已载入阵容 %d"%(i+1)
