# 猛虎破、虎煞袭 I–XII 与三奖励被动原演出（M51）
原 MagicType、独立 SkillStatus 及禅宗原技能视觉资料逐阶核实。所有真实HP值来自实际结算，不按演出次数重复。
- 猛虎破400027：真实本人380起手、607攻击，1600ms单拍320，381返回；原命中组 beat_300_1（I–II）后缀2/3/4/5真实分级至XII。单真实目标单次伤害；所有5组和原 Skill-mhp.wav 此样本缺源，不能拿其他低阶或虎煞图替代。
- 虎煞袭400001：本人380起手、602攻击、2200ms单拍320；I–II原 beat_301 实际可绘（原5 C3及5 DDS），III–IV _2、V–VI _3、VII–VIII _4、IX–XII _5 均原分阶真实引用，但样本缺源。原 Skill-MZ-hsx.wav 同样缺。真初击一次伤害，抵抗/死亡不发虚假伤势。原12条独立SkillStatus均 buff_542 持久原组、beat_300 每实际周期原组、3个人回合；当前这两组也缺源。
- 实际状态携真实应用阶、施者当时身体/个体及实际受者；后来当前施者换身或学习不同阶，都从真实历史状态及对应原SkillStatus精确行核，不重播初击或声音。缺该阶原状态行即便另阶具同名资源也不借，实际HP浮字仍保留。旧I测试夹具保持此前已验证接口。
- 天机100708、灵兽心诀200082、探云600001均真实普通战斗后的被动奖励，不播各阶原MagicType残留stub，不假造技能伤害/音画；真实奖励由机制独立结算。
- 本机原样本+原补充实际准备12个本批原独特组（10初击、2持续/周期），只有beat_301可绘；总缓存请求15含3通用组，1真实可绘、14缺源。原目标树可见其它11相关原组（c3/effect/magic/beat_300、beat_300_1–5、beat_301_2–5、buff_542）均当前未提供，合106文件、1946609字节；用户本机完整根具同名原文件即可精确验证/导入，不要求传全包。
- 测试 47/47 独立原源与实际当前媒体：每级真实原组/时序、12条独立状态，I真实原atlas一次，高阶明确缺，真实施加阶/历史受者、原周期事件独立、缺准确原行不借、三个真实奖励被动不播放。周期路由一个8×8内存测试标记不是原图，不入实际游戏媒体。原状态准备器回归通过；真实合法角色宿主另验。

### M51 integrated genuine cold-save host regression

On the merged mechanics and presentation source revision `3976746`,
`tests/school_tiger_rank_fx_host.sh` reads an explicitly supplied, independently
and legitimately earned test slot, copies it into a fresh isolated HOME, and
cold-loads the original Zen body and real monster_480. It does not generate a
profile or grant ranks; the ordinary save is not modified by the no-award arena.
The test-only `.2` guard factor lets the original target survive all measured
personal turns. Lower injury rank uses the native pacing, while XII and the
subsequent actual turns use the explicit fast setting. No timing mode alters
real damage accounting. Two actual host runs passed 7 and 10 checks:

- I Tiger injury: actual 387 damage, one original `beat_301` cached atlas
  dispatch, then three independent 19 HP losses each paired with the one real
  injury numeral. Exact attack action sequence 380/602/320. The periodic
  `beat_300`, `buff_542` status and `skill-mz-hsx.wav` are still absent.
- XII Tiger injury: actual 529 damage, three independent 85 HP losses, one
  initial attack sequence 380/602/320. Actual original `beat_301_5` source
  absent and no replacement atlas played; exact historical grade/source and
  true target body remain attached to each periodic receipt.
- XII Tiger strike: actual 535 damage once, original sequence
  380/607/320/381, exact `beat_300_5` and `skill-mhp.wav` absent, no replacement.

Both isolated no-award host runs preserve the independently earned profile
bytes; the test checks real legal skill menu and actual target geometry, only
one numeric initial receipt, exact originally declared action/group, and no
cast restart for injury ticks. This is a Godot scene/runtime dispatch test,
not a new Windows GPU, screenshot, or audible-media acceptance.
