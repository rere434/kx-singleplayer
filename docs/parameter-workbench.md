# 不进编辑器也可以调单机参数

原物品号、地图坐标、技能来源不在本工具的修改范围。这里的“导出”只**创建一个新的独立覆盖表**，不会修改游戏、原资源、旧参数或存档。核心规则仍能在 Godot Inspector 的 `rules/default_rules.tres` 调；其它系统各有独立 JSON，启动时验证。源资料只能填已标定的含义，无法证实的规则按单机设计列出。

Windows 从仓库根目录运行（macOS/Linux 将 `py -3` 替成 `python3`）。均为无交互命令，stdout JSON，失败返回2：
```powershell
py -3 tools/tune_rules.py list --section battle
py -3 tools/tune_rules.py preview --section creation --set opening.default=experience
py -3 tools/tune_rules.py preview --section battle --set fusion_rate=0.75
py -3 tools/tune_rules.py preview --section school --set fees.200022=5
py -3 tools/tune_rules.py preview --section martial --set fees.100701=15 --set life_basis=maximum
py -3 tools/tune_rules.py preview --section native_traits --set splash_damage_percent=50
py -3 tools/tune_rules.py export --section hunt --set scales_per_victory=2 --out-dir "D:\游戏\新参数"
```

`list` 列稳定键、类型、默认值、范围/枚举、来源；`preview` 只显示将写的内容。导出目录须已存在，遇到同名文件会拒绝；先备份自己的旧参数，再把生成的文件放到游戏「单机参数 / 存档说明」显示的用户数据目录，重新启动。**不要把输出指向原资源目录。** 多键可多写几次 `--set`；同一命令只处理一个系统的文件，门派传习银按各自配置成组（蓬莱两项，蜀山和罗刹四项），自动把未改项补成原默认值。对已有个人覆盖不自动合并。蓝量/银两等已在存档上的数值不会因改表重写。

当前提供 `battle`（含正差吸收比例）、`alchemy`（运费/练习鼎）、`hunt`（委托门槛/掉鳞数/敌方数据）、`school`（蓬莱本机学费）、`martial`（蜀山和罗刹的传习银、扣血基数及易伤幅度）、`native_traits`（邻位波及伤害倍率，非原文触发率）、`creation`（只在新档生效的初始幻兽属性）、`music`（本地音量）。各专项还有本工具未收录的高级表，请看对应玩法文档。人物初始/装备伤害及分段表现不等于复原原服务器数值。

## 其余三派与护主
- `py -3 tools/tune_rules.py preview --section three_schools --set fees.501001=8`：六合箭学费改8两，另两门维持默认；不会改变旧的蜀山、罗刹四项学费覆盖表。
- `py -3 tools/tune_rules.py preview --section native_guard --set share_percent=40 --set scope=basic_only`：只对普通攻击分担40%。这不是原版百分比；来源只足以证罗汉熊会保护主人。是否计入宠自身防御动作可另设 `pet_guard=owner_then_pet`。改的是护主分担，不是原生宠初始属性、幻化吸收或其他宠物的生命加成。

洞窟「荧光结晶」的开关独立于鲶鱼鳞：例如 `py -3 tools/tune_rules.py preview --section crystal_hunt --set crystals_per_victory=2 --set enemy_stats.hp=425`。只改每次符合任务的胜利给几颗和单机敌人生命，不改原表交付总数五颗。

杂货 `grocery.local_price_percent`（工具组 `grocery`、键 `local_price_percent`）仅改变本机购买价；不会修改原道具效力、玩家已有银两或库存。

人物配点独立于宠物幻化：`py -3 tools/tune_rules.py preview --section hero_growth --set fixed_points_per_level=2`。已培养角色会核对原成长表和规则指纹；不要半途替换后期待自动重算，建议用另一个未开局档试不同方案。提示不匹配时恢复旧资料、规则可继续，不覆盖原投入。

六维正差的全局比例用 `battle.fusion_rate`；分属性权重、每一点如何折算进实际战斗则用 `pet_birth`。例如 `py -3 tools/tune_rules.py preview --section pet_birth --set rate_weight_percent.luck=0 --set combat_per_point.mp=2`。幸运没有暴击率映射；原因与逐项来源见[初始六维](individual-fusion.md)。


**装备／普通地图**：`iron_weapon` 仅开放单机起始熟练、计算顺序与舍入，铁剑原价和属性不能改；`ordinary_field` 可对四张图分别设75–150%的普通敌方数值，指定委托不受影响。额外地图的[玩家自编遭遇](custom-field.md)另用手工配置，默认关闭。

**竹林驯宠／洞窟清剿**：例如 `py -3 tools/tune_rules.py preview --section field_taming --set chance_bp=5000` 将这次单机相遇的基础机会调为50%；`py -3 tools/tune_rules.py preview --section cave_patrol --set entry_policy=strict` 恢复清剿的严格入场条件。它们不改变官方证实的怪物、坐标、击退数量，亦不把样本没有的前置3605补记为完成。

蓬莱一级学费继续用 `school`；二阶单独用 `penglai_rank`，例如 `py -3 tools/tune_rules.py preview --section penglai_rank --set fees.200005=30`。另一招的二阶费用自动补齐。

**幻兽神技试修**：`py -3 tools/tune_rules.py preview --section pet_art_lesson --set required_wins=2 --set silver_fee=60`。关闭 `allow_local_lesson` 只停新教学，不清除旧档已学个体；试修不是原服飞升。

**战中换宠**：例如 `py -3 tools/tune_rules.py preview --section pet_relief --set consume_owner_turn=false`。只影响手动召唤，仍禁止同一行动快速反复换入。

**蓬莱进阶**：例如 `py -3 tools/tune_rules.py preview --section penglai_upper --set "pricing.200022=[36,12]"`。这两个整数是三阶学费和往后每一阶增加的银两；另一术的必要配套键会自动补齐，真实技能耗蓝和百分比不在这个费用组里修改。


普通野生的成功率/负伤加成可用 `ordinary_capture` 单独调；`fieldlog` 调南门兽踪簿是否开放、一次性交接经验；`martial_ranks` 给四门进修术按 [二阶费用、升阶增量] 调整。仅影响本机；捕宠名单不能在工具里扩写。

**可选单机初值评星**（不等于原服综合评分）：`py -3 tools/tune_rules.py list --section local_initial_star` 列出六个整数及五项权重总和约束；`py -3 tools/tune_rules.py preview --section local_initial_star --set power=2 --set weights.hp=6000` 只展示合法覆盖。幂1–3、各权重0–30000、五项合计1000–150000，工作台预览/导出和Godot同一约束。只导出 `local_star.local.json` 到指定目录，不替玩家启用评星，不重算历史已确认分。见[单机初值评星](local-initial-stars.md)。

### M43–M44 可配置成长与遭遇

- `py -3 tools/tune_rules.py preview --section person_achievements --set reward_milli_per_ball=1000`：原成就经验球奖励的明确单机解释，旧有不同分母余数保护。
- `py -3 tools/tune_rules.py preview --section double_experience_potion --set duration_seconds=900 --set bonus_pct=100 --set apply_yuan=true`：仅新使用药水采用新值，宠/保育/元婴独立开关，经验宝石和休息按基础人物分流分别加。
- `py -3 tools/tune_rules.py preview --section local_world_boss --set chance_bp=2000 --set daily_limit=2 --set boss_stats.hp=2000`：原身份烟魔老道的单机机会、数值和奖励。部分boss_stats会扩成完整五项默认值，保存前可审阅；原掉率/怪物数值未证。
- `battle` 组的 `initial_xp_curve`、`source_xp_numerator`、`source_xp_denominator` 为显式新档选择；后改不会重解释已经绑定的角色。

以上仍遵守工作台只预览、由使用者选择导出到自己的目录。未知键或越界拒绝，原资源和现有档不被直接修改。
