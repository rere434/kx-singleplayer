extends RefCounted
## Read-only preview of options an actual existing body already has. The
## preference dialog cannot tell whether a future turn can afford or target a
## skill. Actual dynamic validation remains in the existing Orders.selected.
const Combat=preload("res://app/battle_skill_detail.gd")
static func fact(label:String,value:String,tone:String="normal")->Dictionary:return {"label":label,"value":value,"tone":tone}
static func subject(u:Dictionary)->Dictionary:
	if u.is_empty():return {"title":"没有本场实际单位","reason":"选择器未列此类角色；不借其他身体。"}
	var frames=[fact("席位",str(u.get("id","未列"))),fact("原身体",str(u.get("source_appearance","未列")))]
	for pair in [["生命","hp","max_hp"],["法力","mp","max_mp"],["神力","god_power","max_god_power"]]:
		var n=Combat._balance(u,pair[1],pair[2])
		if n!="未列":frames.append(fact(pair[0],n))
	if str(u.get("source_pet_id",""))!="":frames.append(fact("在册个体",str(u.source_pet_id)))
	if str(u.get("assist_uid",""))!="":frames.append(fact("实际UID",str(u.assist_uid),"muted"))
	elif str(u.get("id","")).begins_with("pet"):frames.append(fact("实际UID","未列；不猜测其他个体","muted"))
	var down=Combat._uint(u.get("hp")) and int(u.hp)==0
	return {"title":str(u.get("name","本场单位")),"subtitle":"自动指令配置对象 · 读取时状态","rows":frames,"reason":"当前已倒下；预设不保证未来出手。" if down else "","description":"仅本场实际身份；换宠／元婴后不会把这一份预设当成另一个身体的指令。"}
static func skill(row:Dictionary,id:String,u:Dictionary,icon:Texture2D=null)->Dictionary:
	if row.is_empty():return {"title":"未核招式","reason":"没有该实际候选来源。"}
	var facts=[fact("配置对象",str(u.get("name","本场单位"))),fact("招式ID",id)]
	if Combat._uint(row.get("rank")) and int(row.rank)>0:facts.append(fact("来源阶",str(int(row.rank))))
	else:facts.append(fact("来源阶","未列实际阶","muted"))
	facts.append(fact("列示法力费",Combat._number(row.get("cost"))))
	if Combat._uint(row.get("gp_cost")):facts.append(fact("列示神力费",Combat._number(row.gp_cost)))
	var kind=str(row.get("target_kind",""));var target=str(Combat.TARGETS.get(kind,"未列合法目标类别"))
	if Combat._uint(row.get("targets")) and int(row.targets)>0:target+=" · 上限 "+str(int(row.targets))
	facts.append(fact("目标",target))
	if row.has("source_mode"):facts.append(fact("口径",Combat._mode(row.source_mode),"muted"))
	var passive=bool(row.get("passive",false)) or bool(row.get("world_passive",false)) or kind=="passive"
	var caution="当前源行标记被动／场外，不能据此认作实际主动自动施法。" if passive else ""
	return {"title":str(row.get("name",id)),"subtitle":"本身体已有招式行 · 预设非施放","icon":icon,"rows":facts,"description":str(row.get("description","")),"reason":caution,"right_hint":"费用、目标和资格在实际行动时重新核对；原自动规则不可用则按既有回落处理。"}
