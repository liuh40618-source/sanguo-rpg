# Character Art Assets

本目录用于存放《三国：桃园余生》的角色专属美术资产。

建议结构：

- `portraits/`：日式动漫风人物立绘
- `avatars/`：对话与队伍界面头像
- `sprites/overworld/`：地图俯视角像素角色与行走动画
- `sprites/battle/`：战斗像素角色与动作动画
- `references/`：仅用于内部制作参考的概念图（不得误当作游戏内可用素材）

正式素材接入前，必须核对现有 Godot 角色节点、SpriteFrames、动画名称、贴图尺寸与导入设置。不要覆盖 `assets/chars/` 中的现有通用角色图集。
