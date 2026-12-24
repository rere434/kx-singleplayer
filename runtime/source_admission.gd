extends RefCounted
## 本机开发/导入诊断。只汇总已经读取的源表和目录索引；
## 不再次遍历磁盘、执行原文件、开游戏存档或把候选说成可玩。
const SCHEMA="kx.source-admission/1"
const MAPS={"bamboo":"竹林","southgate":"南门","hou-pk01":"演武场","5topure05-01":"洞窟","centercity03":"仙隐城目标图"}
const SCHOOLS={1:"蜀山",2:"蓬莱",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
const BODIES=["537","536","534","535","533","251","101","400","480"]
static func row(label:String,state:String,observed:int,unit:String,note:String)->Dictionary:
	return {"label":label,"state":state,"observed":observed,"unit":unit,"note":note}
static func table_row(label:String,n:int,unit:String,note:String)->Dictionary:
	return row(label,"admitted" if n>0 else "unavailable",n,unit,note)
static func union_count(objects:Array)->int:
	var unique={}
	for collection in objects:
		if collection is Dictionary:
			for k in collection:unique[str(k)]=true
	return unique.size()
static func file_seen(scan:Dictionary,rel:String)->bool:
	return scan.get("paths",{}).has(rel.to_lower()) and not scan.get("collisions",{}).has(rel.to_lower())
static func build(scan:Dictionary,book)->Dictionary:
	var d={"schema":SCHEMA,"scope":"本次本机原表及路径准入快照；不是玩法完成率，不证明原音画/战斗/服务端逻辑。","version":str(scan.get("version","")),"state":"unknown","rows":[],"maps":[],"bodies":[],"school_roots":[]}
	if not scan.get("ok",false) or book==null:return d
	d.state="observed"
	var rows:Array=d.rows;var count:Dictionary=scan.get("counts",{})
	rows.append(row("原资源目录","indexed",int(count.get("files",0)),"个文件","只读主根目录索引。补充目录另由实际地图读取器验证，不能当作主根文件。"))
	rows.append(row("地图地形候选","indexed",int(count.get("world_candidates",0)),"个 DMap","路径存在并不足以证明图层、碰撞、NPC、原门及实际可游览。"))
	for id in MAPS:
		var rel="map/map/"+str(id)+".dmap";d.maps.append({"name":MAPS[id],"key":id,"relative":rel,"indexed":file_seen(scan,rel)})
	var root_total=0
	for sid in SCHOOLS:
		var model=book.school_training if sid==2 else book.combat_school_advanced.get(sid)
		var roots=0 if model==null else model.rows.size()
		root_total+=roots;d.school_roots.append({"school":SCHOOLS[sid],"id":sid,"admitted":roots})
	rows.append(table_row("各门派当前源已核根技能",root_total,"个根","六派分列；是本机规则及原表准入，非已学习技能、原全树或技能演出。"))
	var xp_source=scan.get("experience_curve_source",{})
	rows.append(table_row("原经验曲线来源",int(xp_source.get("counts",{}).get("hero",0))+int(xp_source.get("counts",{}).get("pet",0))+int(xp_source.get("counts",{}).get("cultivation",0)),"个原行","仅新档可显式启用第2字段解释的单机曲线；现有档只用已绑定的规则，不以原行数推断官服经验收入。"))
	var birth:Dictionary=scan.get("pet_birth_ranges",{})
	rows.append(table_row("幻兽初始属性来源",int(birth.get("rows",0)),"行","原六维出生记录；与官网宝典PID不是同一物种ID。"))
	var plans:Dictionary=book.pet_core.plans;var whole=0;var steps=0;var effects={};var supported=0
	for t in plans:
		steps+=plans[t].size()
		if plans[t].size()==15:whole+=1
	for k in book.pet_core.skills:
		var s=book.pet_core.skills[k]
		if s.get("effect","")!="":supported+=1;effects[s.effect]=true
	rows.append(table_row("内丹来源计划",plans.size(),"原类型","原连续准入 %d 阶记录，完整15阶 %d 个类型；不等于相同数量可捕捉种。"%[steps,whole]))
	rows.append(table_row("内丹实接机制的原技能码",supported,"个等级码","已核作用种类："+str(effects.keys())+"。其余原技能仍只读；具体个体必须合法修为、出征。"))
	var star_bite=book.native_traits.star_bite
	rows.append(table_row("酋长原普通撕咬",star_bite.admitted.size(),"个独立原技能根","原表%d根；宝典与客户端耗蓝冲突明示%s政策，5/10★实际门槛与本人出征原体均须成立；不等于神技。"%[star_bite.source_rows.size(),star_bite.policy.get("cost_mode","锁")]))
	var star_melee=book.native_traits.star_melee
	rows.append(table_row("原普通星级命中/追击",star_melee.source_spells.size(),"个独立原技能根","酋长、孙悟空 %d 个实际源种；原普通星级，不等于神技、飞升或独立人类准入。已核原种仍需真实同UID、对应原身体与有效星级。"%star_melee.nodes.size()))
	var star_env=book.native_traits.star_environment;var env_nodes=0
	for v in star_env.nodes.values():env_nodes+=v.size()
	rows.append(table_row("原普通星级夜行/疾奔敏捷",star_env.facts.size(),"个已核原被动根","两原种已核%d个真实星级节点；昼夜按当前实际原图域入场，速度独立；开关%s，未知原图保持中性；不统计为人类门派法术。"%[env_nodes,"开" if star_env.policy.get("enabled",false) else "关"]))
	var star_fire=book.native_traits.star_firecloud
	rows.append(table_row("火云原普通手/人族",star_fire.facts.size(),"个源根（含共享命中）","真实源星节点%d；6299053与既有普通命中共享，不是额外另一根；概率%s，法力%s，90★宝典703/原702分歧已核替代桥%s；本人真实星档与出生UID另验。"%[star_fire.nodes.size(),star_fire.policy.get("probability_mode","锁"),star_fire.policy.get("mana_mode","锁"),"可用" if star_fire.guide_mp_bridge else "缺"] ))
	rows.append(table_row("独立幻兽神技来源",book.pet_arts.rows.size()+int(not book.pet_arts.native.grades.is_empty())+int(book.pet_arts.thorn.has_species("100700"))+int(not book.pet_arts.spring.species.is_empty() and not book.pet_arts.spring.grades.is_empty())+int(not book.pet_arts.venom.species.is_empty() and not book.pet_arts.venom.grades.is_empty())+int(not book.pet_arts.fortitude.species.is_empty() and not book.pet_arts.fortitude.grades.is_empty()),"个主要技能","主动与被动独立；六原生共一根仙神附体（当前原核%d种、%d阶）；魔灯荆棘被动原核%d阶，卜卜/海马共享春风拂体主动原核%d种/%d阶，鲶鱼卫/蛇女共享万毒攻心主动原核%d种/%d阶，蒙玛/蒙玛公主共享刚毅之躯原核%d种/%d阶可用（原证%d阶，版本%s）；自身实际出生、模型、研习记录仍须分别成立。"%[book.pet_arts.native.species.size(),book.pet_arts.native.grades.size(),book.pet_arts.thorn.grades.size(),book.pet_arts.spring.species.size(),book.pet_arts.spring.grades.size(),book.pet_arts.venom.species.size(),book.pet_arts.venom.grades.size(),book.pet_arts.fortitude.species.size(),book.pet_arts.fortitude.grades.size(),book.pet_arts.fortitude.source_grades.size(),book.pet_arts.fortitude.policy.get("duration_mode","锁")]))
	var batch_arts=book.pet_arts.batch;var batch_grades=0
	for id in batch_arts.grades:batch_grades+=batch_arts.grades[id].size()
	rows.append(table_row("通用幻兽神技原阶",batch_arts.grades.size(),"个源根","实际原阶%d，原种身份候选%d，其中原价/初值校核%d；个人原蛋、出生UID、已支付等级及同原本体入战另验。"%[batch_grades,batch_arts.candidate_species.size()+batch_arts.species.keys().filter(func(k):return not batch_arts.candidate_species.has(k)).size(),batch_arts.species.size()]))
	rows.append(table_row("原普通饰品品质原表",book.quality_source.edges.size(),"升品边","经实际同品族、物品行和转换规则核验；防具和武器另行统计。"))
	var ag=book.quality_source.armor_grade
	rows.append(table_row("原普通防具五品质",ag.items.size(),"个物品行","同族升品边 %d；各原键独立，非自动穿戴外形。"%ag.edges.size()))
	var wg=book.quality_source.weapon_grade
	rows.append(table_row("原普通主手五品质",wg.rows.size(),"个物品行","同族升品边 %d；各原键独立，原穿戴模型仍另核。"%wg.edges.size()))
	rows.append(table_row("原普通主手可开孔",union_count([book.socket_source.weapon_items,book.socket_source.weapon_graded_items]),"个源物品","原血脂石等规则来源已核，实际持有、本人武器及孔状态另验。"))
	rows.append(table_row("原耐久物品记录",union_count([book.wear_source.items,book.wear_source.belt_items,book.wear_source.boots_items,book.wear_source.robe_items,book.wear_source.armor_graded_items,book.wear_source.weapon_items,book.wear_source.weapon_graded_items]),"个不重复ID","只统计实际可判读的原表项；耐久仍须在本人普通结算、真实标记件上运作。"))
	rows.append(table_row("已核原宝石目录",book.socket_source.gem_catalog.size(),"个原ID","只属当前读入的原宝石定义；孔位适配、原装备状态与当前实际效果另验。"))
	var egg=book.egg_catalog
	if egg==null or egg.phase=="new" or egg.phase=="tables" or egg.phase=="index":
		rows.append(row("原蛋的可孵化身体准入","lazy",0,"未完成该页专项检查","蛋目录按需加载；进入捕兽与出征的孵化页面再读取，不将尚未检查显示成缺失。"))
	elif egg.phase=="ready":
		var egg_counts=egg.summary().states
		var ready_=int(egg_counts.get("ready",0))
		var pending=int(egg_counts.get("pending_model",0))
		rows.append(row("原蛋实际当前准入","admitted" if ready_>0 else ("lazy" if pending>0 else "unavailable"),ready_,"个已核候选","已索引原蛋 %d 项，待模型复核 %d 项；可实际孵化还须本人真实库存及条件。"%[egg.entries.size(),pending]))
	else:rows.append(row("原蛋的可孵化身体准入","unavailable",0,"个","专项来源未通过，旧个体不删除。"))
	# Count only already indexed C3 paths. Do not infer the original shape,
	# skeleton compatibility, UV or motion semantics from folder names.
	var pc={}
	for look in BODIES:pc[look]=0
	for path in scan.get("paths",{}):
		if not str(path).begins_with("c3/monster/") or not str(path).ends_with(".c3"):continue
		var parts=str(path).split("/",false)
		if parts.size()>=4 and pc.has(parts[2]) and not scan.get("collisions",{}).has(path):pc[parts[2]]+=1
	for look in BODIES:d.bodies.append({"look":look,"indexed_c3_files":pc[look],"scope":"目录候选，非原模型、动画或捕捉验证"})
	return d
static func state_text(state:String)->String:
	return {"indexed":"已索引","admitted":"已核原表","unavailable":"本次未准入","lazy":"按需未查","unknown":"未就绪"}.get(state,"未知")
static func human(d:Dictionary)->String:
	var text_:String="本机来源准入摘要\n"+str(d.scope)+"\n"
	if d.state!="observed":return text_+"\n当前尚未完成这个目录的只读准备；重新选择原资源根。不会复用旧目录结果。"
	text_+="\n客户端版本 "+(str(d.version) if d.version!="" else "未知")+"\n\n"
	for r in d.rows:
		text_+="【%s】%s：%d %s\n%s\n\n"%[state_text(r.state),r.label,r.observed,r.unit,r.note]
	text_+="当前相关原图主根候选（补充图可能另行提供）\n"
	for m in d.maps:text_+="  %s %s　%s\n"%["✓" if m.indexed else "未索引",m.name,m.relative]
	text_+="\n原身体编号目录候选（动作/身体仍需实际准入）\n"
	for b in d.bodies:text_+="  %s: %d 条 C3 路径\n"%[b.look,b.indexed_c3_files]
	text_+="\n门派原表分列\n"
	for school in d.school_roots:text_+="  %s: %d 根已核\n"%[school.school,school.admitted]
	return text_
