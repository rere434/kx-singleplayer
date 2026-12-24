# 共用原风鼠标详情与单击操作（本机UI）

旧普通商人原风 tooltip 从原 `jewelry_shop_page.gd` 抽成 `app/slot_detail_card.gd` 和 `app/source_slot_button.gd`。官方普通杂货商实图（480×300，equipmentbind02）及原背包开孔实图（500×300，socket02）是视觉依据：暗棕半透、小角框、左图标右名称/叠加/价格，说明在下方全宽，后一张明确写“右键点击使用”。原幻兽详情图明确单选头像与双击详情，不能一概将宠物查看或选择变成不可逆右键动作。原图私人参考不入仓；卡片保持项目原字体、普通Godot tooltip定位与原界面，不新弹出详情对话框，不另建美术体系。

## 面板接入

```gdscript
const Slot = preload("res://app/source_slot_button.gd")
const UIConfirm = preload("res://app/interaction_policy.gd")
# 对原有带拖拽的 Button 可继承 SourceSlotButton 脚本，保留拖拽和左键。
var cell = Slot.new()
cell.bind_slot({
    "title": cached_item_name,
    "icon": actual_item_icon,
    "subtitle": "原编号 "+item_id,
    "rows": [{"label":"叠加个数","value":stack_count},
             {"label":"购买价格","value":actual_cached_price}],
    "description": cached_source_description,
    "reason": cached_read_only_availability,
    "right_hint": "右键购买"
}, {"id":item_id,"page":current_page,"uid":actual_uid}, quick_action)
```

空格每次refresh用 `clear_slot()`；旧 plain tooltip（未绑定结构化卡片）仍可以普通 `tooltip_text` 使用原风包裹。卡片可以直接 `slot_detail_card.gd.make(payload, fallback, font, width)`，纯数据输入；没有交易、源文件重扫/hash、人物/宠物换选、quote或cancel。字段都是普通文字；不解析BBCode；普通悬浮卡省略错误诊断中的本机绝对路径、内部素材查找路径或URL，保留用户可读原因和真实来源短名；可用/原因仅由刷新当时的已有源字段、缓存物品属性和轻量当前余额/数量提供。原图标缺失不生成假图。左键/键盘继续原按钮链。没有显式右键回调或稳定绑定的控件不改变原右键行为。

`quick_action(binding)` 接收传入的稳定绑定**复制**，不是当前左键选项；面板必须用实时当前正确对象/页/UID、本机源和原模型重新校验，仍通过现有 quote→commit/CAS 事务。不能因为悬停可用就直接扣款、不能借用另一格、不能跳过实际源资料/库存/余额/目标限制。右键事件正常由 gui_input 到 `dispatch_right(event)`，消耗事件先于回调。短命闩属于Viewport、不是固定格：购买刷新删除旧按钮后仍拦截同一次未释放的右键重复及对应release（哪怕指针移到地图），release或窗口失焦即退回普通交互。禁用已绑定格不执行，对应按键不会漏入地图。不拦截其他鼠标键和未绑定右键。不可变换为新的测试专用交易调用。

## 确认政策

`InteractionPolicy.review(currency, actual_quote_amount, risk_tags=[])` 在**模型返回真实报价后**调用，返回 `confirm, reason, kind, valid`，不访问任何经济模型。不用悬停价格作为最终付款值。只有valid=false的异常金额必须阻止直交；未知风险或配置错误保留一次已有合法确认（配置错误另有policy_valid=false）。ordinary低价无重复确认；silver≥5000/spirit≥500为本机初始UI高价门槛（**不是实际价格或原版规则**）。none/0的普通确定动作可直接，其他非零未知币种保一次确认。不凭名词转换金币、银两、灵石或贡献。

固定高风险标签：upgrade（确实不可逆强化，不是普通确定低价学习）、random_outcome、consume_instance（永久消耗实物/宠/独立装备，不等于普通一份堆叠药或普通低价售卖）、bind、permanent_change、rare_item、special_contribution、irreversible。未知风险也只保一次确认。普通确定、已经同屏明确的低价学术可用空标签或deterministic_learning。稀有/唯一/随机/绑定/额外贡献按真实操作明确标签。若原模型明确拒绝则不得继续，无论此政策如何判。已有确认应复用同面板样式，必要时一次确认；不重复叠加第二份模态。低价普通直做仍须真实quote/commit。

可选 `user://interaction_policy.local.json`：
```json
{"thresholds":{"silver":5000,"spirit":500},"confirm_ordinary":false}
```
只接受两币阈值（0至10亿整数）及是否普通也确认；不会改任何真实模型费用、掉落、成功率、学习条件或存档。错误配置保一次确认。窗口无额外绑定则始终保持既有操作。

## 开发验收

`godot --headless --path . --script res://tests/shared_ui_interaction_guard.gd` 使用作者测试格A/B、真实Viewport的MouseMotion与MouseButton/Key事件：悬停不动已选择A或已有待确认，右键B仅作用B，B当场移除重建为C仍无第二次，拖到地图释放不漏、失焦释放、下一明确按键正常、被禁格无 action、未绑定行为等同旧Button、左键/键盘原入口。纯UI确认阈值和风险政策有边界/配置异常守卫。模拟事务只证明组件按键边界，不能声称已验证真实货币；具体商城/仓储/学习等仍须各自原模型与真实存档执行业务验收。Linux headless可证卡片文本、实际图标控件、样式alpha、尺寸/布局和输入，不冒充Win11实际像素截图。
