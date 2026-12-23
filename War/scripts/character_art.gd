extends Resource

@export var portrait:Texture2D
@export var illustration:Texture2D
@export var skill:Texture2D
## 战场单图或预渲染动作帧。实时骨骼单位留空。
@export var battle:Texture2D
@export var model:PackedScene
## 关闭后，备战界面使用独立立绘。
@export var live_preview:=true
@export var preview_position:=Vector2.ZERO
@export var preview_scale:=1.0
