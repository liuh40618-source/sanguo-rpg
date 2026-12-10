# 三国结义 · 像素三国 RPG（Godot 4.3+）

一款以《三国演义》为题材的像素风 **RPG 为主 + 治政经营叠加** 小游戏。你将扮演刘备，在桃园与关羽、张飞结义，走格子探索村庄、田野、黄巾大营与盟军营地，和 NPC 对话、招募同伴、随机遇敌，并在玩家可操作的回合战斗中使用技能、道具、换人与撤退。

战斗之外还要治政：开垦农田、征兵、赈济、修墙、押运粮道。第一章通关后运粮两趟，才能打开黄巾大营中央的关东门进入第二章。虎牢关、官渡、赤壁三场演义关，则用士气、粮草、军师关系与计谋复刻三国名场面。

## 截图

| 村庄探索 | 桃园结义 | 普通战斗 |
|---|---|---|
| ![村庄探索](docs/screenshots/02_village.png) | ![桃园结义](docs/screenshots/07_guide.png) | ![普通战斗](docs/screenshots/03_battle.png) |

| 演义关战斗 | 治政面板 | 粮道护送 |
|---|---|---|
| ![演义关战斗](docs/screenshots/33_guandu_battle.png) | ![治政面板](docs/screenshots/14_econ_panel.png) | ![粮道护送](docs/screenshots/15_convoy_panel.png) |

更多真渲染截图在 `docs/screenshots/`。

## 安装 APK

现成的 v2.1.0 安装包在 [`releases/sanguo-rpg-v2.1.0.apk`](releases/sanguo-rpg-v2.1.0.apk)，版本信息与 SHA-256 见 [`releases/README.md`](releases/README.md)。Android 7.0 起可安装，支持 arm64-v8a 与 armeabi-v7a。

## 运行

1. 用 Godot 4.3 或更新版本打开本文件夹（`project.godot`）。第一次打开请等待资源导入完成。
2. 运行 `res://scenes/main.tscn`。内部分辨率 320x180，窗口 1280x720（整数缩放）。

## 操作

- 方向键 / WASD 移动，Z / Enter / 空格 / J 确认，X / Esc / Backspace / K 取消。
- M / Tab 打开暂停菜单（队伍、背包、治政、演义关、存档、回到标题）。
- Q / E 快速翻页；移动端使用固定位置的十字键与 A/B 键。
- 桌面调试触屏可加 `-- --force-touch`；验证/截图可加 `-- --skip-privacy` 跳过首次隐私提示。

## 核心循环

1. **探索**：走格子地图，NPC 对话、宝箱、路牌与一次性剧情点。
2. **结义与招募**：桃园石台完成结义，关羽、张飞加入队伍。
3. **战斗**：随机遇敌、剧情战、守关战与演义关；玩家逐回合选择技能、道具、换人或撤退。
4. **治政**：农田、征兵、赈济、城墙与四季结算；粮草、民心、兵力互相牵制。
5. **粮道**：发车、护送、途中被劫、护粮战、运达清点；两趟运粮是开东门的前置。
6. **章节门控**：第一章通关回大营，运粮两趟后自己打开关东门，进入第二章盟军大营。
7. **演义关**：虎牢关、官渡、赤壁，士气、粮草、兵力、军师关系与计谋共同决定战果。

## 战斗界面

v2.1.0 重做了战斗 HUD，普通遭遇战与演义战共用一套视觉语言：

- 暮色战场：三段天幕、远山剪影、草地、站台与双方立绘。
- 敌我战报卡：姓名、等级、兵种、状态、体力数值与血条；我方额外显示经验条。
- 指令卡：战斗 / 队伍 / 道具 / 撤退，或演义战的挑战 / 计谋 / 鼓舞 / 合围；金色描边标出当前选项。
- 战报栏：左侧显示回合、关卡名与战斗消息；技能/计谋详情也在这里展开。
- 演义战状态：我军/敌军士气双条、粮草、兵力、决战就绪状态与军师关系。
- 回合显示：普通战与演义战都会在战报栏顶部显示当前回合。

## 治政与粮道

资源与规则集中在 `scripts/econ.gd`：

- 农田 Lv1–Lv5 决定每季产粮与征兵上限。
- 养兵每季消耗粮草；粮草见底会掉民心；民心过低会有兵变风险。
- 粮车发车垫付 15 粮、装载 40 粮，可派 0–5 人护送，每名护送兵降低约 3% 被劫概率。
- 粮道途中分三段剧情；被劫会进入护粮战，胜则夺粮加民心，败则大损。
- 运达后回村清点，累计 `convoy_done`；两趟后可开东门。
- 军师关系 0–100，随存档保存，直接放大演义关计谋效果。

## 章节与结局

- 第一章：桃园结义 → 村庄周边 → 黄巾营地 → 张角。
- 第一章通关不自动跳章：回到大营，完成两趟粮道，打开关东门。
- 第二章：盟军大营 → 虎牢关/官渡/赤壁演义关 → 第二章结局。

## 隐私与适龄

首次启动显示隐私政策、适龄提示 12+ 与未成年人健康提示，确认后写入 `user://privacy_accepted_v1.txt`。游戏为纯离线单机：不联网、无账号、无内购、无广告与支付 SDK。

## 主要文件

- `scripts/main.gd`：入口，标题 → 世界 → 结局 → 回标题；隐私提示。
- `scripts/world.gd`：走格子探索、NPC、遇敌、剧情点、粮车推进与章节门控。
- `scripts/battle.gd`：回合制战斗与新版战斗 HUD；演义关分支。
- `scripts/econ.gd`：治政、四季、粮道、章节门控与演义结算数值。
- `scripts/game.gd`：全局状态、队伍、背包、旗标、军师关系与存档。
- `scripts/ui.gd`：对话框、菜单、商店、治政/粮道面板与基础 UI 组件。
- `scripts/touch_controls.gd`：移动端固定十字键 + A/B 按键。
- `scripts/db.gd`：武将、敌人、技能、道具、剧情文本与演义关配置。
- `tools/`：验证、真渲染截图、TapTap 物料与字体裁剪脚本。

## 验证

核心回归（全部 PASS 才算通过）：

```bash
godot --headless --path . tools/econ_verify_scene.tscn
godot --headless --path . tools/story_verify_scene.tscn
godot --headless --path . tools/collision_verify_scene.tscn
godot --headless --path . tools/keyboard_verify_scene.tscn
godot --headless --path . tools/icon_verify_scene.tscn
godot --headless --path . tools/convoy_run_scene.tscn
godot --headless --path . tools/convoy_story_run_scene.tscn
godot --headless --path . tools/gate_verify_scene.tscn
godot --headless --path . tools/gate_run_scene.tscn
godot --headless --path . tools/romance_verify_scene.tscn
godot --headless --path . tools/romance_stages_verify_scene.tscn
godot --headless --path . tools/battle_ui_verify_scene.tscn
godot --headless --path . tools/touch_verify_scene.tscn -- --force-touch
```

真渲染截图（不能加 `--headless`）：

```bash
godot --path . tools/capture_scene.tscn
godot --path . tools/romance_capture_scene.tscn
godot --path . tools/romance_stages_capture_scene.tscn
```

字体新增中文后必须重跑：

```bash
D:/Python/Python1/py/python.exe tools/make_font.py C:/Windows/Fonts/msyh.ttc
```

## 版本

- v2.1.0 / versionCode 31：恢复 RPG 主流程，重做战斗界面；治政、粮道、章节门控与演义关保留为叠加层。
- 包名：`com.liuh40618.taoyuanjieyi`
- Android：minSdk 24（Android 7.0），targetSdk 35，双 ABI（arm64-v8a / armeabi-v7a）。
