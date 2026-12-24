extends RefCounted
## Build a snapshot only when the bag is painted. Hover itself uses the shared
## immutable view/card; no quote, source reads, stat application or save.
const A=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Add=preload("res://game/addition_smith.gd")
const Socket=preload("res://game/socket_smith.gd")
const STAT={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}
static func fact(name:String,v,tone:="normal")->Dictionary:return {"label":name,"value":str(v),"tone":tone}
static func row_for(page,id:String)->Dictionary:
	var b=page.growth.book
	var q=b.quality_source
	if q!=null and q.supports(id):return q.entry(id)
	if b.catalog.items.has(id):return b.catalog.items[id]
	if b.armor.rows.has(id):return b.armor.rows[id]
	return page.iron.entries.get(id,{})
static func base_name(page,id:String)->String:
	var row=row_for(page,id);return str(row.get("szName",row.get("name","物品 "+id)))
static func statline(page,id:String,row:Dictionary)->String:
	var b=page.growth.book;var q=b.quality_source
	if q!=null and q.supports(id):return q.statline(id)
	if b.catalog.items.has(id):return Gear.statline(row)
	if b.armor.rows.has(id):return b.armor.display(id)
	if page.iron.entries.has(id) and row.has("pct") and (row.has("flat") or row.has("fixed")):return "攻击 +%d%% / +%d"%[int(row.pct),int(row.get("flat",row.get("fixed",0)))]
	return ""
static func tooltip(page,id:String,nm:String,icon,quantity:int,extra:Dictionary={},secondary:=false,worn:=false)->Dictionary:
	var p=page.profile;var rows=[fact("持有",quantity),fact("原货号",id,"muted")];var row=row_for(page,id)
	var desc="";var reason="";var hint="左键查看；原用途未接入的物品不会消费。"
	var mark=extra if secondary else A.record(p,id)
	if not row.is_empty() and (page.growth.book.catalog.items.has(id) or page.growth.book.armor.rows.has(id) or page.iron.entries.has(id) or page.growth.book.quality_source.supports(id)):
		if row.has("quality_rank"):rows.append(fact("原品级",row.quality_rank))
		var level=int(row.get("usRequiredLevel",row.get("req",row.get("level",0))))
		if level>0:
			rows.append(fact("所需等级","Lv."+str(level)))
			if int(p.get("level",0))<level:reason="尚未达到穿戴等级。"
		var st=statline(page,id,row)
		if st!="":rows.append(fact("原属性",st,"good"))
		var cap=A.wear_cap(row)
		if cap>0:
			var lost=int(mark.get("wear",0));var remaining=maxi(0,cap-lost)
			rows.append(fact("耐久","%.1f/%.1f"%[remaining/10.,cap/10.],"warn" if remaining*5<=cap else "normal"))
			if remaining==0:reason="耐久为0；需特修，无法佩戴。"
		if not mark.is_empty():
			rows.append(fact("独立实物","#"+str(int(mark.get("uid",0)))))
			if int(mark.get("rank",0))>0 or int(mark.get("points",0))>0:
				rows.append(fact("追加","+%d · 当前%d点"%[int(mark.get("rank",0)),int(mark.get("points",0))],"good"))
				var src=page.growth.book.addition_source
				var bonus=src.row(id).get("bonus",{}).get(str(int(mark.get("rank",0))),[]) if src!=null else []
				if bonus.size()==2:
					var key=str(src.row(id).get("stat",""))
					if key=="":key="spd" if row.get("paired_secondary","")=="spd" else ""
					if STAT.has(key):rows.append(fact("原追加属性","%s +%d%% / +%d"%[STAT[key],bonus[0],bonus[1]]))
				elif bonus.size()==6:
					var vals=[]
					for i in 3:
						if bonus[i]!=0 or bonus[i+3]!=0:vals.append("%s +%d%% / +%d"%[["生命","法力","攻击"][i],bonus[i],bonus[i+3]])
					if not vals.is_empty():rows.append(fact("原追加属性","；".join(vals)))
			if mark.has("socket"):
				rows.append(fact("孔位","%d孔"%int(mark.socket.get("holes",0))))
				var gems=[]
				for g in A.socket_gems(mark):
					var spec=page.growth.book.socket_source.gem_catalog.get(g,{})
					gems.append(A.gem_name(g)+("："+Socket.effect_text(spec) if not spec.is_empty() else "（原效果待核）"))
				rows.append(fact("镶嵌","；".join(gems) if not gems.is_empty() else "空孔"))
			if mark.has("refine"):rows.append(fact("精炼","%d阶 · %s +%d"%[int(mark.refine.rank),STAT.get(mark.refine.stat,"原属性"),int(mark.refine.value)]))
			if mark.has("dragon"):rows.append(fact("龙魂",str(int(mark.dragon.rank))+"阶"))
			if mark.has("soul"):
				var attrs=[]
				for v in mark.soul.get("attrs",[]):attrs.append(STAT.get(v.stat,"原属性")+" +"+str(int(v.value)))
				rows.append(fact("附灵","；".join(attrs)))
			if mark.has("binding"):rows.append(fact("绑定","待解除" if int(mark.binding.get("release_at",0))>0 else "已绑定","warn"))
			if mark.has("seal"):rows.append(fact("封印",str(mark.seal.get("pet",{}).get("name","已封印个体"))))
			if quantity>1 and not secondary:desc="同ID还有其他普通件；独立标记只作用于 #"+str(int(mark.get("uid",0)))+"。"
		hint="右键打开该副槽的独立实物选择" if secondary else ("右键卸下此槽的实物" if worn else "右键佩戴当前背包物；左键查看")
		if not secondary and not worn and not (page.growth.book.catalog.items.has(id) or (page.growth.book.armor.rows.has(id) and row.get("reason","")=="" ) or page.iron.members.has(id)):
			reason="原属性可查，当前未核实际穿戴用途。";hint="只查看，不自行穿戴。"
	elif A.pack_rank(id)>0:
		var grade=A.pack_rank(id);var src=page.growth.book.addition_source
		rows.append(fact("材料等级","+"+str(grade)));var inv=A.inspect(p)
		rows.append(fact("已核分级礼包",A.material_quantity(inv,"packs",grade)))
		if not A.valid_material(p,inv):reason="原分级材料凭据异常，不能使用。"
		if src!=null and src.material_tiers.has(str(grade)):rows.append(fact("单机每石进度",Add.points_for(page.bag_addition_policy,src,grade)))
		desc="打开原礼包得一枚对应等级补天石，不直接改变装备；追加预览后才消耗。"
		hint="右键直达装备追加（选择正确等级）"
	elif id==A.STONE:
		var inv=A.inspect(p);var parts=[]
		for grade in range(1,12):
			var n=A.material_quantity(inv,"stones",grade)
			if n>0:parts.append("+%d ×%d"%[grade,n])
		rows.append(fact("独立等级凭据","；".join(parts) if not parts.is_empty() else "待核"))
		if not A.valid_material(p,inv):reason="原分级材料凭据异常，不能使用。"
		desc="各等级同一原ID但真实分级，不把低级石当高级石消费。"
		hint="右键直达装备追加（多等级仍需明确选择）"
	elif id==A.REFINE_STONE:
		desc="原千锤百炼精炼材料；结果可能失败，确认实际装备后才使用。";hint="右键前往精炼"
	elif id in [A.DRILL,A.DRILL2]:
		desc="原开孔材料；开孔前仍需确认。";hint="右键前往开孔"
	elif A.gem_id(id):
		var spec=page.growth.book.socket_source.gem_catalog.get(id,{})
		if not spec.is_empty():rows.append(fact("原效果",Socket.effect_text(spec),"good"))
		else:reason="原宝石效果尚未完整核验。"
		desc="原宝石；可按已有镶嵌或合成流程核对，背包不自动决定装备位或消耗。";hint="从开孔镶嵌 / 宝石合成进入"
	elif A.dragon_rank(id)>0:
		rows.append(fact("原龙魂等级",A.dragon_rank(id)));desc="只能通过已核装备龙魂槽处理；不与普通宝石混用。"
	elif id in [A.BLOOD,A.BLOOD3,A.BLOOD10]:
		desc="血脂石及原对应礼包：按实际原开孔、附灵或易灵君兑换窗口的各自用途，不自动消费。"
	elif id in [A.SOUL_BASIC,"8003003","8003013",A.GOLD_ORE]:
		desc={A.SOUL_BASIC:"斑斓石：原普通锻造或已核附灵材料。","8003003":"强化斑斓石：已核等级锻造材料。","8003013":"白碧石：已核品质改良及原存在的独立用途。",A.GOLD_ORE:"10品金矿：已核特修材料。"}[id]
	elif page.medicine_rows.has(id):
		var r=page.medicine_rows[id];var n=int(r.get("amount",0));desc="战斗药品："+("恢复生命 " if r.get("stat")=="hp" else ("恢复法力 " if r.get("stat")=="mp" else "原效果 ")) +str(n)+"；通过实际战斗道具栏使用。";hint="战斗中选择道具"
	elif page.vital_rows.has(id):
		var r=page.vital_rows[id];desc=STAT.get(r.stat,"属性")+" "+page.Vital.amount_text(r.stat,r.amount)+"（临时）";hint="右键选择实际本人/元婴/幻兽使用"
	elif page.PetBook.S.REF.has(id):
		desc="原兽诀；选择已有的真实幻兽学习，符合条件才消耗。";hint="右键直达选择幻兽"
	elif id in page.Pact.NAMES:
		desc="真实血契/解除物品，不改变幻兽属性；只对选择的独立个体生效。";hint="右键进入个体选择，确认后才消耗"
	elif page.binding_rows.has(id):
		desc="原装备绑定或解绑物品。";hint="右键进入原装备绑定窗口，确认后才消耗"
	elif id==page.Purse.ID:
		desc="原梦幻黄金袋：原始面值500万两；已有本机购买凭据才可兑换。";hint="右键查看实际到账并确认"
	elif page.EggPacks.is_pack(id) or (nm.ends_with("蛋") and nm!="物品 "+id):
		desc="原已拥有的蛋/礼包，通过既有开包或孵化流程办理。";hint="右键进入本机真实孵化或开包"
	elif page.Permanent.FACTS.has(id):
		desc="永久自由属性点道具，符合身体与原次数限制才消费。";hint="右键选择合法身体并确认"
	elif page.ExperienceDraught.FACTS.has(id):
		desc="本机仅使用已核的经验丹策略；按真实身体作用。";hint="右键选择拥有者"
	elif id in page.Scroll.IDS:
		desc="原回城卷；核验目的地图和实际落点后才消费。";hint="右键进入实际地图核验"
	elif id in page.DoublePotion.IDS or page.Practice.FACTS.has(id) or id==page.Incense.ID:
		desc="已有原用途受本机时长与条件限制，不能靠重复右键绕开。";hint="右键进入真实使用入口"
	elif page.raw_facts.has(id):
		var r=page.raw_facts[id]
		if r.has("quality"):rows.append(fact("原品质",r.quality))
		if r.has("req"):rows.append(fact("职业等级需求",r.req))
		desc="通过现有生产、仓库或材料用途处理，当前背包右键不自行消耗。"
	return {"title":nm,"icon":icon,"rows":rows,"description":desc,"reason":reason,"right_hint":hint}
