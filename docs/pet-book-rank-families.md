# 其他四类已学兽诀的升阶（5670）

沿用已核[2013原提升窗口与材料设计](https://kx.99.com/guide/task/2013/hsjnts/index.shtml)，不把历史强化生命截图上的30%和失败+20个百分点冒充其他技能的概率。「幻兽→捕兽与出征→选个体→兽诀技能→点实际已学兽诀→提升技能」先看当前/下级效果；买书与实际升阶分开确认。只扣消耗的原宝典，不替换原1级书的学习凭证。

| 技能 | 1→2原实际效果 | 一阶源字段 usUpSucRate |
|---|---|---:|
|强化敏捷|敏捷5%→7%|200|
|强化法力|法力上限5%→7%；缺蓝不因升阶回满|200|
|强化攻击|攻击10%→12%|200|
|强化防御|防御10%→12%|500|

四族各自核对物品→一级原外键、完整原技能分级ID、MagicExplain与SkillStatus。法力是6101084，不是同名近似6100084。四族限制1→2，后续原效果有资料不等于原服高阶所有升阶规则已明。普通宝典48原价真实消耗。四类**未证**原初始成功率、源字段的单位及它用于哪一步；故各类的起始概率和失败增量单独配置，均默认本机示例20%、+20个百分点（防御不从500自动变50%），不复用生命原图结论。两条记录的材料相同也绝不能串用同一张票。生效按出生UID、确切已学书及具体技能，其他技能失败不改变本次概率；最高等级提高不是每次入场重新抽取。

当前操作区参照原有实际窗，并能按5670 GUI 1872、Control.ani映射在本机加载升级、购买和取消的原控件图；若原DDS不在本机，保留文字和来源提示。云样本无一整套原窗口皮肤，不声称像素级复刻。

轻量合验：实际M103生命二级摘录档的隔离内存副本，四种1→2通过原材料付款路径、逐券消耗、各自失败数与同源UID、五种战斗属性同时求值；53/53。该项为受控验证，不等于四种都从实际游戏窗口逐一购买。正式实玩另记。

### Actual defense II, same snow ape (Godot 4.6, Linux headless)

On a private clone from the prior health-II run, the snow ape already knew defense I. Its keeper bought exactly one 48-ordinary-spirit tome from shelf 305 (1210→1162), then explicitly confirmed its use on defense. The naturally derived first draw was 122/1000, below this local family's configured 200/1000; the test stopped on success. There was no new defense-I book, no account refill and no forced failed attempt. The original raw `usUpSucRate=500` is **not** identified as this local chance.

The next normal battle applied defense II once (80→90) alongside independently learned health II (1140→1277), attack I and mana I. It awarded one ordinary win (24→25). The real host passed 14/14; the separate read-only cold audit passed 10/10, including the unchanged three prior health receipts, one unique defense material and the same pet birth identity. Other three new rank families were checked in controlled tests, not played four times. See `tests/pet_book_family_rank_host.sh` and `tests/pet_book_family_rank_cold.py` for reproduction on an independently accrued eligible save.
