extends VBoxContainer
## Original local ledger text. Not a reconstruction of an unevidenced official trait-panel layout.
const LocalStar=preload("res://game/local_star_assessment.gd")
var _index;var _row={};var natural:Label;var more:Button;var details:Label;var _key=""
func _ui()->void:
	if is_instance_valid(natural):return
	natural=Label.new();natural.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;natural.add_theme_font_size_override("font_size",14);natural.add_theme_color_override("font_color",Color("#f7db9f"));add_child(natural)
	more=Button.new();more.text="查看特性、技能与内丹的区别";more.size_flags_horizontal=SIZE_SHRINK_BEGIN;add_child(more)
	details=Label.new();details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;details.add_theme_font_size_override("font_size",13);details.add_theme_color_override("font_color",Color("#dae4db"));details.hide();add_child(details);more.pressed.connect(func():
		details.visible=not details.visible;more.text="收起特性说明" if details.visible else "查看特性、技能与内丹的区别")
func update_pet(db,pet:Dictionary)->void:
	_ui();_index=db;_row=pet
	if db==null:hide();_key="";return
	var species=str(pet.get("type_id",""))
	if db.star_melee.nodes.has(species):
		show()
		var model=db.star_melee
		var n=LocalStar.effective(pet) if model.config.get("star_basis")=="effective_local" else LocalStar.base_star(pet)
		var row=model.at_star(species,n)
		if row.is_empty():
			natural.text="本宠原普通星级来源或本机开关未就绪。";more.hide();details.hide();_key="";return
		if _key!=species:details.hide();more.text="查看特性、技能与内丹的区别";_key=species
		more.show()
		natural.text="普通特性 · %d★（原存%d★）｜命中+%d%%"%[n,LocalStar.base_star(pet),row.accuracy]+(" · 追击%d%%"%row.counter if row.counter>0 else "")
		details.text="原档%d★ · 疾奔［%s］→ %s；嗅觉［%s］→ %s。普通特性按本机明示星级来源，不扣银、不赋星/飞升或内丹；实战须本宠合法出生、原身体及同UID。命中参与现有一次命中判定；追击仅真实近身普攻有损后一次概率，不和旧本机通用反击重复。原技能占位901不启用，实际本人401普通动作仅本机适配。"%[row.gate,row.trait_run,row.accuracy_id,row.trait_scent,row.counter_id]
		var environment=db.star_environment.description(species,row.gate)
		if environment!="":details.text+="\n"+environment
		if species=="401800" and n>=5:
			var bite=db.star_bite;var root=bite.root_for(n)
			var r=bite.admitted.get(root,{})
			details.text+="\n撕咬原普通星级主动："+ ("版本冲突锁定或原技能未核" if r.is_empty() else str(r.description))+"；实际当前个体的原身体、UID和星档仍须成立。"
		return
	if species=="200110" and not db.star_firecloud.nodes.is_empty():
		show();more.show()
		var model=db.star_firecloud
		var stars=LocalStar.effective(pet) if model.policy.get("star_basis")=="effective_local" else LocalStar.base_star(pet)
		if _key!=species:details.hide();more.text="查看特性、技能与内丹的区别";_key=species
		natural.text="普通特性 · %d★（原存%d★）"%[stars,LocalStar.base_star(pet)]
		var summary=model.description(stars)
		details.text=summary if summary!="" else "未达到手/人族星档或原来源未就绪。"
		details.text+="\n本人生命来源章、同UID和原身体须核实；主动神技与普通特性分别处理。降妖伏魔未证可用原鬼族实体，不借原怪或同名。"
		return
	if pet.get("origin","")!="local_native_starter":hide();_key="";return
	show();var id=str(pet.get("type_id",""));var ordinary=pet.get("total_stars");var stars=LocalStar.effective(pet)
	if not preload("res://game/role_creation.gd")._exact_int(stars,0,150):natural.text="本宠普通星级未核实；不启用原生特性。";more.hide();details.hide();_key="";return
	var v=db.view(id,int(stars));if v.is_empty():natural.text="本机没有能核对到此原生宠的普通星级特性表。";more.hide();details.hide();_key="";return
	if _key!=id:details.hide();more.text="查看特性、技能与内丹的区别";_key=id
	more.show();var name_list=[]
	for tr in v.current:name_list.append(tr.name)
	var active=db.implemented(id,int(stars));var line="无已接入特性"
	if active.has("hp"):line="实战：最大生命 +5%"
	if active.has("cover_id"):
		var g=db.guardian.values
		line="实战：忠心护主，本机分担%d%%，仅保护人物主将。"%int(g.share_percent) if not g.is_empty() and int(g.share_percent)>0 else "忠心护主本机已关闭，或配置无效。"
	if active.has("spd"):line="实战：敏捷 +%d%%，入场后决定行动先后。"%int(active.spd)
	if active.has("splash_id"):line="实战：普攻有40%%波及一个存活邻位（波及倍率本机设为%d%%）"%int(db.policy.splash_damage_percent)
	var rank="原生宠 · 原存普通 %d 星，已确认本机门槛 %d 星"%[int(ordinary),int(stars)] if int(stars)>int(ordinary) else "原生宠 · 普通 %d 星"%int(stars)
	natural.text="%s（当前 %d 星档）｜%s\n%s"%[rank,v.gate," / ".join(name_list),line]
	var ls=["当前档 · 原始特性 → 技能（没有标“实战”的仅供查对）"]
	for tr in v.current:
		var sks=[]
		for sk in tr.skills:
			var words=sk.name+" "+sk.id+"/"+str(sk.level)
			if sk.code in ["610302401","610202401","619908301","619905501","619905301","619915001","619908701","629908701"]:words+="："+sk.desc
			sks.append(words)
		ls.append("• "+tr.name+" ["+tr.trait_id+"]："+("本机无可核对的技能说明" if sks.is_empty() else "；".join(sks)))
	if v.next>=0:
		ls.append("下一档 · 普通 %d 星，完整来源列表："%v.next)
		for tr in v.upcoming:
			var sks=[]
			for sk in tr.skills:sks.append(sk.name)
			ls.append("• "+tr.name+"："+("无可核实技能" if sks.is_empty() else " / ".join(sks)))
	else:ls.append("本机表中没有下一档。")
	var ci:Dictionary=db.cores.get(id,{});var warn:Dictionary=db.conflicts.get(id,{})
	ls.append("内丹是另一套进阶，不按普通星级直接发技能。内丹1阶在官网要求20★、修为29500；需在独立「内丹修为」按真实个人记录领取并应用已核实被动。")
	ls.append("技能书所学、自带法术与普通星级是不同来源；仅凭原生宠表出现6101385「仙神附体」不发技能或额外属性。")
	if ci.has(1):
		var names=[];for code in ci[1]:
			if db.spells.has(code):names.append(db.spells[code].name)
		ls.append("本物种内丹1阶原参考（不由此卡直接授予）："+" / ".join(names))
	for r in warn:
		var delta=[]
		for code in warn[r].table:
			if not code in warn[r].tips:delta.append(code)
		ls.append("内丹 %d 阶：两个源表名单不一致，不据此授技。分歧代码 %s"%[r," / ".join(delta)])
	details.text="\n".join(ls)
