# 暴兵战争项目偏好

## 美术设计

美术可按任务选用 Antigravity CLI 或内置 imagegen。根据透明通道、构图、风格一致性和实际成图效果选用，不限定单一工具。此机的 PowerShell 命令为 `& "$env:LOCALAPPDATA\agy\bin\agy.exe" --print "具体美术需求"`。说明角色设定、参考图、输出规格和保存位置。仅需创意建议时说明只返回文字。

## 音效

以后为本游戏新增或重做音效时，默认使用 Sound 的 `audiogen:generate-audio` 技能创作，包括界面交互、转场、战斗和环境音效。保持自然的听感，避免用程序生成的蜂鸣声代替音效。除非用户另有要求，保留其他已有音效，背景音乐默认关闭。

## 战斗特效

战场是有透视的 2.5D 场景。角色动作和特效要对齐实际落脚点、受击点和朝向，区分地面、角色前后及纵深。优先用可复用、可调参的 Shader 搭配美术贴图和粒子系统，避免用代码绘制矢量图形代替美术细节。需要动作重量、实体轨迹或零散碎屑时，配合骨骼动画或粒子系统。效果跟随战斗时间，兼容暂停、倍速和对象池复用。

## 动画与特效视频录制

后续完成角色动画、战斗特效、场景优化需要输出审阅视频时，默认沿用 `.tools/hare_reel.gd` 的方案：

- **录制脚本**：新建独立 `SceneTree` 脚本（参考 `.tools/hare_reel.gd`），加载真实场景（如 `War/WarbandPreview.tscn`，可动态继承 `res://scripts/warband_preview.gd` 覆写 `_draw()` 与 `paint()`），关闭 `_process`，按固定步长（30 FPS，精细动作可用 60 FPS）精确驱动 `clock`、镜头、动作、特效和天气切换；关键动作配合 0.5× 慢放并顺手保存数张关键帧 PNG 自查穿帮与特效位置。
- **渲染输出**：不用 `--headless`，需真实图形设备并隐藏窗口：
  ```powershell
  $godot = (Resolve-Path ".tools/droid/engine/godot.windows.opt.tools.64.exe").Path
  $project = (Resolve-Path "War").Path
  $p = Start-Process -FilePath $godot -WorkingDirectory $project -ArgumentList "--path . --audio-driver Dummy --resolution 1280x720 --disable-vsync --script ../.tools/<script>.gd -- --scratch" -WindowStyle Hidden -PassThru
  $p.WaitForExit()
  if ($p.ExitCode -ne 0) { throw "Godot 录制失败" }
  ```
- **连续原始帧与编码**：每帧 `await RenderingServer.frame_post_draw` 后转 `Image.FORMAT_RGB8` 直接写入单个 `.rgb` 文件，避免大量中间 PNG。用本机 `imageio_ffmpeg` 获取 FFmpeg 编码 H.264 MP4（`1280×720` 或 `1920×1080`、`-crf 16 -preset fast -pix_fmt yuv420p -movflags +faststart -an`，时长 10–20 秒；基于 `WarbandPreview.tscn` 时加 `-vf "crop=1280:592:0:0"` 裁去底部控制栏）。确认 MP4 生成成功后再清理临时 `.rgb` 文件。
