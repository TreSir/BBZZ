# 游戏美术替换指南

[查看全部角色](../../美术参考/角色总览.png) · [角色目录](characters/) · [旧版角色](../../美术参考/旧版角色/) · [原始图集与裁切坐标](../../美术参考/原始图集/拆分记录.csv)

## 换一张图

打开对应兵种目录，替换同名 PNG，保留原 .import 文件。回到 Godot 等待重新导入，再重新运行游戏。头像尽量用正方形，立绘和战场图保留透明背景、朝向、脚底位置和边距。

| 文件 | 游戏中的用途 |
| --- | --- |
| 头像.png | 兵种库、出战阵容、敌情、战场出兵栏 |
| 技能.png | 备战技能栏和兵种详情 |
| 立绘.png | 静态备战展示。四个动画兵种默认显示实时模型，在资源里关闭 Live Preview 即可改用立绘 |
| 战场.png | 七个静态兵种的战斗形象，与备战立绘独立 |
| 动画/ | 骨骼场景、分层部件，以及部分角色的战斗动作帧 |
| 资源.tres | 这一套美术的引用、备战模型的位置与缩放 |

## 换整套外观

直接替换同名文件即可保留配置。要同时保留两套时，在同一编号目录中放置新素材，在 Godot 里将资源.tres 另存为新资源，在检查器中重新指定各张图片和模型。然后将 [角色清单](../scripts/character_catalog.gd) 中该编号的路径改为新资源。保留编号和排列顺序，兵种属性、存档与操作键都按编号匹配。动画模型需与原来的骨骼、动作名及挂点兼容。

例如要切回[旧版山羊盾卫](../../美术参考/旧版角色/00_山羊盾卫/)，把其中的头像、立绘和战场三张 PNG 放进 [00_山羊盾卫](characters/00_山羊盾卫/) 的新子目录，按上一步另存并切换配置。两版共用盾墙技能图标。

| 编号与目录 | 战场显示 |
| --- | --- |
| [00_山羊盾卫](characters/00_山羊盾卫/) | 单图 |
| [01_狐面剑士](characters/01_狐面剑士/) | 动作帧，源场景 Fox.tscn |
| [02_星羽法师](characters/02_星羽法师/) | 实时骨骼 Owl.tscn |
| [03_小雪怪](characters/03_小雪怪/) | 动作帧，源场景 Yeti.tscn |
| [04_雪球鼠](characters/04_雪球鼠/) | 单图 |
| [05_冰角鹿枪兵](characters/05_冰角鹿枪兵/) | 单图 |
| [06_雪兔弓手](characters/06_雪兔弓手/) | 单图 |
| [07_暗影鼬](characters/07_暗影鼬/) | 单图 |
| [08_铃兰灵羊](characters/08_铃兰灵羊/) | 单图 |
| [09_冰川巨象](characters/09_冰川巨象/) | 单图 |
| [10_幽牙猎狼](characters/10_幽牙猎狼/) | 实时骨骼 Wolf.tscn |

## 动画和场景

狐面剑士和小雪怪的战斗动作帧按 10 列、16 行排列，每格 320 × 256。编辑骨骼后，从仓库根目录运行 `godot --path War --script ../WarTests/bake.gd` 重烘焙默认两套动作帧，可在末尾加 `-- Fox` 或 `-- Yeti` 单独更新。帧序见 [poses.gd](../scripts/poses.gd)。独立立绘可单独替换，烘焙动作不会覆盖它。

[界面](ui/) 按品牌、图标、按键、模式、面板和属性分类，九宫格边距见 [ui_atlas.gd](../scripts/ui_atlas.gd)。[雪岭](scenes/pass/) 和 [春野](scenes/spring/) 各自保存地图、营地和战场图层。角色蒙皮部件、连续动作帧以及春野岸边植被按原坐标采样，替换时保持布局和尺寸。

## 导入与检查

从仓库根目录运行。最后一条命令会用现有立绘覆盖角色总览图。

```sh
godot --headless --path War --import
godot --headless --path War --script ../WarTests/art_check.gd
godot --path War --resolution 1600x900 --audio-driver Dummy --script ../WarTests/animations.gd -- --scratch
godot --path War --audio-driver Dummy --script ../WarTests/art_gallery.gd
```
