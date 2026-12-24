# 仙元购买原生蛋宠包（M52 交易部分）

5670 `ItemType.tsv` 行10199/10212：原2007985是5只原生蛋宠包，原2007998是10只原生蛋宠包，分别同价10仙元、堆99、原动作9200000（未执行）。原描述明确六种中任选一种，不能把两个同时存在的原ID视为同一个商品，也不因同价而暗中只发5个。原官网 [仙元大作战](https://kx.99.com/guide/task/immortal_battle.shtml) 说明可兑换培养物，实见旧财神对话。沿M51同一原价目录，买包与真实背包打开各一个事务。

M52商城仅在独立 `game/egg_package.gd` 的 `purchase_ready(root,profile,growth,package_id)` 真消费者核验成功时可购买。没有原表/头像/出生证据、原包支持或有效档时拒绝。当前样本六原模型全缺，允许实际原蛋孵化唯一UID入储备（QA另实现），并明确没有3D不得实际训练/出征、不替换别的动物；完整用户资源同源Catalog证明真实模型/动画后才可出阵。

一件原礼包必须真实消耗10已兑换仙元，只向 `p.inventory[package_id]` 加1。商城不打开礼包、不产任何蛋/宠、不加修为。独立 `local_immortal_pack_purchases` 采用 schema1/角色owner/真实原包行摘要/source/counts两ID累计/最后唯一购买uid+serial+原时刻；主M51的15字段及source摘要**不修改**，总spent核原瓶3×数量+药12×数量+这两个原包10×累计。任何伪造未买包、原资料变化或币不守恒拒绝。QA的后续开包按 `Immortal.purchased(p,root,id)`（有效累计/0，无效-1）与已开启包计数核总持有量；开包后蛋的独立账本交给实际孵化消费者。两种实包的购买独立原子保存，失败不扣钱也不发包。

`tests/immortal_pack_source.gd` 用真实M51已花费仙元的实际档只读验证原源和旧档兼容、未付伪包及无实际消费者拒绝。组合后 `tests/immortal_pack_host.sh --asset-root=... --supplement-root=... --verified-slot=真实M51已炼化两次档` 独立复制旧档，实际活跃时间赚额外仙元，经真实商城购买两原实物、写锁失败、冷启；后续QA直接从真实采购档启动原包开包与持蛋孵化。独立未合消费模块阶段不声称真正已出售。
