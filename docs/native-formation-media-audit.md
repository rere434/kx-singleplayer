# 原阵法三槽媒体源审计（不接运行）

这是原客户端资源诊断与本机恢复入口，不是新的技能准入，也不重构原阵法的位置、计时或作用规则。源表来自用户提供的 5670 样本。当前源文件和烘焙候选留在本机，仓库不包含原素材。

## 样本实核

- 已核九个阵法根：剑阵 100001；普通火云剑阵 100705、红莲剑阵 100706、冲霄仙阵 100740、怒涛仙阵 100741；仙阵 100022、100023、100024、100025。
- 各 I–XII 的 108 条独立 BattleArray 行、同阶 MagicType 行和 SkillStatus 标记均吻合。精确 324 个槽，去重 75 个原名。不是 324 个独立特效。原动作字段普通 901、仙阵 902，不能以动作编号推断画面布局。
- 原阵法表的 Effect1/2/3 仅是原序号。名称中的 appear/persist/cyc/disappear/destroy 或 lineup2 只给词义线索，不证各特效原开始时间、摆放、朝向、循环或撤销行为。独立 noconfirm074 标记的回合数为 0，也不是生命周期时长。
- 云样本及用户此前另附原特效目录，均未找到这 75 个同名原组。目标树清单列有其中 69 个组对应的 320 个文件（207 C3、113 DDS），**清单不是本机文件已存在或可解码的证明**。
- 六个组在该目标树清单也未列：leafconcealed_persist5、multicolorlevin_disappear1、multicolorlevin_disappear5、wushu_appear2、wushu_cyc2、wushu_disappear2。实际全量本机扫描优先于索引；不借同名系列其他阶组。

## 全量本机真实恢复

```powershell
python tools/formation_media_audit.py --root "D:\\KXClient"
python tools/fx_prepare.py --root "D:\\KXClient" --cache "D:\\KX-formation-audit" --formation-media-only
```

第一条只读取安全的原表、精确组名、实际同名目录、可选目标树清单，并报告缺失/歧义和各槽源。也支持用户自行提供的第二份原素材目录 `--extra-fx`。使用既有只读 `ini_明文` 优先覆层，源文件原处不改；缺行、重复行、异常列、变化的动作或状态标记均不产生私有绘制候选。第二条将精确同组的 C3+DDS 烘成独立本机候选缓存，材质严格使用已有准确绑定，拒绝随意同号替材质。组目录歧义、缺源/不支持格式均有明确状态；部分材质可绘不能冒称整组完整。

`--formation-media-only` 单独输出 `formation-effects.json`，**不输出游戏读取的 `effects.json`**；不能覆盖已有普通缓存，也不能混用普通准入、技能选集或推断材质选项。仍可用 `--portable`，可用 `--limit-new-groups N` 按已验证组增量续跑，原组内容变更即重新处理；不要把此诊断缓存设置为游戏的 FX 缓存。报告 schema 是 `kx.formation_effect_candidates/1`，且 `runtimePlayback=not_enabled`。游戏现有阵法行为与普通技能缓存都不因此改变。

待真实原组可用后，仍需原作时序/位置和实际战斗来源事件证据，再单独审核允许播放；不要由名字直接猜。

## 回归

`python -B tests/packaging/test_formation_media_audit.py` 用手制最小源表及粒子+C3/DDS 格式夹具，验证真组离线烘焙/复用、明文先决、缺失/重复/非法值、同一物理范围歧义、错误等级合同、普通与诊断缓存防串用。夹具不是原画面。真实 5670 样本另用以上 CLI 实核 108 条精确等级合同、75 组缺源，0 个可绘来源；故不声称实际原阵画面成功。
