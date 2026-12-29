extends RefCounted
# IDs are persistent save keys. Append units, never reorder them.
const ARMOR=["light","medium","heavy"]
const ARMOR_NAMES={"light":"轻甲","medium":"中甲","heavy":"重甲"}
const ATTACK_NAMES={"normal":"普通","assault":"突袭","pierce":"穿刺","magic":"魔法","siege":"攻城","thrust":"突刺"}
const ROLES={"defense":"坚守","breakthrough":"突破","suppression":"压制","utility":"支援"}
const TAG_NAMES={
	"front":"前排","back":"后排","control":"控制","resist":"减伤",
	"flanker":"突袭","caster":"施法","aoe":"群攻","large":"大型",
	"evolution":"进化","swarm":"集群","pike":"反大型","volley":"连射",
	"healer":"群体治疗","siege":"攻城","hunter":"收割","restore":"击杀回血",
	"ricochet":"跳弹","echo":"借招",
	"frost":"霜控","thorns":"反刺","anti_heal":"禁疗","summon":"召唤","wisp":"召唤物"
}
static var MATRIX=table("matchups")
static var PERKS=table("traits")
static var BASE=table("units")
static var ECONOMY=table("economy")
static var problems=[]

static func table(key:String)->Dictionary:
	var path="res://balance/%s.json"%key
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		push_error("%s:%d %s"%[path,parser.get_error_line(),parser.get_error_message()])
		return {}
	return parser.data

static func positive(row,key,integer=false,allow_zero=false):
	var v=row.get(key)
	return (v is float or v is int) and is_finite(v) and (v>=0 if allow_zero else v>0) and (not integer or int(v)==v)

static func validate():
	var errors=[]
	for kind in ATTACK_NAMES:
		for armor in ARMOR:
			if not MATRIX.get(kind) is Dictionary or not positive(MATRIX[kind],armor):
				errors.append("matchups.%s.%s"%[kind,armor])
	for key in ["guard_self","guard_ally","snow_power","rush_resist"]:
		if not positive(PERKS,key) or PERKS[key]>=1.:errors.append("traits."+key)
	for key in ["guard_duration","guard_period","guard_depth","guard_width","snow_reach","rush_distance","rush_push"]:
		if not positive(PERKS,key):errors.append("traits."+key)
	for key in ["anti_large", "siege_bonus", "execute", "ambush", "charge", "vs_caster", "evolve_seconds", "evolve_kills", "evolve_health", "evolve_power", "evolve_speed", "swarm_speed", "swarm_cap", "execute_threshold", "kill_heal", "chain_ratio", "bash_stun", "bash_power", "heal_primary", "heal_secondary", "heal_repeat", "evolve_splash", "ambush_reach", "ambush_back", "splash"]:
		if not positive(PERKS,key,key in ["evolve_kills","evolve_health","swarm_cap"]):errors.append("traits."+key)
	for key in ["festival_range","festival_radius","festival_power","festival_targets","echo_range","echo_window","echo_power","echo_cap"]:
		if not positive(PERKS,key,key=="festival_targets"):errors.append("traits."+key)
	for key in ["frost_radius","frost_duration","frost_vuln","toxic_duration","thorns_cd","thorns_trigger_range","thorns_radius","thorns_power","thorns_stun","thorns_push","summon_cd","summon_first_delay","summon_life","summon_fade_on_owner_death","summon_base","summon_rate","summon_speed","summon_reach","summon_wind","summon_size","summon_pop_radius","summon_pop_power"]:
		if not positive(PERKS,key):errors.append("traits."+key)
	for key in ["frost_cap","summon_cap","team_summon_cap","summon_hp","summon_siege","summon_pop_targets"]:
		if not positive(PERKS,key,true):errors.append("traits."+key)
	for key in ["frost_slow","toxic_cut"]:
		if not positive(PERKS,key) or PERKS[key]>=1.:errors.append("traits."+key)
	for key in ["summon_evolution_credit","summon_kill_heal"]:
		if not PERKS.get(key) is bool:errors.append("traits."+key)
	if BASE.size()!=16 or ECONOMY.size()!=BASE.size():errors.append("units/economy count")
	for i in BASE.size():
		var k=str(i)
		if not BASE.get(k) is Dictionary or not ECONOMY.get(k) is Dictionary:
			errors.append("missing unit "+k)
			continue
		var d=BASE[k]
		for field in ["name","hint","desc","role","attack","armor"]:
			if not d.get(field) is String or d[field].is_empty():errors.append("units."+k+"."+field)
		if d.get("name")!=ECONOMY[k].get("name") or not d.get("tags") is Array or not ROLES.has(d.get("role")) or not ATTACK_NAMES.has(d.get("attack")) or not ARMOR.has(d.get("armor")):
			errors.append("unit metadata "+k)
		for field in ["hp","base","rate","speed","reach","wind","size","siege"]:
			if not positive(d,field,field in ["hp","siege"]):errors.append("units."+k+"."+field)
		for field in ["cost","gain","food"]:
			if not positive(ECONOMY[k],field,true,field=="gain"):errors.append("economy."+k+"."+field)
	return errors

static func catalog():
	problems=validate()
	if not problems.is_empty():
		push_error("Invalid balance data: "+str(problems))
		return []
	var result=[]
	for i in BASE.size():
		var d=BASE[str(i)].duplicate()
		for key in ["cost","gain","food"]:d[key]=int(ECONOMY[str(i)][key])
		for key in ["hp","siege"]:d[key]=int(d[key])
		result.append(d)
	return result

static func traits_for(d:Dictionary)->Array:
	var traits=["远程" if d.reach>200 else ("中距离" if d.reach>=140 else "近战")]
	for tag in d.tags:
		if TAG_NAMES.has(tag):traits.append(TAG_NAMES[tag])
	return traits

static func against(id:int,armor:String)->float:
	var d=BASE[str(id)]
	return d.base*MATRIX[d.attack][armor]

static func damage(id:int,target:int)->float:
	var victim=BASE[str(target)]
	var amount=against(id,victim.armor)
	if "pike" in BASE[str(id)].tags and "large" in victim.tags:amount*=PERKS.anti_large
	if id==1 and "caster" in victim.tags:amount*=PERKS.vs_caster
	return amount

# Compile once per team and type. Stack same-stat modifiers additively.
static func modifiers(id:int,side:int,effects:Array):
	var unit=BASE[str(id)]
	var stats={"health":1.,"damage":1.,"speed":1.}
	for effect in effects:
		if effect.get("team",side)!=side:continue
		if effect.has("role") and effect.role!=unit.role:continue
		if effect.has("armor") and effect.armor!=unit.armor:continue
		if effect.has("tag") and effect.tag not in unit.tags:continue
		if stats.has(effect.stat):stats[effect.stat]+=effect.delta
	for key in stats:stats[key]=clampf(stats[key],.25,2.)
	return stats
