extends RefCounted
## Separate source-backed Dao cultivation. Never infer it from total stars,
## initial attributes, ordinary XP or official PID.
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const Home=preload("res://game/local_home.gd")
const SourceRoute=preload("res://game/martial_ranks.gd")
const LocalPath=preload("res://runtime/local_path.gd")
const SCHEMA="kx.pet-core/1"
const KEY="local_pet_core"
const BASE="res://rules/pet_core_training.json"
const LOCAL="user://pet_core_training.local.json"
const MAX_POINTS=3819500
const THRESHOLDS=[29500,39500,59500,99500,169500,269500,419500,619500,919500,1319500,1819500,2319500,2819500,3319500,3819500]
const FILES=["version.dat","ini/EudemonType.ini","ini/EudemonDaoLev.dat","ini/EudemonDaoSkill.ini","ini/EudemonDaoLevExplain.ini","ini/MagicExplain.ini","ini/sdb_tsv/MagicType.tsv"]
var source=""
var fingerprints={}
var thresholds=[]
var plans={}
var skills={}
var births
var source_error=""
static func bad(s:String)->Dictionary:return {"ok":false,"message":s}
static func policy()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=10 or p.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","points_per_win","stat_percent","heal_cap_percent","auto_heal_below","evade_scope","revive_first_attempt_only","clear_temp_on_revive","active_revive_percent"]:return {}
			p[k]=patch[k]
	if not p.get("enabled") is bool or not Role._exact_int(p.get("points_per_win"),1,100000) or not Role._exact_int(p.get("stat_percent"),1,200) or not Role._exact_int(p.get("heal_cap_percent"),1,100) or not Role._exact_int(p.get("auto_heal_below"),0,100) or p.get("evade_scope") not in ["physical","all_direct"] or not p.get("revive_first_attempt_only") is bool or not p.get("clear_temp_on_revive") is bool or not Role._exact_int(p.get("active_revive_percent"),1,80):return {}
	p.points_per_win=int(p.points_per_win);p.stat_percent=int(p.stat_percent)
	return p
func hashes()->Dictionary:
	var out={}
	for rel in FILES:
		var f=LocalPath.file(source,rel)
		if f.is_empty() or FileAccess.get_size(f)<=0 or FileAccess.get_size(f)>6*1024*1024:return {}
		var h=FileAccess.get_sha256(f)
		if h.length()!=64:return {}
		out[rel]=h
	return out
func load_local(root:String,traits)->Dictionary:
	source=root;fingerprints={};thresholds=[];plans={};skills={};source_error=""
	var h=hashes()
	if h.size()!=FILES.size() or traits==null or traits.root_path!=root or traits.blob("version.dat").get_string_from_ascii().strip_edges()!="5670":source_error="内丹原资料未齐或不是已核5670";return bad(source_error)
	var blob=traits.blob("ini/EudemonDaoLev.dat");var ls=traits.c._decode(blob,traits.c._utf8_probe(blob)).split("\n",false)
	for line in ls:
		var cells=line.strip_edges().split(" ",false);var n=thresholds.size()+1
		if cells.size()!=4 or n>15 or cells[0]!=str(n+19) or cells[1]!=str(THRESHOLDS[n-1]) or cells[2]!=str(n)+"星神兽" or cells[3]!=str(n)+"星婴儿":source_error="内丹原门槛与官网15阶不同，需复核";thresholds=[];return bad(source_error)
		thresholds.append({"rank":n,"score":n+19,"points":int(cells[1]),"name":cells[2]})
	if thresholds.size()!=15:return bad("未完整取得15阶原内丹门槛")
	# NativeTraits deliberately limits its normal trait index to the six
	# starter species. The independent Dao table includes all exact type IDs.
	var raw={};var seen={};var tags={};var needed={}
	for line in traits.blob("ini/EudemonDaoSkill.ini").get_string_from_ascii().split("\n",false):
		var a=line.strip_edges().split(" ",false)
		if a.size()!=17 or not a[0].is_valid_int() or not a[1].is_valid_int():continue
		var type=a[0];var lv=int(a[1])
		if lv<1 or lv>15 or type.length()<1 or type.length()>8:continue
		var tag=type+str(lv).pad_zeros(2)
		if seen.has(tag):raw[type].erase(lv);continue
		seen[tag]=true
		if not raw.has(type):raw[type]={}
		var codes=[];var ok=true
		for i in range(2,a.size()):
			var code=a[i]
			if code=="0":continue
			if not code.is_valid_int() or code.length()!=9 or code in codes :ok=false;break
			codes.append(code)
		if not ok or codes.is_empty():continue
		raw[type][lv]=codes;tags[tag]=true
		for code in codes:needed[code.left(-2)]=true
	var mirrored=traits.sections(traits.blob("ini/EudemonDaoLevExplain.ini"),tags)
	var desc=traits.sections(traits.blob("ini/MagicExplain.ini"),needed)
	for type in raw:
		var ready={}
		for lv in range(1,16):
			var codes=raw[type].get(lv,[])
			var tip=mirrored.get(type+str(lv).pad_zeros(2),{})
			if codes.is_empty() or str(tip.get("SkillAmount",""))!=str(codes.size()) or tip.get("Name")!=str(lv)+"星神兽":break
			var ok=true
			for i in codes.size():
				var code=codes[i];var ref=desc.get(code.left(-2),{});var rank=int(code.right(2))
				var name=str(ref.get("Name",""));var about=str(ref.get("Explain"+str(rank),""))
				if tip.get("Skill"+str(i+1))!=code or name in ["","NULL"] or about in ["","NULL"]:ok=false;break
				skills[code]={"id":code.left(-2),"level":rank,"name":name,"desc":about}
			if not ok:break
			ready[lv]=codes.duplicate()
		if not ready.is_empty():plans[type]=ready
	# Exact passive metadata and descriptions. Unsupported original skills stay
	# visible in the list; they do not receive a fabricated effect.
	var data=traits.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if data.is_empty():return bad("内丹法术原表缺失")
	var head=data[0].strip_edges().split("\t",true)
	var wanted=["idType","uLevel","uSort","strUsrOrPet","dwCostMp","dwCostHp","dwCostGp","uTarget","bHasAtk","uAtkAction","bHasHit","uHitCount","strHitEffect","strAtkEffect"]
	for k in wanted:
		if head.count(k)!=1:return bad("内丹法术原表字段不合法")
	var actual={};var routes={};var counter_meta={};var control_meta={}
	for line in data:
		var cells=line.strip_edges().split("\t",true)
		if cells.size()!=head.size():continue
		var key=cells[head.find("idType")]+cells[head.find("uLevel")].pad_zeros(2)
		if not skills.has(key):continue
		if actual.has(key):actual[key]=[];routes.erase(key);counter_meta.erase(key);control_meta.erase(key);continue
		actual[key]=[cells[head.find("uSort")],cells[head.find("strUsrOrPet")],cells[head.find("dwCostMp")],cells[head.find("dwCostHp")],cells[head.find("dwCostGp")]]
		if key in ["619803001","619840001","619807101","629807101","619807201"] and head.count("idBookItem")==1:
			counter_meta[key]=[cells[head.find("uTarget")],cells[head.find("bHasAtk")],cells[head.find("uAtkAction")],cells[head.find("bHasHit")],cells[head.find("uHitCount")],cells[head.find("strAtkEffect")].to_lower(),cells[head.find("strHitEffect")].to_lower(),cells[head.find("idBookItem")]]

		if key in ["619717401","619717501"] and head.count("idBookItem")==1:
			control_meta[key]=[cells[head.find("uTarget")],cells[head.find("bHasAtk")],cells[head.find("uAtkAction")],cells[head.find("bHasHit")],cells[head.find("uHitCount")],cells[head.find("strAtkEffect")].to_lower(),cells[head.find("strHitEffect")].to_lower(),cells[head.find("idBookItem")]]
			routes[key]=SourceRoute.provenance(head,cells)
		var active_visual={"619719201":["magic_200020","null"],"629719201":["magic_200020","null"],"619719101":["null","null"],"619719601":["eud_removebad","magic_fz_discharge"]}
		if active_visual.has(key) and [cells[head.find("uTarget")],cells[head.find("bHasAtk")],cells[head.find("uAtkAction")],cells[head.find("bHasHit")],cells[head.find("uHitCount")],cells[head.find("strHitEffect")].to_lower(),cells[head.find("strAtkEffect")].to_lower()]==["2","1","901","1","1"]+active_visual[key]:
			routes[key]=SourceRoute.provenance(head,cells)
	var matched=0
	for code in skills:
		var row=skills[code]
		if row.level!=1:continue
		if code in ["619717401","619717501"]:
			var stun=code=="619717401"
			var title_="眩晕" if stun else "麻痹"
			var about_="主动：消耗800点法力，攻击目标，被攻击目标有30%的几率进入眩晕状态2回合" if stun else "主动：消耗800点法力，攻击单个目标，并有35%的几率使其进入麻痹状态2回合"
			var fields=["1","1","901","1","2","qingm_reel","qingm_reelac","0"] if stun else ["1","1","901","1","1","null","null","0"]
			if actual.get(code)==["1002","E","800","0","0"] and control_meta.get(code,[])==fields and row.name==title_ and row.desc==about_ and not routes.get(code,{}).is_empty():
				row.effect="dao_control";row.amount=30 if stun else 35;row.turns=2;row.cost=800;row.route_proof=routes[code];matched+=1
			continue
		if code in ["619719201","629719201"]:
			var rank_=1 if code=="619719201" else 2
			var mana=400 if rank_==1 else 500;var cap=6000 if rank_==1 else 8000
			if actual.get(code)==["1002","E",str(mana),"0","0"] and row.name==str(rank_)+"级治疗" and row.desc=="主动：消耗%d点法力值，治疗友方单体，最高恢复%d点生命值"%[mana,cap] and not routes.get(code,{}).is_empty():
				row.effect="heal";row.amount=cap;row.cost=mana;row.route_proof=routes[code];matched+=1
			continue
		if code in ["619719101","619719601"]:
			var revive=code=="619719101";var mp=1500 if revive else 1000
			var name_="复生" if revive else "解除不良"
			var desc_="主动：消耗1500点法力值，复活一个单位，复活后最高恢复80%生命，每场战斗只能复活1次" if revive else "主动：消耗1000点法力值，能够立即解除单体的所有不良状态"
			if actual.get(code)==["1002","E",str(mp),"0","0"] and row.name==name_ and row.desc==desc_ and not routes.get(code,{}).is_empty():
				row.effect="revive_active" if revive else "cleanse";row.amount=80 if revive else 0;row.cost=mp;row.route_proof=routes[code];matched+=1
			continue
		if actual.get(code)!=["1001","E","0","0","0"]:continue
		var id=str(row.id);var grade=id.substr(1,1).to_int()
		var kind="";var amount=0;var explanation=""
		if id in ["6198030","6198400"]:
			var immune=id=="6198030";var title="反击免疫1级" if immune else "无限反击1级";var about="被动：不受反击的影响" if immune else "被动：本回合第一次必反后，每次再被近身攻击，都有30%的几率进行反击"
			if row.name==title and row.desc==about and counter_meta.get(code,[])==["0","0","901","0","1","null","null","0"]:
				row.effect="earned_counter";matched+=1
			continue

		if id in ["6198071","6298071","6198072"]:
			var fact=preload("res://game/pet_dao_reflect.gd").NATIVE[id]
			if row.name==fact.name and row.desc==fact.desc and counter_meta.get(code,[])==["0","0","901","0","1","null","null","0"]:
				row.effect="dao_reflect";row.amount=fact.pct;row.chance=fact.chance;matched+=1
			continue
		if id=="6100087" and row.name=="1级强化敏捷" and row.desc=="使幻兽自身敏捷属性提升5%。":
			row.effect="same_book_percent";row.attr="spd";row.amount=5;matched+=1;continue
		if id.length()==7 and id.begins_with("6") and id.ends_with("97083") and grade>=1 and grade<=8:
			kind="hp";amount=1000+1000*grade;explanation="被动：可以增加生命上限"+str(amount)
		elif id.length()==7 and id.begins_with("6") and id.ends_with("97087") and grade>=1 and grade<=7:
			kind="spd";amount=[200,300,400,500,600,900,1200][grade-1];explanation="被动：敏捷属性增加"+str(amount)
		elif id.length()==7 and id.begins_with("6") and id.ends_with("98039") and grade>=1 and grade<=3:
			kind="sleep";amount=[30,50,70][grade-1];explanation="被动：有"+str(amount)+"%几率抵抗昏睡状态"
		elif id in ["6198041","6298041"]:
			kind="stone";amount=[30,50][grade-1];explanation="被动：对石化状态抵抗率增加%d%%。"%amount
		elif id=="6398041":
			kind="stone";amount=70;explanation="被动：有70%几率抵抗石化状态"
		elif id.ends_with("98042") and grade>=1 and grade<=4:
			kind="confusion";amount=[30,50,70,80][grade-1];explanation="被动：有%d%%几率抵抗混乱状态"%amount
		elif id.length()==7 and id.begins_with("6") and id.ends_with("99304") and grade>=1 and grade<=4:
			kind="atk";amount=[500,800,1000,1500][grade-1];explanation="被动：攻击力增加%d点"%amount
		elif id=="6199306":
			kind="def";amount=500;explanation="被动：防御属性提升500"
		elif id=="6199307":
			kind="mp";amount=1000;explanation="被动：法力值属性提升1000"
		elif id.ends_with("97200") and grade>=1 and grade<=5:
			kind="evade";amount=[30,40,50,60,70][grade-1];explanation="被动：多一次额外闪避的机会，额外闪避几率%d%%"%amount
		elif id=="6198200":
			kind="evade";amount=50;explanation="被动：多一次额外闪避的机会，额外闪避几率50%"
		elif id.ends_with("98076") and grade>=1 and grade<=4:
			kind="regen";amount=[3000,3500,4000,4500][grade-1];explanation="被动：每回合自动回复20%%生命（上限%d）"%amount
		elif id=="6199305":
			kind="reduce";amount=10;explanation="被动：受到伤害减少10%"
		elif id.ends_with("01305") and grade>=1 and grade<=7:
			kind="reduce";amount=[3,5,8,10,15,18,20][grade-1];explanation="被动：受到伤害减少%d%%"%amount
		elif id.ends_with("97197") and grade>=1 and grade<=8:
			var chance=[40,70,80,90,100,100,100,100][grade-1];var percent=[30,50,75,80,80,80,80,80][grade-1];var cap=[10000,10000,10000,10000,10000,12000,14000,15000][grade-1]
			var exact="被动：在战斗中阵亡之后有%d%%%s几率复活%d%%的生命(上限10000)。"%[chance,"定" if grade==3 else "",percent] if grade<=5 else "被动：阵亡后有100%%几率复活，复活后生命回复80%%（上限%d），每场战斗只能自动复活一次。"%cap
			if row.name=="%d级自动复活"%grade and row.desc==exact:
				row.effect="revive";row.amount=grade;row.chance=chance;row.percent=percent;row.cap=cap;matched+=1
			continue
		if kind!="" and row.desc==explanation:
			row.effect=kind;row.amount=amount;matched+=1
	if hashes()!=h:return bad("读入时原资料发生变化")
	fingerprints=h
	var complete=0;var steps=0
	for type in plans:
		steps+=plans[type].size();complete+=1 if plans[type].size()==15 else 0
	return {"ok":true,"species":plans.size(),"complete_species":complete,"steps":steps,"supported_codes":matched,"thresholds":thresholds.size()}
static func rank_for(points:int)->int:
	var rank=0
	for cut in THRESHOLDS:
		if points>=cut:rank+=1
		else:break
	return rank
func dao_control_row(root_type:String,row:Dictionary)->Dictionary:
	var native_name=str(births.rows.get(root_type,{}).get("name","")) if births!=null else ""
	var admit={}
	for level_ in plans.get(root_type,{}):
		if row.id+"01" in plans[root_type][level_]:admit[str(level_)+":"+row.id]=true
	return preload("res://game/pet_dao_control.gd").row(row,root_type,native_name,admit)
func dao_reflect_row(root_type:String,row:Dictionary)->Dictionary:
	var native_name=str(births.rows.get(root_type,{}).get("name","")) if births!=null else ""
	var admit={}
	for level_ in plans.get(root_type,{}):
		if row.id+"01" in plans[root_type][level_]:admit[str(level_)+":"+row.id]=true
	return preload("res://game/pet_dao_reflect.gd").row(row,root_type,native_name,admit)
func source_plan(type:String,rank:int)->Array:
	var out=[]
	for code in plans.get(type,{}).get(rank,[]):
		if skills.has(code):out.append(skills[code].duplicate(true))
	return out
func record(pet:Dictionary)->Dictionary:
	if births==null or not births.inspect(pet).get("ok",false) or not plans.has(pet.get("type_id","")) or fingerprints.is_empty():return {}
	var b=pet.birth6;var r=pet.get(KEY,{"schema":SCHEMA,"uid":b.uid,"type":pet.type_id,"fp":b.row_sha256,"claimed_wins":0,"points":0,"house_points":0})
	if not r is Dictionary or r.size()!=(7 if r.has("house_points") else 6) or r.get("schema")!=SCHEMA or r.get("uid")!=b.uid or r.get("type")!=pet.type_id or r.get("fp")!=b.row_sha256 or not Role._exact_int(r.get("claimed_wins"),0,100000000) or not Role._exact_int(r.get("points"),0,MAX_POINTS):return {}
	var house_points=r.get("house_points",0)
	if not Role._exact_int(house_points,0,int(r.points)) or int(r.points)>int(r.claimed_wins)*100000+int(house_points):return {}
	var rank=rank_for(int(r.points))
	if rank>0 and not plans[pet.type_id].has(rank):return {}
	var copy=r.duplicate(true);copy.house_points=int(house_points);return copy
func journal_record(p:Dictionary,key:String,pet:Dictionary)->Dictionary:
	var j=p.get(Journal.KEY)
	if not Journal.valid(j):return {}
	var b=pet.birth6;var rec=j.individuals.get(b.uid,{})
	if rec.get("released",false)!=true or (int(rec.get("wins",0))>0 and not rec.get("entered",false)) or rec.get("key")!=key or rec.get("type")!=pet.type_id or rec.get("fp")!=b.row_sha256 or rec.get("born")!=b.born or rec.get("acq")!=Journal.proof(pet):return {}
	return rec
func _house_pending(p:Dictionary,uid:String)->Dictionary:
	var raw=p.get(Home.KEY)
	if not raw is Dictionary or not raw.get("refine") is Dictionary or not raw.refine.has(uid):return {"points":0,"source":""}
	var home=Home.new()
	if not home.prepare(source):return {"points":0,"source":"","error":"原房屋资料无法核对，待领保留"}
	var d=home._current(p,int(Time.get_unix_time_from_system()))
	if d.is_empty() or int(d.buildings.get("100",0))<1:return {"points":0,"source":"","error":"房屋修为记录无法核对，待领保留"}
	return {"points":int(d.refine.get(uid,0)),"source":home.signature}
func view(p:Dictionary,key:String)->Dictionary:
	var pet=p.get("pets",{}).get(key,{})
	var r=record(pet)
	if r.is_empty():return bad("原物种、内丹源或个体出生未核实；不推算、不改旧档。")
	var j=journal_record(p,key,pet);var cfg=policy()
	if not j.is_empty() and int(j.wins)<int(r.claimed_wins):return bad("本宠行历比既有内丹记录少，拒绝更改。")
	var crystals=preload("res://game/crystal_cultivation.gd").audit(p)
	if not crystals.ok:return bad(crystals.message)
	var credit=crystals.totals.get(r.uid,{"points":0,"type":r.type,"fp":r.fp})
	if credit.type!=r.type or credit.fp!=r.fp:return bad("水晶修为所属主宠与原出生不匹配。")
	var points=int(r.points)+int(credit.points);var rank=rank_for(points)
	if points>MAX_POINTS or (rank>0 and not plans[pet.type_id].has(rank)):return bad("当前内丹来源与已记录修为不兼容。")
	var available=0 if j.is_empty() else int(j.wins)-int(r.claimed_wins)
	var home=_house_pending(p,str(r.uid))
	# Reserve house points first. Both channels become the same source-bound
	# individual Dao balance in one save. Neither can overflow the last rank.
	var home_use=0 if j.is_empty() or cfg.is_empty() else mini(int(home.points),MAX_POINTS-points)
	var use=0
	if not cfg.is_empty() and cfg.enabled and available>0 and points+home_use<MAX_POINTS:
		use=mini(available,ceili(float(MAX_POINTS-points-home_use)/int(cfg.points_per_win)))
	var win_gain=0 if use==0 else mini(MAX_POINTS-points-home_use,use*int(cfg.points_per_win))
	var gain=win_gain+home_use
	var next=rank_for(points+gain)
	if next>0 and not plans[pet.type_id].has(next):gain=0;use=0;win_gain=0;home_use=0;next=rank
	return {"ok":true,"name":str(pet.name),"key":key,"uid":r.uid,"type":r.type,"record":r,"rank":rank,"score":rank+19 if rank>0 else 0,"points":points,"ordinary_crystal_points":int(credit.points),"next_threshold":THRESHOLDS[rank] if rank<15 else MAX_POINTS,"skills":source_plan(r.type,rank),"next_skills":source_plan(r.type,rank+1),"available":available,"use":use,"gain":gain,"win_gain":win_gain,"house_available":home.points,"house_use":home_use,"house_signature":home.source,"house_note":str(home.get("error","")),"after_rank":next,"policy":cfg,"message":"实战、房屋精修与已核普通水晶儿分账，同一内丹余额；水晶儿增量为本机配置，不是原服公式。"}
func quote(p:Dictionary,key:String)->Dictionary:
	var v=view(p,key)
	if not v.ok:return v
	if not v.gain>0:return bad("暂无未领取的本人有效胜场，或本机规则关闭/后续源缺失。")
	v.source_fingerprints=fingerprints.duplicate()
	return v
func commit(p:Dictionary,q:Dictionary,writer:Callable)->Dictionary:
	if not writer.is_valid() or hashes()!=fingerprints:return bad("原内丹资料变动，请重读，未修改记录。")
	var now=quote(p,str(q.get("key","")))
	if not now.ok:return now
	if now!=q:return bad("选中个体、战绩、规则或来源变化，请重新预览。")
	var next=p.duplicate(true);var r=now.record.duplicate(true)
	r.claimed_wins=int(r.claimed_wins)+int(now.use);r.points=int(r.points)+int(now.gain);r.house_points=int(r.house_points)+int(now.house_use)
	if int(now.house_use)>0:
		var h=Home.new();var stamp=int(Time.get_unix_time_from_system())
		if not h.prepare(source) or h.signature!=now.house_signature:return bad("原精修阁来源变化，待领保留。")
		var d=h._current(p,stamp)
		if d.is_empty() or int(d.refine.get(now.uid,0))!=int(now.house_available):return bad("精修阁待领金额改变，未写档。")
		var rest=int(d.refine[now.uid])-int(now.house_use)
		if rest==0:d.refine.erase(now.uid)
		else:d.refine[now.uid]=rest
		d.last=stamp;next[Home.KEY]=d
		if h.ledger(next).is_empty():return bad("精修阁候选账本不合法，未写档。")
	next.pets[now.key][KEY]=r
	var saved=writer.call(next.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return bad("保存失败，未领取修为。")
	p.clear();p.merge(next,true)
	return {"ok":true,"persisted":true,"message":"本宠实战修为 +%d，当前%d。"%[now.gain,r.points]}
func effects(p:Dictionary,key:String,pet:Dictionary)->Dictionary:
	if not pet.has(KEY):return {}
	var v=view(p,key)
	if not v.ok or v.policy.is_empty() or v.rank==0 or not pet.has(KEY) or journal_record(p,key,pet).is_empty():return {}
	var out={"hp":0,"spd":0,"atk":0,"def":0,"mp":0,"sleep":0,"stone":0,"confusion":0,"evade":0,"regen":0,"reduce":0,"rank":v.rank,"points":v.points,"active":{},"auto_heal_below":int(v.policy.auto_heal_below),"evade_scope":v.policy.evade_scope,"revive_first_attempt_only":v.policy.revive_first_attempt_only,"clear_temp_on_revive":v.policy.clear_temp_on_revive,"revive":{},"regen_id":"","reduce_id":"","evade_id":""}
	var strongest={}
	for row in v.skills:
		var kind=row.get("effect","")
		if kind in ["hp","spd","sleep","stone","confusion","atk","def","mp","evade","regen","reduce"]:
			if int(row.amount)>int(out[kind]):
				out[kind]=int(row.amount)
				if kind in ["evade","regen","reduce"]:out[kind+"_id"]=row.id
		elif kind=="earned_counter":
			if not out.has("counter_passives"):out.counter_passives=[]
			out.counter_passives.append(row.id)
		elif kind=="same_book_percent":
			if not out.has("book_shared"):out.book_shared={}
			out.book_shared[row.id]={"attr":row.attr,"percent":row.amount}
		elif kind=="heal" and (strongest.is_empty() or int(row.amount)>int(strongest.amount)):strongest=row
		elif kind=="revive" and (out.revive.is_empty() or int(row.amount)>int(out.revive.amount)):out.revive=row.duplicate(true)
		elif kind=="dao_reflect":
			var earned=dao_reflect_row(str(pet.type_id),row)
			if not earned.is_empty():
				if not out.has("dao_reflect"):out.dao_reflect={}
				var family_=earned.get("range","")
				if not out.dao_reflect.has(family_) or int(earned.pct)>int(out.dao_reflect[family_].pct):out.dao_reflect[family_]=earned
		elif kind=="dao_control":
			var active=dao_control_row(str(pet.type_id),row)
			if not active.is_empty():out.active[row.id]=active
		elif kind in ["revive_active","cleanse"]:
			var desc_=str(row.desc)+"。本机仅处理现有可核验状态，不影响装备或持久化。"
			var active={"id":row.id,"name":row.name,"kind":"core_"+kind,"rank":1,"target_kind":"dead_ally" if kind=="revive_active" else "ally","targets":1,"level":1,"cost":int(row.cost),"description":desc_,"route_proof":row.route_proof.duplicate(true)}
			if kind=="revive_active":active.percent=int(v.policy.active_revive_percent)
			out.active[row.id]=active
	# Stats scale separate from raw reference values; never stacks same family.
	for k in ["hp","spd","atk","def","mp"]:out[k]=roundi(out[k]*float(v.policy.stat_percent)/100.)
	if not strongest.is_empty():
		var cap=roundi(int(strongest.amount)*float(v.policy.heal_cap_percent)/100.)
		out.active[strongest.id]={"id":strongest.id,"name":strongest.name,"kind":"core_heal","rank":1,"target_kind":"ally","targets":1,"level":1,"cost":int(strongest.cost),"heal_cap":cap,"description":strongest.desc+"。本机实际治疗为缺失生命与折算上限的较小值。","route_proof":strongest.route_proof.duplicate(true)}
	return out
func apply_start(unit:Dictionary,p:Dictionary,key:String,pet:Dictionary)->Dictionary:
	var e=effects(p,key,pet)
	if e.is_empty():return {}
	preload("res://game/pet_core_counter_proof.gd").install(unit,pet,e)
	preload("res://game/pet_dao_control.gd").install(unit,pet,e)
	preload("res://game/pet_dao_reflect.gd").install(unit,pet,e)
	unit.max_hp+=int(e.hp);unit.hp+=int(e.hp);unit.spd+=int(e.spd);unit.atk+=int(e.atk);unit.def+=int(e.def)
	unit.max_mp+=int(e.mp);unit.mp+=int(e.mp)
	for skill in e.get("book_shared",{}):
		var row=e.book_shared[skill];var a=str(row.attr);var before=int(unit[a]);var pct=int(row.percent)
		if not unit.has("native_shared_passives"):unit.native_shared_passives={}
		if not unit.native_shared_passives.has(skill):
			unit[a]=before+roundi(before*pct/100.0);unit.native_shared_passives[skill]={"before":before,"after":unit[a],"percent":pct,"origin":"verified_current_dao"}
	unit.core_sleep_resist=e.sleep;unit.core_stone_resist=e.stone;unit.core_confusion_resist=e.confusion;unit.core_rank=e.rank;unit.core_auto_heal=int(e.auto_heal_below)
	unit.core_evade=e.evade;unit.core_evade_scope=e.evade_scope;unit.core_evade_id=e.evade_id
	unit.core_regen=e.regen;unit.core_regen_id=e.regen_id;unit.core_reduce=e.reduce;unit.core_reduce_id=e.reduce_id
	unit.core_revive=e.revive.duplicate(true);unit.core_revive_first_attempt_only=e.revive_first_attempt_only;unit.core_clear_temp=e.clear_temp_on_revive
	unit.core_revive_attempted=false;unit.core_revived=false;unit.core_active_revived=false
	return e.active.duplicate(true)
static func heal(sim,events:Array,actor:Dictionary,patient:Dictionary,row:Dictionary):
	# The source gives a maximum, not a lower amount equation; this is the
	# disclosed local full-missing-heal up to the configured original cap.
	var got=mini(int(patient.max_hp)-int(patient.hp),load("res://game/pet_batch_art_effects.gd").heal(patient,int(row.heal_cap)))
	patient.hp+=maxi(0,got);sim._ev(events,"heal",actor.id,patient.id,row.id,maxi(0,got))
static func resists_sleep(sim,events:Array,attacker:Dictionary,target:Dictionary,spell:String)->bool:
	var pct=int(target.get("core_sleep_resist",0))
	return preload("res://game/sleep_draughts.gd").resists_sleep(sim,events,attacker,target,spell,pct)


# Source gives an extra dodge opportunity; the local direct physical/all
# damage scope is explicit. An entire _apply damage batch shares one roll.
static func evades(sim,e:Array,u:Dictionary,v:Dictionary,skill:String)->bool:
	# Shared single draw; no extra RNG for the old Core or a zero chance.
	return preload("res://game/school_accuracy.gd").evades(sim,e,u,v,skill)

static func reduce_damage(v:Dictionary,n:int)->int:
	var pct=int(v.get("core_reduce",0))
	return maxi(1,roundi(n*(1.-.01*pct))) if n>0 and pct>0 else n

static func tick(sim,e:Array,v:Dictionary):
	var cap=int(v.get("core_regen",0))
	if cap<=0 or v.hp<=0 or v.hp>=v.max_hp:return
	var n=mini(v.max_hp-v.hp,load("res://game/pet_batch_art_effects.gd").heal(v,mini(cap,roundi(v.max_hp*.20)),"regen"))
	if n<=0:return
	v.hp+=n;sim._ev(e,"heal",v.id,v.id,str(v.core_regen_id),n);e[-1].phase="core_regen";e[-1].core_source_type=v.source_type;e[-1].core_actor_appearance=v.source_appearance

static func dead_eligible(u:Dictionary)->bool:
	var id=str(u.get("id",""))
	return int(u.get("hp",1))==0 and u.get("side")=="ally" and id in ["hero1","hero2","pet1","pet2"] and str(u.get("source_appearance",""))!="" and (id.begins_with("hero") or str(u.get("source_pet_id",""))!="")

static func clear_temp(u:Dictionary):
	if u.get("core_clear_temp",false):load("res://game/school_recovery.gd").clear_on_revive(u)

static func try_revive(sim,e:Array,u:Dictionary)->bool:
	var spec=u.get("core_revive",{})
	if u.hp!=0 or not spec is Dictionary or spec.is_empty() or u.get("core_revived",false) or (u.get("core_revive_attempted",false) and u.get("core_revive_first_attempt_only",true)):return false
	u.core_revive_attempted=true
	if int(spec.chance)<100 and sim.rng.randf()>=.01*int(spec.chance):return false
	clear_temp(u);u.hp=clampi(roundi(float(u.max_hp)*.01*int(spec.percent)),1,mini(int(u.max_hp),int(spec.cap)));u.core_revived=true
	sim._ev(e,"revive",u.id,u.id,str(spec.id),u.hp);e[-1].phase="core_auto_revive";e[-1].core_source_type=u.source_type;e[-1].core_actor_appearance=u.source_appearance;e[-1].core_pet_key=u.source_pet_id
	return true

static func cast_recovery(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary):
	if sk.kind=="core_revive_active":
		u.core_active_revived=true
		if u.get("core_clear_temp",true):load("res://game/school_recovery.gd").clear_on_revive(v)
		v.hp=mini(v.max_hp,maxi(1,roundi(float(v.max_hp)*int(sk.percent)*.01)))
		sim._ev(e,"revive",u.id,v.id,sk.id,v.hp);e[-1].phase="core_active_revive"
	else:
		var removed=load("res://game/school_recovery.gd").cleanse(v,true)
		sim._ev(e,"cleanse",u.id,v.id,sk.id,removed.size());e[-1].removed=removed;e[-1].phase="core_cleanse"
