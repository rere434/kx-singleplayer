extends RefCounted
## Original action/key and learned-skill cards. Payloads are derived at panel
## refresh from actual rows and receipts, never from hover or from a guessed ID.
const Card=preload("res://app/slot_detail_card.gd")
const Combat=preload("res://app/battle_skill_detail.gd")
static func fact(k:String,v)->Dictionary:return {"label":k,"value":Card.safe_text(v,180)}
static func emote(row:Dictionary,proof:Dictionary={},icon:Texture2D=null)->Dictionary:
	var rows=[fact("原动作码",str(row.get("code","未列")))]
	if proof.get("ok",false):
		rows.append(fact("原帧",str(proof.get("frames","未列"))))
		rows.append(fact("体型",str(proof.get("body","未列"))))
		rows.append(fact("持械组",str(proof.get("group","未列"))))
	var why=str(proof.get("why",""))
	var desc="场外人物动作。实际点击或按键仍核对当前身体、持械组与原动作；不会造成战斗伤害或发送聊天。"
	return {"title":str(row.get("label","未核动作")),"subtitle":"场外原动作"+(" · 打开时已核" if proof.get("ok",false) else ""),"icon":icon,"rows":rows,"description":desc,"reason":why if why!="" else ("原动作表未列此项。" if row.is_empty() else "")}
static func skill(row:Dictionary,ref:Dictionary,rank,icon:Texture2D=null)->Dictionary:
	var facts=[fact("源法术",str(ref.get("id","未列")))]
	var title=str(row.get("name",ref.get("id","未核法术")))
	if row.is_empty():return {"title":title,"subtitle":"战斗快捷位 · 未核已学行","rows":facts,"reason":"当前未核实原门派已学法术，按键不调用其他技能。"}
	if Combat._uint(rank):facts.append(fact("已学阶",str(int(rank))))
	if Combat._uint(row.get("cost")):facts.append(fact("原/本机法力费",str(int(row.cost))))
	if Combat._uint(row.get("gp_cost")):facts.append(fact("原/本机神力费",str(int(row.gp_cost))))
	var kind=str(row.get("target_kind",""));var aim=str(Combat.TARGETS.get(kind,"未列目标类别"))
	if Combat._uint(row.get("targets")) and int(row.targets)>0:aim+=" · 上限 "+str(int(row.targets))
	facts.append(fact("目标",aim))
	if row.has("source_mode"):facts.append(fact("口径",Combat._mode(row.source_mode)))
	return {"title":title,"subtitle":"本人已学战斗法术（不是场外动作）","icon":icon,"rows":facts,"description":str(row.get("description","")),"right_hint":"F键只选择招式；仍需本人真实可行动、资源和明确合法目标。"}
static func pet(ref:Dictionary,proof:Dictionary={},name_:String="")->Dictionary:
	var rows=[]
	for p in [["名册个体","id"],["原物种","species"],["个体UID","uid"],["绑定时位置","seat"]]:
		if ref.has(p[1]):rows.append(fact(p[0],str(ref[p[1]])))
	return {"title":str(proof.get("name",name_ if name_!="" else "遛宠")),"subtitle":"场外同行／收回同一只幻兽","rows":rows,"description":"按键时仍核对出生UID、原物种、随身归属、位置与当前同行个体；不更换同名宠，不动出征阵容。","reason":str(proof.get("why",""))}
static func slot_title(slot:int,p:Dictionary,mouse_action:String)->Dictionary:
	var d=p.duplicate(true);d.title="F%d · %s"%[slot,str(p.get("title","快捷位"))]
	if mouse_action!="":d.description="鼠标按钮："+mouse_action+"。\n"+str(d.get("description",""))
	return d
