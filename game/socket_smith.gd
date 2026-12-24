extends RefCounted
const Src=preload("res://game/socket_source.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/socket_policy.json"
const LOCAL="user://equipment_socket.local.json"
var facts=Src.new()
var policy={}
var fee_source=preload("res://game/gem_operation_terms.gd").new()
var pending={}
var bound:Dictionary={}
var serial=0
static func settings()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE));if not a is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text());if not patch is Dictionary:return {}
		for k in patch:
			if k not in a:return {}
			a[k]=patch[k]
	if not a.get("enabled") is bool or not a.get("allow_direct_high_tiers") is bool or not State.number(a.get("fusion_silver"),0,1000000) or not State.number(a.get("experience_cap"),1,160) or a.get("experience_rounding") not in ["floor","nearest","ceil"] or not State.number(a.get("reduction_cap"),1,80) or a.get("reduction_stack") not in ["sum_percent","multiply_remaining"]:return {}
	if not a.get("allow_gem_removal") is bool or a.get("inlay_fee_mode") not in ["local","original"] or not State.number(a.get("inlay_silver"),0,1000000) or not State.number(a.get("gem_removal_silver"),0,1000000):return {}
	for k in ["drill_silver","gem_silver","drill2_silver","mid_silver","high_silver","replace_silver","blood_pack3_silver","blood_pack10_silver"]:
		if not State.number(a.get(k),1,1000000):return {}
	return a
static func no(msg:String,code:String="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
func setup(root:String,proof=null)->bool:
	policy=settings();cancel();fee_source.load_local(root)
	if proof!=null and proof.root==root and proof.current():facts=proof;return true
	facts=Src.new();return facts.load_local(root)
func cancel():
	pending={};bound={}
func material_price(id:String)->int:
	if id==State.DRILL:return int(policy.get("drill_silver",0))
	if id==State.DRILL2:return int(policy.get("drill2_silver",0))
	if id==State.BLOOD3:return int(policy.get("blood_pack3_silver",0))
	if id==State.BLOOD10:return int(policy.get("blood_pack10_silver",0))
	var rank=int(facts.gem_catalog.get(id,{}).get("rank",0))
	return int(policy.get(["","gem_silver","mid_silver","high_silver"][rank],0)) if rank in [1,2,3] else 0
func preview(p:Dictionary,op:String,id:String="",gem:String="",hole:int=1)->Dictionary:
	if not facts.current() or policy.is_empty() or policy!=settings() or not policy.enabled:return no("原开孔/宝石或本机配置未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not State.number(p.get("level"),1,100000):return no("须正式有效角色。","profile")
	var a=State.inspect(p)
	if not State.valid_socket_material(p,a):return no("原有孔/标记或材料来源账本无效，未自动修改库存。","stock")
	var supply=State.socket_supply(a);var piece={};var msg="";var cost=0;var material="";var old_gem="";var consume=1;var produce=0;var result_item=""
	if gem=="" and op in ["fuse","buy_fusion_input"]:return no("先明确选择一族和输入品质。","gem")
	if gem=="":gem=State.MANA_GEM
	if op in ["buy_drill","buy_drill2","buy_gem","buy_blood3","buy_blood10"]:
		material={"buy_drill":State.DRILL,"buy_drill2":State.DRILL2,"buy_gem":gem,"buy_blood3":State.BLOOD3,"buy_blood10":State.BLOOD10}[op]
		if op=="buy_gem" and not State.gem_id(gem):return no("请选择实际宝石。","gem")
		if op=="buy_gem" and int(facts.gem_catalog.get(gem,{}).get("rank",0))>1 and not policy.allow_direct_high_tiers:return no("本机中高级宝石直购关闭；仍可真实融合。","policy")
		if not facts.material_current(material):return no("没有该材料已核原效果，不能购买。","source")
		cost=material_price(material)
		if cost<1 or int(p.gold)<cost or State.socket_quantity(supply,material)>=999999:return no("采购银两不足或已满。","funds")
		msg="消耗%d本机银两，购得一件%s；不是原灵石价格。"%[cost,facts.materials[material].name]
	elif op in ["fuse","buy_fusion_input"]:
		var recipe=facts.fusion_recipe(gem)
		if recipe.is_empty():return no("仅开放同种已核实战的初级或中级宝石融合；高级、不同族、材料或未接用途不转换。","gem")
		for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
			if p.has(k):
				var v=p[k]
				if not ((v is Dictionary or v is Array) and v.is_empty()):return no("未知绑定/锁定，不消费宝石。","lock")
		material=recipe.input;result_item=recipe.output
		var owned=State.socket_quantity(supply,material)
		if op=="fuse":
			consume=int(recipe.quantity);produce=1;cost=int(policy.fusion_silver)
			if owned<consume or State.socket_quantity(supply,result_item)>=999999:return no("需背包内%d颗同类同品原石，已持%d颗；镶嵌的宝石不计入材料。"%[consume,owned],"stock")
			if int(p.gold)<cost:return no("本机融合工费不足。","funds")
			msg="将%d枚%s融合成1枚%s，扣%d本机银两，其他宝石、孔、装备状态不变。"%[consume,State.gem_name(material),State.gem_name(result_item),cost]
		else:
			# Convenience only: exactly the missing quantity of the already legitimate local retail material.
			if int(recipe.rank)>1 and not policy.allow_direct_high_tiers:return no("已关闭本机中高级直购，请从初级实际融合。","policy")
			produce=maxi(0,int(recipe.quantity)-owned);consume=0;cost=produce*material_price(material)
			if produce<1:return no("已备齐本次所需，不重复补购。","stock")
			if cost<1 or int(p.gold)<cost:return no("补购缺少的%d颗需要%d本机银两。"%[produce,cost],"funds")
			msg="仅本机补购%d枚%s，扣%d银；补购不自动融合。"%[produce,State.gem_name(material),cost]
	elif op in ["open_blood3","open_blood10"]:
		material=State.BLOOD3 if op=="open_blood3" else State.BLOOD10
		if not facts.material_current(material) or not facts.material_current(State.BLOOD) or State.socket_quantity(supply,material)<1:return no("需实际持有相应已核原血脂石礼包。","stock")
		produce=int(facts.materials[material].quantity)
		if State.socket_quantity(supply,State.BLOOD)>999999-produce:return no("血脂石库存过满。","stock")
		msg="消耗一个%s，按原说明获得%d枚血脂石。"%[facts.materials[material].name,produce]
	elif op in ["open","open2","inlay","replace","remove_gem","open_weapon","open_weapon2"]:
		if not facts.has(id) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(facts.row(id).level):return no("需要实际持有、可佩戴且来源核实原零孔的饰品、防具或本人主手武器。","item")
		var role_issue=facts.role_issue(p,id)
		if role_issue!="":return no(role_issue,"role")
		if not State.usable(p,id,facts.row(id)):return no("装备耐久已耗尽，先完成特修。","durability")
		var weapon=facts.weapon_id(id)
		if weapon and not facts.weapon_source.equipped(p,id):return no("武器必须是本人当前已核实主手；副手尚未接入。","weapon")
		if (weapon and op in ["open","open2"]) or (not weapon and op in ["open_weapon","open_weapon2"]):return no("原武器开孔须血脂石，非武器才使用开天宝锥/辟地宝钻。","route")
		for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
			if p.has(k):
				var v=p[k]
				if not ((v is Dictionary or v is Array) and v.is_empty()):return no("未知绑定/锁定，不能消耗材料。","lock")
		piece=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0}).duplicate(true)
		if not facts.piece_ok(id,piece):return no("原孔与原宝石不符，不自动改动。","source")
		if op=="open":
			material=State.DRILL
			if piece.has("socket") or State.socket_quantity(supply,material)<1 or (not a.pieces.has(id) and a.next>=1000000000):return no("只能开启该个体的第一个孔，须已持有开天宝锥。","hole")
			piece.socket={"holes":1,"spirit":facts.materials[material].spirit,"gem":""}
			if piece.has("nimbus"):piece.nimbus.points=mini(18000,int(piece.nimbus.points)+6000)
			msg="开天宝锥消耗一枚，给标记件#%d开启第一个孔，记原说明6000灵气；额外灵气属性未接。"%piece.uid
		elif op=="open2":
			material=State.DRILL2
			if not facts.materials.has(material) or not piece.has("socket") or int(piece.socket.holes)!=1 or State.socket_quantity(supply,material)<1:return no("须有原首孔，真实持有辟地宝钻；不跳孔。","hole")
			piece.socket.holes=2;piece.socket.spirit=int(piece.socket.spirit)+int(facts.materials[material].spirit);piece.socket.gem2=""
			if piece.has("nimbus"):piece.nimbus.points=18000
			msg="消耗一枚辟地宝钻，标记件#%d开启第2孔，额外18000灵气（合计24000）；已镶宝石不变。"%piece.uid
		elif op in ["open_weapon","open_weapon2"]:
			material=State.BLOOD;consume=3 if op=="open_weapon" else 10
			if not facts.material_current(material) or State.socket_quantity(supply,material)<consume:return no("武器需原血脂石%d枚。"%consume,"blood")
			if op=="open_weapon":
				if piece.has("socket") or (not a.pieces.has(id) and a.next>=1000000000):return no("已开启首孔或个体账本已满。","hole")
				piece.socket={"holes":1,"spirit":0,"gem":"","method":"weapon_blood"}
			else:
				if not piece.has("socket") or int(piece.socket.holes)!=1:return no("必须先有武器首孔；每件仅两孔。","hole")
				piece.socket.holes=2;piece.socket.gem2=""
			msg="玲珑巧手仙：主手%s # %d消耗%d枚真实血脂石开启第%d孔。原每孔+1战斗力（记录，未推算原倍率）。"%[facts.row(id).name,piece.uid,consume,int(piece.socket.holes)]
		elif op=="remove_gem":
			if not policy.allow_gem_removal or not fee_source.current():return no("原拆除明文不可核，或本机已关闭拆石。","source")
			if not a.pieces.has(id) or not piece.has("socket") or hole not in [1,2] or int(piece.socket.holes)<hole:return no("请选择实物已开的孔。","hole")
			var key="gem" if hole==1 else "gem2";old_gem=str(piece.socket.get(key,""))
			if not State.gem_id(old_gem) or not facts.compatible(id,old_gem) or not facts.material_current(old_gem):return no("此孔为空，或原宝石/部位无法核对。","gem")
			cost=int(policy.gem_removal_silver)
			if int(p.gold)<cost:return no("本机拆石费不足。","funds")
			material=old_gem;consume=0;piece.socket[key]=""
			msg="确定从%s #%d 的第%d孔永久拆毁「%s」？石不会返还，孔和另一颗石保留。本机工费%d银（原拆费未知）。"%[facts.row(id).name,piece.uid,hole,State.gem_name(old_gem),cost]
		else:
			if not piece.has("socket") or hole not in [1,2] or int(piece.socket.holes)<hole:return no("必须先真实开启所选孔。","hole")
			if not facts.compatible(id,gem):return no("该宝石未核实实战作用或原部位不匹配。","gem")
			material=gem
			var key="gem" if hole==1 else "gem2";old_gem=piece.socket[key]
			var spec=facts.gem_catalog[gem]
			if op=="inlay" and old_gem!="":return no("所选孔已有宝石，请明确替换；不能重复镶嵌。","full")
			if op=="inlay":
				if policy.inlay_fee_mode=="original" and not fee_source.current():return no("普通镶嵌原手续费未通过本地来源核对。","source")
				cost=fee_source.FEE if policy.inlay_fee_mode=="original" else int(policy.inlay_silver)
				if int(p.gold)<cost:return no("普通镶嵌工费需%d银，余额不足。"%cost,"funds")
			if op=="replace":
				if old_gem=="" or old_gem==gem or not facts.gem_catalog.has(old_gem):return no("请选择原有宝石且不同的新宝石。","replace")
				if int(spec.rank)<int(facts.gem_catalog[old_gem].rank):return no("原规则仅同品质或更高品质宝石可替换。","grade")
				cost=int(policy.replace_silver)
				if int(p.gold)<cost:return no("替换银费不足。","funds")
			if State.socket_quantity(supply,material)<1:return no("需要该宝石实物及本机采购凭据。","gem")
			piece.socket[key]=gem
			var description=effect_text(spec)
			msg=("替换标记件#%d第%d孔：销毁原%s（不返还），消耗新%s及%d单机银两，%s。"%[piece.uid,hole,State.gem_name(old_gem),spec.name,cost,description] if op=="replace" else "消耗一颗%s，填入标记件#%d第%d孔，%s。"%[spec.name,piece.uid,hole,description])
			if op=="inlay":msg+=" 该次实扣%d本机银。%s"%[cost,"原普通镶嵌1万金币；按原金额。" if policy.inlay_fee_mode=="original" else "本机配置，非原收费。"]
	else:return no("不提供关闭原孔或取回宝石。","route")
	var out={"ok":true,"op":op,"id":id,"gem":gem,"hole":hole,"piece":piece,"cost":cost,"material":material,"consume":consume,"produce":produce,"message":msg}
	if result_item!="":out.result_item=result_item
	return out
static func reduction_pct(parts:Array,policy_:Dictionary)->float:
	if policy_.is_empty():return 0.
	var value=0.;var remaining=1.
	for n in parts:
		value+=float(n);remaining*=1.-float(n)*.01
	if policy_.reduction_stack=="multiply_remaining":value=100.*(1.-remaining)
	return clampf(value,0.,float(policy_.reduction_cap))
static func effect_text(spec:Dictionary)->String:
	var label={"mana":"法力上限 +%d","speed":"敏捷 +%d","reduction":"承受直接伤害 -%d%%","experience":"本人普通胜利分流后升级经验 +%d%%","power":"本人装备战力 +%d（不直接加伤害）","damage":"直接附加伤害 +%d","life":"生命上限 +%d"}.get(spec.get("kind"),"")
	if label=="":return ""
	return label%int(spec.value)+("，原高级另+1装备战力" if int(spec.rank)==3 else "")
func quote(p:Dictionary,op:String,id:String="",gem:String="",hole:int=1)->Dictionary:
	cancel();var r=preview(p,op,id,gem,hole)
	if not r.ok:return r
	serial+=1;bound=p;pending={"serial":serial,"snap":p.duplicate(true),"quote":r.duplicate(true)}
	r.token=serial;return r
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.serial!=token or not writer.is_valid():return no("原确认已失效。","stale")
	var q=pending.quote;var snap=pending.snap;cancel()
	if p!=snap or not facts.current(true) or (q.op in ["open","open2","inlay","replace","remove_gem","open_weapon","open_weapon2"] and not facts.item_current(q.id,true)) or not facts.material_current(q.material,true) or (q.op in ["fuse","buy_fusion_input"] and facts.fusion_recipe(q.material,true).get("output")!=q.result_item):return no("资料、角色或原确认已变化；未支付。","stale")
	if (q.op=="remove_gem" or (q.op=="inlay" and policy.inlay_fee_mode=="original")) and not fee_source.current(true):return no("原收费或拆石依据已变化，未落盘。","source")
	if q.op in ["open_weapon","open_weapon2","inlay","replace","remove_gem"] and facts.weapon_id(q.id) and not facts.weapon_source.equipped(p,q.id,true):return no("武器或本人主手原资料已改变，不消耗。","source")
	var fresh=preview(p,q.op,q.id,q.gem,q.hole)
	if not fresh.ok or fresh!=q:return no("条件已变化；请重新核对。","changed")
	var c=p.duplicate(true);var a=State.inspect(c).duplicate(true);var supply=State.socket_supply(a).duplicate(true)
	var quantity=State.socket_quantity(supply,q.material)
	if q.op in ["buy_drill","buy_drill2","buy_gem","buy_blood3","buy_blood10"]:quantity+=1
	elif q.op=="buy_fusion_input":quantity+=int(q.produce)
	else:
		quantity-=int(q.consume)
		if q.op=="fuse":
			var amount=State.socket_quantity(supply,q.result_item)+int(q.produce)
			State.supply_set(supply,q.result_item,amount);c.inventory[q.result_item]=amount
		elif q.op in ["open_blood3","open_blood10"]:
			var blood=State.socket_quantity(supply,State.BLOOD)+int(q.produce)
			State.supply_set(supply,State.BLOOD,blood);c.inventory[State.BLOOD]=blood
		else:
			if not a.pieces.has(q.id):a.next=int(a.next)+1
			a.pieces[q.id]=q.piece
	c.gold=int(c.gold)-q.cost
	# Removing a SOCKET stone is independent of loose stock, including absent optional supply ledgers.
	if q.op!="remove_gem":
		State.supply_set(supply,q.material,quantity);a[State.SUPPLY]=supply
		if quantity==0:c.inventory.erase(q.material)
		else:c.inventory[q.material]=quantity
	c[State.KEY]=a
	if not State.valid_socket_material(c,State.inspect(c)):return no("候选个体账本不合法，未消耗材料。","stock")
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("存档失败；材料、银两、孔和宝石保持原样。","disk")
	p.clear();p.merge(c,true);return {"ok":true,"code":q.op,"message":"已保存："+q.message}
