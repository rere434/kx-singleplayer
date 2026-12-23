# 武器：按本人资料核对，不借其他门派的模型

**在游戏里。** 创建蜀山人物，普通斗法赚到31两，在「幻兽与装备→装备与战利品」找武器商，或在开放此商人的地图走到本尊身边开柜。买剑、戴剑、卸剑是三件不同的事。人物窗与普通战斗都用创建时选择的主角；不是把同队另一人换皮。演示队的外观不算真实穿戴。攻击%/固定值与本机补充的熟练及取整仍按 [铁剑规则](iron-weapon.md)。

**这套样本。** 蜀山体形1有一条完整依据，体形3这个样本无明确覆写。没有外观依据就不卖、不扣钱、不画假剑、不加攻击。数据版本允许时，游戏会自己从本机 5670 的原表启用体形3：须同时有角色创建/体形记录、原商店货位、物品/门派/熟练条件、该体形唯一有效的外观编号、它实际的C3/DDS及该人物原身体和待机/攻击右手骨骼。体形图、名称相似、同物品编号恰有模型，均不满足条件。不需要也不建议用户自己修改原资料。条件不全时，人物窗会写明缺什么。其他物品/体形仍只盘点，不能因此购买。

**本机批量核对**（Python 3、只读、不联网、不改资料或存档）：

```powershell
py -3 tools/audit_weapon_bindings.py --asset-root "D:\KX\原资料" --summary
py -3 tools/audit_weapon_bindings.py --asset-root "D:\KX\原资料" > weapon-bindings.local.json
```

- 检查 shop.dat 里的武器商，原货位 × RoleCreateSel.dat 为该派列出的五个体形，读 ItemType.tsv、RoleDIYLook.dat、EquipmentName.ini 与 WeaponSkillName.ini。原条目、门槛、价格、属性及外观编号只输出到本机。装备分类不完全等于源表的描述短词，不能用名字连表。
- `no_explicit_override` = 没有可核对的显式行，不代表原游戏没有该件武器；可能的默认机制未证。`missing_assets` 附列该组合缺哪项，其他体形的资源不计数。`candidate_for_runtime_validation` 只是初检通过，运行时还需验证属性、真DDS和骨骼等，拒绝冲突行和跨体形缓存。`files_present_not_equippable` 表明有文件但当前玩法未核实，不计可用。
- 提供资料的实际初检为56件 × 5种 = 280组：237组无明确覆写，42组有覆写但缺文件，1组进入运行时并实测成功。体形2、4、5不在当前可建人物范围。
- 对照：[原武器商货品与物品小图](https://kx.99.com/guide/data/weapon_shop.shtml)；[蜀山门派](https://kx.99.com/guide/mengpai/sushan.shtml)；[官网真实人物装备面板](https://img6.99.com/kx/images/guide/pet/byy/byy_01.jpg)，来自[保育员说明](https://kx.99.com/guide/pet/byy.shtml)；[NPC目录](https://kx.99.com/iframe/all_npc.shtml)。官网图能认出面板/货品，不能证明体形3客户端的外观外键。网站旧图装备栏与本地5670底板分布不相同，不照旧图改写当前槽位。

**测试界线。** 原资料体形1：从0持有到首战赚72两，付31两，纸娃娃与战斗均实际显示铁剑，卸下后仍在包中，实名存档可复进；体形3原资料：即便有72两也不能提交购买。另用临时的合成映射（非原版史料）测量未来完整资料的事件链：同物品420000指向另一个视觉ID后，体形3待机与攻击同用实际对应网格，不多发装备。合成正例不得计入原资料覆盖数。可在隔离档用 `tests/iron_weapon_host.sh --asset-root=... --iron-look3-from-local` 验证自己有明确映射的原版数据；列表ID不会在渲染器里写死。
