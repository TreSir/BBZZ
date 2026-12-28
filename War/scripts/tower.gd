extends RefCounted

const Regions=preload("res://scripts/regions.gd")
const SAVE_FILE="user://snow_pass_v3.cfg"
const Catalog=preload("res://scripts/unit_rules.gd")
const SLOTS=8
const DEFAULT=[0,1,2,3,4,5,6,7]
const STAGES=[
	{"title":"松林哨口","style":"鼠群突袭","intel":"雪球鼠成群冲锋，狐面剑士紧随其后。","advice":"盾卫保护法师，等敌兵密集再派雪怪。","plan":[4,4,4,1,4,4,1,4,1,1],"profile":"intro","loadout":[0,2,3,1,4,6]},
	{"title":"鹿角隘道","style":"重盾枪阵","intel":"盾卫挡箭，鹿枪兵隔排攻击大型单位。","advice":"法师先打重甲，剑士趁缺口切入。","plan":[0,5,4,1,5,0,1,4,5,4],"profile":"lesson","loadout":[0,2,5,7,1,6]},
	{"title":"落羽长桥","style":"精英 · 穿云箭雨","encounter":"elite","intel":"盾卫掩护弓手连射，灵羊在后方治疗。","advice":"先派盾卫挡箭，再用暗影鼬偷袭后排。","plan":[0,0,6,6,6,8,6,1,6],"profile":"elite","loadout":[0,7,1,6,2,8]},
	{"title":"月影营地","capacity":6,"loot":{"tag":"flanker","gold":12,"limit":5},"style":"突袭 · 六位出战","intel":"剑士和暗影鼬交替突袭，专找远程单位。","advice":"让雪怪顶住近战，少量多次补后排。","plan":[1,7,1,7,4,7,1,0,7,1],"profile":"raid","loadout":[3,0,4,1,5,8]},
	{"title":"白铃雪谷","style":"雪怪续航","intel":"灵羊保护小雪怪，拖得越久越容易进化。","advice":"鹿枪兵限制雪怪，暗影鼬优先解决治疗。","plan":[3,0,8,4,2,1,3,5,4],"profile":"trial","loadout":[0,5,7,2,6,1,8]},
	{"title":"冰冠王座","style":"首领 · 象王攻城","encounter":"boss","intel":"巨象领军，法师和弓手掩护，灵羊随队。","advice":"保住鹿枪兵，等双方接战后发动战吼。","plan":[9,7,6,2,8,5,0,1,7,2,6,3,4],"profile":"boss","loadout":[0,5,2,8,3,7]}
]
const SPRING_TITLES=["新芽哨站","花篱隘道","溪畔石桥","风车庄园","铃兰牧场","春晖王城"]

const TITLES={
	"meadow":SPRING_TITLES,
	"forge":["赤岩哨岗","炭火矿道","熔河栈桥","黑铁工坊","焰心峡口","熔火王座"],
	"aerie":["浮云渡口","金叶庭院","凌空长廊","风铃回廊","星羽圣坛","云端天塔"]
}

static func capacity(floor_id:int)->int:
	return clampi(STAGES[(floor_id-1)%STAGES.size()].get("capacity",SLOTS),1,SLOTS)

static func deployed(floor_id:int,raw:Array)->Array:
	return valid(raw).slice(0,capacity(floor_id))

static func composition(floor_id:int,raw:Array)->Dictionary:
	var counts={}
	for role in Catalog.ROLES:counts[role]=0
	for k in deployed(floor_id,raw):counts[Catalog.BASE[str(k)].role]+=1
	return counts

static func terrain_key(level:int)->String:
	var route=Regions.region(chapter(level))
	return route.areas[Regions.area_for(route,(level-1)%STAGES.size())].scene

static func spring(level:int)->bool:
	return terrain_key(level)=="meadow"

static func stage(level:int):
	var i=(level-1)%STAGES.size()
	var key=terrain_key(level)
	if key=="snow":return STAGES[i]
	var data=STAGES[i].duplicate()
	data.title=TITLES[key][i]
	return data
static func chapter(level:int)->int:
	return int((level-1)/float(STAGES.size()))
# Tune the encounter's opening separately from its ability to sustain reinforcements.
# Progress is based on completed chapters, independent of the number of maps available.
static var curve=Catalog.table("difficulty")

static func difficulty(level:int)->Dictionary:
	var profile=curve.profiles[STAGES[(level-1)%STAGES.size()].profile]
	var completed=chapter(level)
	var progress=completed/(completed+float(curve.half_chapters))
	return {
		"opening":roundi(profile.opening+profile.extra_opening*progress),
		"pay":roundi(profile.pay+profile.extra_pay*progress),
		"strength":1.+curve.max_stat_bonus*progress
	}

static func funds(level:int)->int:
	return difficulty(level).opening

static func strength(level:int)->float:
	return difficulty(level).strength

var unlocked=1
var free_select:bool=ProjectSettings.get_setting("testing/free_select",false)
var level=1
var roster=DEFAULT.duplicate()
var saves=[[],[],[]]
var active_preset=0
var drafts={}
const Legion=preload("res://scripts/legion_skills.gd")
var saved_skills=["rally","rally","rally"]
var active_skill="rally"
var legacy_skills={}

func equipped(i=active_preset):
	if i!=active_preset:
		return drafts[i].skill if drafts.has(i) else saved_skills[i]
	# Old saves had no preset binding. Keep their stage choice until the player
	# picks a skill or explicitly saves this lineup.
	if active_skill=="":return Legion.valid(legacy_skills.get(level))
	return active_skill

var page=0
var save_path=SAVE_FILE

func can_play(floor_id:int)->bool:
	return floor_id>=1 and (free_select or floor_id<=unlocked)

func selected_on_page()->int:
	var first=page*STAGES.size()+1
	var last=first+STAGES.size()-1
	return clampi(level,first,last if free_select else maxi(first,mini(last,unlocked)))

static func valid(raw):
	var result=[]
	if raw is Array:
		for k in raw:
			if k is int and k>=0 and k<Catalog.BASE.size() and result.size()<SLOTS and not result.has(k):result.append(k)
	return result

func restore():
	drafts.clear()
	legacy_skills.clear()
	saved_skills.fill("rally")
	active_skill="rally"
	var cfg=ConfigFile.new()
	if cfg.load(save_path)==OK:
		unlocked=maxi(1,int(cfg.get_value("progress","open",1)))
		roster=valid(cfg.get_value("army","last",DEFAULT))
		if roster.is_empty():roster=DEFAULT.duplicate()
		for i in saves.size():saves[i]=valid(cfg.get_value("army",str(i),[]))
		var previous=saves.find(roster)
		active_preset=clampi(int(cfg.get_value("army","active",maxi(0,previous))),0,saves.size()-1)
		for i in saves.size():
			saved_skills[i]=Legion.valid(cfg.get_value("army","skill_%d"%i,"rally"))
		var legacy=cfg.get_value("army","legion_by_level",{})
		if legacy is Dictionary:legacy_skills=legacy
		var last=cfg.get_value("army","last_skill","" if not legacy_skills.is_empty() else saved_skills[active_preset])
		active_skill="" if last=="" and not legacy_skills.is_empty() else Legion.valid(last)
	level=unlocked
	page=chapter(level)

func save():
	var cfg=ConfigFile.new()
	cfg.set_value("progress","open",unlocked)
	cfg.set_value("army","active",active_preset)
	cfg.set_value("army","last_skill",active_skill)
	if not legacy_skills.is_empty():cfg.set_value("army","legion_by_level",legacy_skills)
	cfg.set_value("army","last",valid(roster))
	for i in saves.size():
		cfg.set_value("army",str(i),valid(saves[i]))
		cfg.set_value("army","skill_%d"%i,saved_skills[i])
	return cfg.save(save_path)==OK

func win():
	# A skipped floor must never count as clearing all the floors before it.
	if level==unlocked:unlocked+=1
	return save()

func toggle(k):
	if k in roster:roster.erase(k)
	elif k>=0 and k<Catalog.BASE.size() and roster.size()<SLOTS:roster.append(k)

func move_member(from_index,to_index):
	if from_index<0 or from_index>=roster.size():return
	if to_index>=roster.size():
		roster.append(roster.pop_at(from_index))
	elif to_index>=0:
		var other=roster[to_index]
		roster[to_index]=roster[from_index]
		roster[from_index]=other

func store_preset(i):
	if i!=active_preset:return "请先切换阵容"
	if roster.is_empty():return "先选择出战兵种"
	var old=saves[i]
	var old_skill=saved_skills[i]
	var previous=active_skill
	active_skill=equipped()
	saved_skills[i]=active_skill
	saves[i]=roster.duplicate()
	if not save():
		saves[i]=old
		saved_skills[i]=old_skill
		active_skill=previous
		return "写入失败，请检查存档目录"
	drafts.erase(i)
	return "已保存阵容 %d"%(i+1)

func lineup(i):
	if i==active_preset:return roster
	return drafts[i].roster if drafts.has(i) else saves[i]

func load_preset(i):
	if i<0 or i>=saves.size() or i==active_preset:return
	drafts[active_preset]={"roster":roster.duplicate(),"skill":equipped()}
	roster=valid(lineup(i))
	active_skill=equipped(i)
	active_preset=i
