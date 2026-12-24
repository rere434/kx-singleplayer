extends RefCounted
## UI confirmation policy only. Never quotes, spends, persists or changes
## any economic rule. Evaluate the actual returned quote, not a hover guess.
const DEFAULT_FILE="res://rules/interaction_policy.json"
const LOCAL_FILE="user://interaction_policy.local.json"
const SCHEMA="kx.ui-interaction/1"
const CURRENCIES={"silver":"银两","spirit":"灵石"}
const RISK={
	"upgrade":"不可逆强化",
	"random_outcome":"随机结果",
	"consume_instance":"永久消耗实物或个体",
	"bind":"绑定或锁定",
	"permanent_change":"永久变更",
	"rare_item":"稀有物品",
	"special_contribution":"特殊贡献",
	"irreversible":"不可逆操作"}
# Safe tags are explicit; an unknown risk label will never silently become
# an ordinary action. Ordinary stack medicine, purchase/resale/transfer and
# deterministic low-price learning need not be tagged as irreversible.
const SAFE_TAGS=["ordinary","ordinary_buy","ordinary_sell","ordinary_transfer","stack_use","deterministic_learning","claim","view"]

static func _uint(n,max_value:int=1000000000)->bool:
	return (n is int or n is float) and is_finite(float(n)) and floor(float(n))==float(n) and n>=0 and n<=max_value
static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}
static func policy_from_json(base,patch)->Dictionary:
	if not base is Dictionary or base.get("schema")!=SCHEMA or not base.get("thresholds") is Dictionary or not base.get("confirm_ordinary") is bool:return _bad("交互确认基础参数无效。")
	if not patch is Dictionary:return _bad("交互确认覆盖参数无效。")
	for key in patch:
		if key not in ["thresholds","confirm_ordinary"]:return _bad("交互确认覆盖含非UI字段。")
	var th=base.thresholds.duplicate(true)
	var changes=patch.get("thresholds",{})
	if not changes is Dictionary:return _bad("交互确认门槛须为对象。")
	for k in changes:
		if not CURRENCIES.has(k):return _bad("交互确认门槛包含未知币种。")
		th[k]=changes[k]
	if th.size()!=2:return _bad("交互确认门槛不完整。")
	for k in CURRENCIES:
		if not _uint(th.get(k)):return _bad("交互确认门槛须为0至10亿整数。")
		th[k]=int(th[k])
	var ordinary=patch.get("confirm_ordinary",base.confirm_ordinary)
	if not ordinary is bool:return _bad("confirm_ordinary 须为布尔值。")
	return {"ok":true,"thresholds":th,"confirm_ordinary":ordinary,"schema":SCHEMA}
static func settings()->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_FILE))
	var patch={}
	if FileAccess.file_exists(LOCAL_FILE):
		var dir=DirAccess.open("user://")
		if dir==null or dir.is_link(LOCAL_FILE.get_file()):return _bad("交互确认配置不能指向其它文件。")
		var f=FileAccess.open(LOCAL_FILE,FileAccess.READ)
		if f==null or f.get_length()<2 or f.get_length()>8192:return _bad("交互确认配置无法读取或超限。")
		patch=JSON.parse_string(f.get_as_text())
	return policy_from_json(base,patch)
static func _decision(confirm:bool,reason:String,kind:String,valid:bool=true)->Dictionary:
	return {"confirm":confirm,"reason":reason,"kind":kind,"valid":valid}
static func review(currency:String,amount,risk_tags:Array=[],resolved_policy:Dictionary={})->Dictionary:
	if not _uint(amount):return _decision(true,"实际报价金额无效或超限，不能直接处理。","invalid_amount",false)
	var p=settings() if resolved_policy.is_empty() else resolved_policy
	if not p.get("ok",false):
		var guarded=_decision(true,"本机确认参数无效，保留一次确认："+str(p.get("reason","")),"invalid_policy")
		guarded.policy_valid=false;return guarded
	amount=int(amount);currency=currency.strip_edges().to_lower()
	for tag in risk_tags:
		if not tag is String:return _decision(true,"未明确风险标记，保留一次确认。","unknown_risk")
		if RISK.has(tag):return _decision(true,str(RISK[tag])+"，请确认一次。","explicit_risk")
		if not tag in SAFE_TAGS:return _decision(true,"未明确风险标记："+tag.left(40)+"，保留一次确认。","unknown_risk")
	if amount>0 and not CURRENCIES.has(currency):return _decision(true,"不是已核普通银两/灵石报价，保留一次确认。","other_currency")
	if p.confirm_ordinary:return _decision(true,"本机已开启普通操作确认。","ordinary_opt_in")
	if amount>0 and amount>=int(p.thresholds[currency]):
		return _decision(true,"本次%d%s，已达到本机确认门槛%d%s。"%[amount,CURRENCIES[currency],int(p.thresholds[currency]),CURRENCIES[currency]],"high_price")
	return _decision(false,"","ordinary")
