# 原版 NPC 交谈：底窗与身份（M6）
取证页：[官方 1–10 级任务](https://kx.99.com/guide/data/quest01_10.shtml)。[现场图二](https://img8.99.com/kx/2012/03/26/2.jpg) / [现场图三](https://img8.99.com/kx/2012/03/26/3.jpg)，图片路径日期 2012-03-26，各 650×350；核对 2026-12-23。它们是引路仙子的交流图，不是任务日志，也没有展示下列三个 NPC 的立绘。

- 保留现场世界作为背景，在下部出现米黄底、桃粉角花的横向对白，关闭在窗右上，下方选动作。按 F 必须真的到达原 NPC 或能走到的邻格；选择地图标记不等于抵达。
- 真实窗皮来自用户本机松散的 `ani/Control.Ani` → `NPCDialogBox_BG`、`NPCDialogBox_CloseBtn`、`NPCDialogBox_ArrowBtn`、`DialogBox_TaskIco`、`DialogBox_ChatIco` 对应 DDS。不带原图入仓；读取有界并拒绝目录穿越。背景 4 帧是四张完整的高度变体，并非切四片重新拼图。普通模式与展开原表使用不同高度；这是本机选型，不是原引擎布局参数。
- 原图中左边是引路仙子专属插图，**不要借给别的 NPC**。本站原样本中：4176 落难强盗（52,46）、4175 花花（41,28）、4177 花管家（32,29），三者在逻辑图 10089；`MapFlagNPC.ini` 的坐标与 `Questinfo.dat` 起止项能对上。三者的 `material1600` 都是地图路标图，不是头像，也不是动作索引。未找到从这些记录到对应立绘、C3 或动作的完整链，故只写真实姓名并标注“未核实”。不能从此推断整个原游戏没有他们的模型。
- “原表详情”显示本机任务叙述和等级等约束，不冒充逐句原版台词。“线索重演”是既有无奖检查；“剧情委托 · 有奖励”进入独立现实到点的单机委托。单独开窗不领奖、不记录进度。Esc 或原皮右上角关窗。
- 再查本机：`python tools/world_npc_appearance_audit.py --root "/path/to/game" --map 10089 --npc 4176 --npc 4175 --npc 4177`。只查 loose 明文、唯一显式字段和可见 DDS；编号或名字相似不算图像外键。新增源版本需要重新核验。
- 验收：`GODOT=/path/to/godot sh tests/original_clue_ui.sh --asset-root=/path/to/game`，`sh tests/story_contract_ui.sh --asset-root=/path/to/game`。以隔离档检验四次交谈、原皮/操作选择、未点不发、提交后重登，另验三段有奖委托。不等于 Win11 实机验收。
