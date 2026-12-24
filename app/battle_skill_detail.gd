extends RefCounted
## Display-only facts from the already captured battle snapshot/action listing.
## No sim, target selection, cast, source-file read, or payment from hover.
const Card=preload("res://app/slot_detail_card.gd")
const TARGETS={"enemy":"在场敌方","ally":"在场友方","allies":"在场友方（可多名）","self":"自身","ground":"合法空地格","dead_ally":"已倒下的合法友方"}
const MODES={
	"source_agree":"原表与说明一致","actual_5670":"5670原表口径",
	"client_status":"客户端状态表","client_5670":"5670客户端",
	"historical_guide":"历史官网口径","current_explain":"当前原技能说明",
	"guide_explain":"宝典／原说明口径","official_direct":"官网直击口径",
	"strict":"严格来源","original_grade":"原本阶门槛",
	"first_ascension_local":"本机明确提前至初飞"
}
static func _uint(v)->bool:
	return (v is int or v is float) and is_finite(float(v)) and v>=0 and v<=1e9 and floor(float(v))==float(v)
static func _number(v)->String:return str(int(v)) if _uint(v) else "未列"
static func _balance(unit:Dictionary,key:String,cap:String)->String:
	if not _uint(unit.get(key)):return "未列"
	var current=_number(unit[key]);return current+"/"+_number(unit[cap]) if _uint(unit.get(cap)) else current
static func _row(label:String,value:String,tone:String="normal")->Dictionary:
	return {"label":label,"value":value,"tone":tone}
static func _actor(snap:Dictionary)->Dictionary:
	for u in snap.get("units",[]):
		if u is Dictionary and str(u.get("id",""))==str(snap.get("actor","")):return u
	return {}
static func _mode(v)->String:
	var t=Card.safe_text(v,60)
	return str(MODES.get(t,t)) if t!="" else "未列独立版本标记"
static func payload(action:Dictionary,snap:Dictionary,detail:Dictionary={},icon:Texture2D=null,keys:Array=[],extra:String="")->Dictionary:
	if action.is_empty():return {}
	var u=_actor(snap);var is_spell=str(action.get("id","")).is_valid_int();var rows:Array=[]
	var rank="未列实际阶"
	if _uint(action.get("rank")) and int(action.rank)>0:rank=str(int(action.rank))+" 阶"
	elif not is_spell:rank="基础指令"
	var who=Card.safe_text(u.get("name",""),80)
	rows.append(_row("行动者",who if who!="" else "未列当前行动者"))
	var cost=_number(action.get("cost"));var mp=_balance(u,"mp","max_mp")
	rows.append(_row("法力",cost+" 消耗 · 当前 "+mp,"warn" if _uint(action.get("cost")) and _uint(u.get("mp")) and int(u.mp)<int(action.cost) else "normal"))
	var hp=_balance(u,"hp","max_hp")
	var hp_cost=detail.get("hp_cost")
	if _uint(hp_cost):
		var basis=str(action.get("life_basis","current"))
		var basis_text="（最大生命）" if basis=="maximum" else "（当前生命）" if basis=="current" else ""
		rows.append(_row("生命",_number(hp_cost)+" 消耗"+basis_text+" · 当前 "+hp,"warn" if _uint(u.get("hp")) and int(u.hp)<=int(hp_cost) else "normal"))
	elif _uint(u.get("hp")):rows.append(_row("生命","当前 "+hp,"muted"))
	var gp=_balance(u,"god_power","max_god_power")
	if _uint(action.get("gp_cost")):
		rows.append(_row("神力",_number(action.gp_cost)+" 消耗 · 当前 "+gp,"warn" if _uint(u.get("god_power")) and int(u.god_power)<int(action.gp_cost) else "normal"))
	elif gp!="未列" or bool(action.get("learned_immortal",false)):
		rows.append(_row("神力","额外消耗未列 · 当前 "+gp,"muted"))
	var kind=str(action.get("target_kind",""));var target=str(TARGETS.get(kind,"未列目标类别"))
	if _uint(action.get("targets")) and int(action.targets)>0:target+=" · 上限 "+_number(action.targets)
	rows.append(_row("目标",target))
	if action.has("source_mode") or action.has("gate_mode"):
		var mode=_mode(action.get("source_mode",""))
		if action.has("gate_mode"):mode+=" / "+_mode(action.gate_mode)
		rows.append(_row("口径",mode,"muted"))
	elif is_spell:
		rows.append(_row("口径","当前招式说明（原表／本机）；未列独立版本标记","muted"))
	var enabled=action.get("enabled",false)==true
	var description=Card.safe_text(action.get("description",""))
	var reason=Card.safe_text(detail.get("reason",""),500)
	if not enabled and reason=="":reason="当前不可用；请按实际目标和状态确认。"
	var short_keys=PackedStringArray()
	for k in keys:
		if str(k) in ["F1","F2","F3","F4","F5","F6","F7","F8"]:short_keys.append(str(k))
	var hint=""
	if not short_keys.is_empty():hint="快捷位 "+"/".join(short_keys)+" · 只选招，仍须点目标"
	elif is_spell:hint="左键选择；按实际合法目标或列表明确施放。"
	if extra!="":description=Card.safe_text(extra,500)+("\n"+description if description!="" else "")
	return {"title":Card.safe_text(action.get("name","招式"),120),"subtitle":rank+(" · 当前可选" if enabled else " · 当前不可用"),"icon":icon,"rows":rows,"description":description,"reason":reason,"right_hint":hint}
static func as_text(p:Dictionary)->String:
	var a=PackedStringArray()
	for field in ["title","subtitle"]:
		var line=Card.safe_text(p.get(field,""),200)
		if line!="":a.append(line)
	for row in p.get("rows",[]):
		if row is Dictionary:a.append(Card.safe_text(row.get("label",""),100)+"："+Card.safe_text(row.get("value",""),300))
	for field in ["description","reason","right_hint"]:
		var line=Card.safe_text(p.get(field,""))
		if line!="":a.append(line)
	return "\n".join(a)
