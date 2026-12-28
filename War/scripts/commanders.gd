extends RefCounted
# The existing saved legion key identifies a commander and their one active skill.
const DATA={
	"rally":{"name":"狮心统帅","passive":"重甲单位生命 +12%","icon":"helmet",
		"modifier":{"armor":"heavy","stat":"health","delta":.12}},
	"ward":{"name":"铁壁督军","passive":"水晶炮击伤害 +25%","icon":"heavy_armor","cannon":1.25},
	"renew":{"name":"赤狐谋士","passive":"每轮军饷 +45 金","icon":"income","pay":45},
	"bastion":{"name":"苍羽领主","passive":"远程输出伤害 +10%","icon":"range",
		"modifier":{"tag":"ranged_output","stat":"damage","delta":.10}}
}

static func apply(b,side,key,modifiers):
	if not DATA.has(key):return
	var profile=DATA[key]
	b.leaders[side]=key
	b.income[side]=mini(b.MAX_INCOME,b.income[side]+profile.get("pay",0))
	b.cannon_power[side]=roundi(b.CRYSTAL_POWER*profile.get("cannon",1.))
	if profile.has("modifier"):
		var effect=profile.modifier.duplicate()
		effect.team=side
		modifiers.append(effect)
	b.shout[side]=b.LEGION_SKILLS[key].initial
