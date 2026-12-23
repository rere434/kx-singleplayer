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
	if not p is Dictionary or p.size()!=6 or p.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","points_per_win","stat_percent","heal_cap_percent","auto_heal_below"]:return {}
			p[k]=patch[k]
	if not p.get("enabled") is bool or not Role._exact_int(p.get("points_per_win"),1,100000) or not Role._exact_int(p.get("stat_percent"),1,200) or not Role._exact_int(p.get("heal_cap_percent"),1,100) or not Role._exact_int(p.get("auto_heal_below"),0,100):return {}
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
	var wanted=["idType","uLevel","uSort","strUsrOrPet","dwCostMp","dwCostHp","dwCostGp","uTarget","bHasAtk","uAtkAction","bHasHit","uHitCount","strHitEffect"]
	for k in wanted:
		if head.count(k)!=1:return bad("内丹法术原表字段不合法")
	var actual={};var routes={}
	for line in data:
		var cells=line.strip_edges().split("\t",true)
		if cells.size()!=head.size():continue
		var key=cells[head.find("idType")]+cells[head.find("uLevel")].pad_zeros(2)
		if not skills.has(key):continue
		if actual.has(key):actual[key]=[];routes.erase(key);continue
		actual[key]=[cells[head.find("uSort")],cells[head.find("strUsrOrPet")],cells[head.find("dwCostMp")],cells[head.find("dwCostHp")],cells[head.find("dwCostGp")]]
		if key in ["619719201","629719201"] and [cells[head.find("uTarget")],cells[head.find("bHasAtk")],cells[head.find("uAtkAction")],cells[head.find("bHasHit")],cells[head.find("uHitCount")],cells[head.find("strHitEffect")].to_lower()]==["2","1","901","1","1","magic_200020"]:
			routes[key]=SourceRoute.provenance(head,cells)
	var matched=0
	for code in skills:
		var row=skills[code]
		if row.level!=1:continue
		if code in ["619719201","629719201"]:
			var rank_=1 if code=="619719201" else 2
			var mana=400 if rank_==1 else 500;var cap=6000 if rank_==1 else 8000
			if actual.get(code)==["1002","E",str(mana),"0","0"] and row.name==str(rank_)+"级治疗" and row.desc=="主动：消耗%d点法力值，治疗友方单体，最高恢复%d点生命值"%[mana,cap] and not routes.get(code,{}).is_empty():
				row.effect="heal";row.amount=cap;row.cost=mana;row.route_proof=routes[code];matched+=1
			continue
		if actual.get(code)!=["1001","E","0","0","0"]:continue
		var id=str(row.id);var grade=id.substr(1,1).to_int()
		var kind="";var amount=0;var explanation=""
		if id.length()==7 and id.begins_with("6") and id.ends_with("97083") and grade>=1 and grade<=8:
			kind="hp";amount=1000+1000*grade;explanation="被动：可以增加生命上限"+str(amount)
		elif id.length()==7 and id.begins_with("6") and id.ends_with("97087") and grade>=1 and grade<=7:
			kind="spd";amount=[200,300,400,500,600,900,1200][grade-1];explanation="被动：敏捷属性增加"+str(amount)
		elif id.length()==7 and id.begins_with("6") and id.ends_with("98039") and grade>=1 and grade<=3:
			kind="sleep";amount=[30,50,70][grade-1];explanation="被动：有"+str(amount)+"%几率抵抗昏睡状态"
		elif id.length()==7 and id.begins_with("6") and id.ends_with("99304") and grade>=1 and grade<=4:
			kind="atk";amount=[500,800,1000,1500][grade-1];explanation="被动：攻击力增加%d点"%amount
		elif id=="6199306":
			kind="def";amount=500;explanation="被动：防御属性提升500"
		elif id=="6199307":
			kind="mp";amount=1000;explanation="被动：法力值属性提升1000"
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
	var points=int(r.points);var rank=rank_for(points)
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
	return {"ok":true,"name":str(pet.name),"key":key,"uid":r.uid,"type":r.type,"record":r,"rank":rank,"score":rank+19 if rank>0 else 0,"points":points,"next_threshold":THRESHOLDS[rank] if rank<15 else MAX_POINTS,"skills":source_plan(r.type,rank),"next_skills":source_plan(r.type,rank+1),"available":available,"use":use,"gain":gain,"win_gain":win_gain,"house_available":home.points,"house_use":home_use,"house_signature":home.source,"house_note":str(home.get("error","")),"after_rank":next,"policy":cfg,"message":"本机实战修为及已核房屋精修同一余额；非原服水晶儿、红宠或在线领取。"}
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
	var out={"hp":0,"spd":0,"atk":0,"def":0,"mp":0,"sleep":0,"rank":v.rank,"points":v.points,"active":{},"auto_heal_below":int(v.policy.auto_heal_below)}
	var strongest={}
	for row in v.skills:
		var kind=row.get("effect","")
		if kind in ["hp","spd","sleep","atk","def","mp"]:out[kind]=maxi(out[kind],int(row.amount))
		elif kind=="heal" and (strongest.is_empty() or int(row.amount)>int(strongest.amount)):strongest=row
	# Stats scale separate from raw reference values; never stacks same family.
	for k in ["hp","spd","atk","def","mp"]:out[k]=roundi(out[k]*float(v.policy.stat_percent)/100.)
	if not strongest.is_empty():
		var cap=roundi(int(strongest.amount)*float(v.policy.heal_cap_percent)/100.)
		out.active[strongest.id]={"id":strongest.id,"name":strongest.name,"kind":"core_heal","rank":1,"target_kind":"ally","targets":1,"level":1,"cost":int(strongest.cost),"heal_cap":cap,"description":strongest.desc+"。本机实际治疗为缺失生命与折算上限的较小值。","route_proof":strongest.route_proof.duplicate(true)}
	return out
func apply_start(unit:Dictionary,p:Dictionary,key:String,pet:Dictionary)->Dictionary:
	var e=effects(p,key,pet)
	if e.is_empty():return {}
	unit.max_hp+=int(e.hp);unit.hp+=int(e.hp);unit.spd+=int(e.spd);unit.atk+=int(e.atk);unit.def+=int(e.def)
	unit.max_mp+=int(e.mp);unit.mp+=int(e.mp)
	unit.core_sleep_resist=e.sleep;unit.core_rank=e.rank;unit.core_auto_heal=int(e.auto_heal_below)
	return e.active.duplicate(true)
static func heal(sim,events:Array,actor:Dictionary,patient:Dictionary,row:Dictionary):
	# The source gives a maximum, not a lower amount equation; this is the
	# disclosed local full-missing-heal up to the configured original cap.
	var got=mini(int(patient.max_hp)-int(patient.hp),int(row.heal_cap))
	patient.hp+=maxi(0,got);sim._ev(events,"heal",actor.id,patient.id,row.id,maxi(0,got))
static func resists_sleep(sim,events:Array,attacker:Dictionary,target:Dictionary,spell:String)->bool:
	var pct=int(target.get("core_sleep_resist",0))
	if pct<=0 or sim.rng.randf()>=pct*.01:return false
	sim._ev(events,"resist",attacker.id,target.id,spell,0);events[-1].reason="内丹抗昏睡"
	return true
