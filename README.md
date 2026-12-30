# 暴兵战争

游戏以手绘奇幻动物军团为主题。雪岭只是其中一个关卡，场景、气候和环境色随关卡变化。跨关卡共用的界面风格见 [UI 美术参考](美术参考/UI/README.md)。

用 Godot 4.8 开发的策略游戏，支持单人爬塔和[局域网双人对战](War/玩法说明.md#局域网双人对战)。从 16 种兵里选择最多 8 种组成阵容，招募部队、积累收入，找准时机施放军团技，攻破对方的水晶。

[开发计划与进度](开发计划与进度.md) · [核心玩法策划案](暴兵战争-核心玩法策划案-v0.4.md) · [平衡模拟器](WarTests/balance.gd) · [克制热力图](平衡报告/霜棘萤灯/克制热力图.html) · [霜池、毒棘与灯偶复测](平衡报告/霜棘萤灯/复测.md) · [炮狸与蛙师复测](平衡报告/烟花与回声/复测.md)

## 运行

用 Godot 4.8 导入 [War/project.godot](War/project.godot)，等待首次资源导入完成后按 F5。Windows 用户也可以把 `godot.exe` 加入 PATH，然后双击 [PlayWar.cmd](PlayWar.cmd)。

在仓库根目录也可以运行以下命令。

```sh
godot --headless --path War --import
godot --path War
```

选择「开始游戏」→「爬塔远征」→ 海图区域 → 地图上的红旗关卡 →「开始挑战」。拖动地图或用滚轮浏览分区，关卡随胜利依次开放。点击头像或按 Q 到 I 招募，备战时点击「指挥官」选择被动与主动技能，空格施放对应军团技（全军战吼、神圣庇护、战场复苏或定点壁垒），Tab 切换倍速，Esc 暂停。背景音乐默认关闭，可从齿轮菜单单独开启。

## 角色与美术

[角色总览](美术参考/角色总览.png)列出全部兵种和旧版盾卫。[美术替换指南](War/art/README.md)说明如何更换头像、立绘、动画和整套角色资源。

## 项目文件约定

| 目录 | 内容 |
| --- | --- |
| [War/art](War/art/) | 游戏实际加载的角色、场景和界面资源。图片与对应的 `.import` 一起提交 |
| [War/fx/skills](War/fx/skills/) | 战斗特效入口及各兵种的技能逻辑 |
| [shared](War/fx/skills/shared/) | 多个兵种共用的绘制器、刀光、冲击、光束等材质 |
| [yeti](War/fx/skills/yeti/) | 小雪怪的冰拳、进化和狂暴特效。普通冰拳由 `ice_rush.gd` 驱动 |
| [WarTests](WarTests/) | 绑骨、烘焙、验证脚本及[动画与特效说明](WarTests/六兵种动画与特效.md) |
| [美术参考](美术参考/) | 设计稿、留档方案和精选演示。游戏运行时不依赖此目录 |

移动脚本或着色器时保留配套的 `.uid`，同步修改场景与脚本中的 `res://` 路径。临时截图、录制原始帧和本机工具放在根目录的 `.tools/`。

## 开发与测试

- [玩法说明](War/玩法说明.md)涵盖操作、阵容、存档和关卡规则。
- [兵种与数值配置](War/balance/)包含基础属性、经济、攻防倍率、特性和关卡难度五张 JSON 表。
- [模拟器运行说明](暴兵战争-核心玩法策划案-v0.4.md#4-自动平衡模拟器)介绍如何生成[逐局数据](平衡报告/对局.csv)，并用[关卡复测脚本](WarTests/gauntlet.gd)检查推荐阵容。
- [美术提示词存档](美术资源与生图提示词-v0.3.md)记录原始素材的创作要求。
- [试玩检查](WarTests/试玩检查.md)列出战斗规则、输入和性能测试。先完成首次导入，再从仓库根目录运行测试。
- [音乐与音效来源](War/audio/来源.md)列出了三首场景循环配乐、46 个用项目内 CC0 实录制作的音效文件。重新剪辑实录片段可安装 NumPy、SciPy 和 SoundFile 后运行 `python WarTests/prepare_recordings.py` 和 `python WarTests/prepare_countdown.py`。

```sh
godot --headless --path War --script ../WarTests/rules.gd
godot --headless --path War --script ../WarTests/collision.gd
godot --headless --path War --script ../WarTests/climb.gd
godot --headless --path War --script ../WarTests/recordings.gd -- --scratch
godot --path War --resolution 1600x900 --audio-driver Dummy --script ../WarTests/mouse_audio.gd -- --scratch
```
