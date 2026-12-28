extends RefCounted

const DATA={
	"rally":{"name":"全军战吼","sound":"rally","cooldown":45.,"initial":18.,"duration":5.,"color":Color("ffb333"),
		"effect":"全军移速和攻速提升 35%，\n受到的伤害降低 25%，持续 5 秒。"},
	"ward":{"name":"神圣庇护","sound":"shield","cooldown":42.,"initial":16.,"duration":7.,"ratio":.35,"color":Color("6de7ff"),
		"effect":"全军获得最大生命值 35% 的护盾，\n优先吸收伤害，持续 7 秒。"},
	"renew":{"name":"战场复苏","sound":"heal","cooldown":36.,"initial":12.,"ratio":.38,"visual_time":1.15,"color":Color("76ffab"),
		"effect":"伤兵立即恢复最大生命值的 38%。\n全员满血时不消耗技能。"},
	"bastion":{"name":"定点壁垒","sound":"shield","cooldown":28.,"initial":12.,"duration":6.,"ratio":.55,"radius":190.,"color":Color("72e9e2"),
		"effect":"点击战场选区，范围内友军获得最大生命\n55% 的护盾，持续 6 秒。空放不消耗。"}
}

static func valid(key):
	return key if key is String and DATA.has(key) else "rally"
