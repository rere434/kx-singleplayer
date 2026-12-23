# M36 三辅助法术原演出与真实状态

以本机真实 `ini/sdb_tsv/MagicType.tsv` 与 `SkillStatus.tsv` 对应 1 阶为准，原效果只能按已解析的真实结果事件播放：

|技能|原施法动作与命中时机|原施法/命中组（屏幕独立注明）|原音|
|---|---|---|---|
|200020 灵血心诀|612；1800ms单拍|magic_zl_discharge；magic_200020|sound/skill-pl-xlxj.wav|
|200007 天风护体|612；1800ms单拍，原间隔800ms无第二拍|magic_fz_discharge；magic_200007_screen（屏幕）；magic_200007|sound/skill-pl-tfht.wav|
|300067 魔血化骨|611；1000ms单拍，原间隔500ms无第二拍|conjure-xiuluo；magic_300007_screen（屏幕）；magic_300007|sound/skill-mxhg.wav|

目前三个技能的8个精确组均无本机模型组，三条声音及源611/612动作在给定人物样本也未恢复。原魔血化骨的 `bHasFly=1,uFlyIndex=1`，`ini/flyeffect.ini` 的1号是三条 `fly_kulou`；样本无组且飞行空间、时序绑定未复原，真实战斗提示「原飞行组未接」。现有通用MagicType准备器 `tools/prepare_local.py` / `tools/fx_prepare.py` 自动覆盖这些技能的所有精确施法/命中组与声音；不是授权其它技能借图。飞行、持续粒子是独立未覆盖资源。

- 灵血心诀即使满血，只要战斗事件证明合法消耗与 `heal amount=0`，仍可触发同一确切原演出路径，提示「生命已满」，不发虚假伤害或复活。
- 天风护体只读取真实 `buff,incoming_reduction`；魔血化骨只读取真实 `debuff,incoming_damage`，目标、数值、余时与刷新状态来自模拟，不在绘制层自行挑目标。显示本机简明减伤或易伤及实际回合，物理与全部直接伤害范围按真实事件设置显示；缺范围时只显示通用易伤。原状态行 `20000701` 的 `bufftip_607/buff_607`，`30006701` 的 `bufftip_507/buff507` 当前无核实可渲染组，暂显示本机文本护/化及真实持续回合，过期、倒地不保留；不宣称已还原持续粒子。
- 源表校验缺失或路线不匹配时拒绝播放任何替代技能素材，仍显示实际结果；屏幕组一次，目标组每个实际目标一次，不重复计算数值。

`godot --headless --audio-driver Dummy --path . -s tests/fx/support_routes.gd -- "$CLIENT_ROOT" "$FX_CACHE"` 验证真实行、原图标、原时序、结果及省略告知。只在内存使用合成标记检查未来有原材料时的路由选择，不作为资源交付，也不作为原 art 验收。没有改变战斗数值、冷存档或经济。
