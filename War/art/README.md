# 游戏美术替换指南

[查看全部角色](../../美术参考/角色总览.png) · [角色目录](characters/) · [旧版角色](../../美术参考/旧版角色/) · [原始图集与裁切坐标](../../美术参考/原始图集/拆分记录.csv)

## 换一张图

打开对应兵种目录，替换同名 PNG，保留原 .import 文件。回到 Godot 等待重新导入，再重新运行游戏。头像尽量用正方形，立绘和战场图保留透明背景、朝向、脚底位置和边距。

| 文件 | 游戏中的用途 |
| --- | --- |
| 头像.png | 兵种库、出战阵容、敌情、战场出兵栏 |
| 技能.png | 备战技能栏和兵种详情 |
| 立绘.png | 静态备战展示，在资源里关闭 Live Preview 即可改用立绘 |
| 战场.png | 旧版单图战斗形象，与备战立绘独立 |
| 动画/ | 骨骼场景、分层部件，以及部分角色的战斗动作帧 |
| 资源.tres | 这一套美术的引用、备战模型的位置与缩放 |

## 换整套外观

直接替换同名文件即可保留配置。要同时保留两套时，在同一编号目录中放置新素材，在 Godot 里将资源.tres 另存为新资源，在检查器中重新指定各张图片和模型。然后将 [角色清单](../scripts/character_catalog.gd) 中该编号的路径改为新资源。保留编号和排列顺序，兵种属性、存档与操作键都按编号匹配。动画模型需与原来的骨骼、动作名及挂点兼容。

例如要切回[旧版山羊盾卫](../../美术参考/旧版角色/00_山羊盾卫/)，把其中的头像、立绘和战场三张 PNG 放进 [00_山羊盾卫](characters/00_山羊盾卫/) 的新子目录，按上一步另存并切换配置。两版共用盾墙技能图标。

| 编号与目录 | 战场显示 |
| --- | --- |
| [00_山羊盾卫](characters/00_山羊盾卫/) | 动作帧，源场景 Goat.tscn |
| [01_狐面剑士](characters/01_狐面剑士/) | 动作帧，源场景 Fox.tscn |
| [02_星羽法师](characters/02_星羽法师/) | 实时骨骼 Owl.tscn |
| [03_小雪怪](characters/03_小雪怪/) | 动作帧，源场景 Yeti.tscn |
| [04_雪球鼠](characters/04_雪球鼠/) | 动作帧，源场景 Model.tscn |
| [05_冰角鹿枪兵](characters/05_冰角鹿枪兵/) | 动作帧，源场景 Model.tscn |
| [06_雪兔弓手](characters/06_雪兔弓手/) | 动作帧，源场景 Model.tscn |
| [07_暗影鼬](characters/07_暗影鼬/) | 动作帧，源场景 Model.tscn |
| [08_铃兰灵羊](characters/08_铃兰灵羊/) | 动作帧，源场景 Model.tscn |
| [09_冰川巨象](characters/09_冰川巨象/) | 动作帧，源场景 Model.tscn |
| [10_幽牙猎狼](characters/10_幽牙猎狼/) | 实时骨骼 Wolf.tscn |
| [11_赤焰炮狸](characters/11_赤焰炮狸/) | 24 骨，源场景 Model.tscn，单格 256 × 192 |
| [12_青鼓蛙师](characters/12_青鼓蛙师/) | 21 骨，源场景 Model.tscn，单格 224 × 176 |
| [13_凝霜企鹅](characters/13_凝霜企鹅/) | 19 骨，单格 224 × 176。霜池.png 包含冰面和碎晶 |
| [14_棘刺豪猪](characters/14_棘刺豪猪/) | 28 骨，单格 272 × 208。反震使用独立动作与毒棘特效 |
| [15_萤灯灵猫](characters/15_萤灯灵猫/) | 21 骨，单格 256 × 208。晶光小偶.png 为独立召唤物，幽晶.png 为法术图集 |

## 动画和场景

编辑炮狸和蛙师的 Model.tscn 后，从仓库根目录运行 `godot --path War --script ../WarTests/bake.gd -- 11 12` 更新各自的 160 帧战场图集，再运行 `godot --headless --path War --import`。备战展示直接使用源骨架。胶片顺序为待机、行走、攻击、受伤、倒下、战技。重新生成骨架的脚本为 rig_firework.gd 和 rig_drummer.gd，会覆盖源场景。

狐面剑士和小雪怪的战斗动作帧按 10 列、16 行排列，每格 320 × 256。编辑骨骼后，从仓库根目录运行 `godot --path War --script ../WarTests/bake.gd` 重烘焙默认两套动作帧，可在末尾加 `-- Fox` 或 `-- Yeti` 单独更新。帧序见 [poses.gd](../scripts/poses.gd)。独立立绘可单独替换，烘焙动作不会覆盖它。

[界面](ui/) 按品牌、图标、按键、模式、面板和属性分类，图标配置见 [ui_atlas.gd](../scripts/ui_atlas.gd)。旧面板贴图仍保留作参考。木框和纸张的颜色、纹理、铜饰及按钮由 [skin.gd](../scripts/skin.gd) 统一绘制。[远征全景](ui/modes/expedition.png) 不含交互文字，替换地形时在 [expedition.gd](../scripts/expedition.gd) 调整 PINS 和 BENDS，坐标空间为 2160 × 900。[雪岭](scenes/pass/) 和 [春野](scenes/spring/) 各自保存地图、营地和战场图层。角色蒙皮部件、连续动作帧以及春野岸边植被按原坐标采样，替换时保持布局和尺寸。

## 导入与检查

从仓库根目录运行。最后一条命令会用现有立绘覆盖角色总览图。

```sh
godot --headless --path War --import
godot --headless --path War --script ../WarTests/art_check.gd
godot --path War --resolution 1600x900 --audio-driver Dummy --script ../WarTests/animations.gd -- --scratch
godot --path War --audio-driver Dummy --script ../WarTests/art_gallery.gd
```


## 军团技图标

[神圣庇护与战场复苏](ui/icons/legion.png) 由内置 imagegen 生成。图集比例为 2∶1，左半为护盾，右半为治疗。[备战与战斗共用的绘制脚本](../scripts/legion_badge.gd) 取各半中心的内切圆。全军战吼沿用 [horn.png](ui/icons/horn.png)。火焰和军团光效由 Shader 分别绘制。

<details>
<summary>图集生成提示词</summary>

A 2:1 wide rectangular game icon texture atlas for an original premium hand-painted cartoon fantasy strategy game. Exactly two equally large, equally spaced illustrated emblems side by side, centers at (25%,50%) and (75%,50%). The left half fills edge to edge with luminous deep sapphire blue magical rays, the right half with deep emerald green magical rays. No frames, no borders, no outline around the icon squares, no buttons, no gaps. In each half the focal object fits within an imaginary centered circle occupying 78% of that square. Bold ink linework, painterly cel shading, strong chunky silhouettes, specular bevels, deep shadows, glowing highlights, vivid warm gold trim, clean and readable at 80 px size. Left object: ONE magnificent royal blue kite shield with thick burnished gold rim, a glowing radiant four pointed pale cyan star in the middle and a pair of short white angel wings swept upwards on either side. Dynamic light streaks radiate from behind the shield. RIGHT object: ONE luminous faceted mint green heart gemstone set in a polished golden V-shaped cradle of two fresh green leaves, a chunky bright white plus sign centered inside the green heart, magical healing glints and vertical light beams behind. Markedly green, no blue in right half. Both icons identical scale. No letters, no text, no UI, no other objects.

</details>
