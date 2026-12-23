extends RefCounted
## Two source-backed rank-1 pet arts. Official acquisition needs ascension I; learning offered
## in this independent game is an explicitly local alternative, never an ascension grant.
const Traits=preload("res://game/native_pet_traits.gd")
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const POLICY="res://rules/pet_art_lessons.json"
const OVERRIDE="user://pet_art_lessons.local.json"
const KEY="offline_pet_art_lesson"
const DEFINITIONS={"6101374":["200110","火云老道","101","化骨伤筋",500,"4"],"6101342":["211300","孙悟空","443","力斩千钧",900,"1"]}
const HINT="官网为飞升一阶神技。本机教学只授这只宠一级招式，不赋予飞升、星级或其它收益。"
var ranks=preload("res://game/pet_art_ranks.gd").new()
var monster_types={}
var rank_species_row=""
var path="";var rows={};var by_type={};var cfg={};var error=""
func bad(msg:String)->Dictionary:return {"ok":false,"message":msg}
func _policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not c is Dictionary:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ);if f==null or f.get_length()>16384:return {}
		var patch=JSON.parse_string(f.get_as_text());if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["allow_local_lesson","required_wins","silver_fee"]:return {}
		c.merge(patch,true)
	return c if c.size()==4 and c.get("schema")=="kx.pet-art-lesson/1" and c.get("allow_local_lesson") is bool and Role._exact_int(c.get("required_wins"),0,99999) and Role._exact_int(c.get("silver_fee"),0,1000000) else {}
func load_local(root_path:String)->Dictionary:
	ranks.grades={};ranks.policy={};rank_species_row=""
	path=root_path;rows={};by_type={};monster_types={};cfg=_policy();error=""
	if cfg.is_empty():error="教学配置不合法，未开放购买。"
	if not root_path.is_absolute_path():return bad("未载入本机客户端。")
	var helper=Traits.new();var db=helper.c;db.root_path=root_path;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if helper.blob("version.dat").get_string_from_ascii().strip_edges()!="5670":return bad("未识别的资料版本。")
	var seen={};var records={}
	for l in helper.blob("ini/monstertype.ini").get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false);if a.size()!=7:continue
		if a[0].is_valid_int() and a[2].is_valid_int() and int(a[2])>0:
			if seen.has(a[0]):records.erase(a[0])
			else:records[a[0]]=a[2]
			seen[a[0]]=true
	for sid in records.values():monster_types[sid]=true
	var species={};var sk_rows={};var statuses={}
	var pet_bytes=helper.blob("ini/EudemonType.ini");var utf=db._utf8_probe(pet_bytes)
	for l in pet_bytes.get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().split("\t",true)
		if a.size()<81 or a[0] not in ["200110","211300"]:continue
		var key=a[0];species[key]=[] if species.has(key) else [a[77],a[79],a[80]]
	var species_names={}
	for id in DEFINITIONS:
		var ident=DEFINITIONS[id][0];var count=0;var nm=""
		var off=0
		while off<pet_bytes.size():
			var end=pet_bytes.find(10,off);if end<0:end=pet_bytes.size()
			var prefix=(str(ident)+"\t").to_ascii_buffer()
			if pet_bytes.slice(off,mini(end,off+prefix.size()))==prefix:
				var raw=pet_bytes.slice(off,end);var a=db._decode(raw,utf).split("\t",true);if a.size()>1:nm=a[1];count+=1
				if str(ident)==ranks.TYPE:
					var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw);rank_species_row=ctx.finish().hex_encode()
			off=end+1
		if count==1:species_names[ident]=nm
	var desc=helper.sections(helper.blob("ini/MagicExplain.ini"),DEFINITIONS)
	var lines=helper.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if lines.is_empty():return bad("缺原术法表。")
	var head=lines[0].strip_edges().split("\t",true);var indices=[]
	for k in ["idType","uLevel","dwCostMp","strUsrOrPet","uTarget","uHitCount","dwCostHp","dwCostGp"]:
		if head.count(k)!=1:return bad("法术表头不符。")
		indices.append(head.find(k))
	for line in lines:
		var a=line.strip_edges().split("\t",true);if a.size()!=head.size():continue
		var id=a[indices[0]];if not DEFINITIONS.has(id) or a[indices[1]]!="1":continue
		sk_rows[id]=[] if sk_rows.has(id) else [a[indices[2]],a[indices[3]],a[indices[4]],a[indices[5]],a[indices[6]],a[indices[7]]]
	var st_lines=helper.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	for l in st_lines:
		var a=l.strip_edges().split("\t");if a.size()>=12 and a[0]=="610137401":statuses[a[0]]=[] if statuses.has(a[0]) else [a[9],a[10],a[11]]
	for id in DEFINITIONS:
		var v=DEFINITIONS[id];var sid=str(v[0]);var source=desc.get(id,{})
		if not monster_types.has(sid) or species.get(sid)!=[id,v[2],v[2]] or species_names.get(sid)!=v[1] or sk_rows.get(id)!=[str(v[4]),"E",v[5],"1","0","0"] or source.get("Name")!=v[3]:continue
		var plain=str(source.get("Explain1","")).replace(" ","").replace("，",",")
		var canonical=plain.trim_suffix("。").replace("（","(").replace("）",")")
		if id=="6101374" and (canonical!="消耗500点法力,使敌方2个目标受到伤害增加10%,持续2回合" or statuses.get("610137401")!=["2","化骨伤筋","受到伤害增加10%，持续2回合。"]):continue
		if id=="6101342" and canonical!="消耗900点法力,近身单体攻击造成140%的伤害,并且有20%几率使其眩晕2回合。(对怪眩晕40%几率)":continue
		rows[id]={"id":id,"level":1,"name":v[3],"description":str(source.Explain1)+" "+HINT,"target_kind":"enemy","targets":2 if id=="6101374" else 1,"hits":1,"cost":int(v[4]),"species_id":sid,"appearance":"monster_"+str(v[2])};by_type[sid]=id
	ranks.index(rows.get(ranks.ID,{}),desc.get(ranks.ID,{}),lines,st_lines)
	return {"ok":not rows.is_empty(),"count":rows.size(),"message":error if error!="" else "本机已核对 "+str(rows.size())+" 种一级飞升神技。"}
func _base_row(p:Dictionary)->Dictionary:
	var stamp=p.get(KEY);var sid=p.get("type_id")
	if not sid is String or not by_type.has(sid) or not stamp is Dictionary:return {}
	var id=by_type[sid]
	if stamp.size()!=4 or stamp.get("schema")!="kx.pet-art/local1" or stamp.get("type_id")!=sid or stamp.get("skill_id")!=id or not Role._exact_int(stamp.get("level"),1,1):return {}
	if p.has("avatar") and p.avatar!=rows[id].appearance:return {}
	return rows[id]
func pet_row(p:Dictionary)->Dictionary:
	return ranks.trained(_base_row(p),p)
func next_rank(p:Dictionary,key:String,ledger)->Dictionary:
	if not p.get("pets") is Dictionary or not p.get("created_role") is Dictionary:return bad("缺失正式角色与个体名册。")
	var pet=p.pets.get(key,{})
	if not pet is Dictionary or cfg.is_empty() or not cfg.allow_local_lesson:return bad("本机教学已关闭或名册有误。")
	if ledger==null or ledger.root_path!=path or not ledger.inspect(pet).get("ok",false):return bad("出生资料与当前本机来源不一致。")
	var q=ranks.offer(p,key,_base_row(pet))
	if q.ok:q.source_fingerprint=rank_species_row
	return q
func commit_rank(p:Dictionary,q:Dictionary,writer:Callable,ledger)->Dictionary:
	if not writer.is_valid() or not q.get("key") is String:return bad("保存不可用。")
	# Re-read the actual source and policy only when paying, never on UI redraw or per battle turn.
	var fresh=get_script().new();fresh.load_local(path)
	var now=fresh.next_rank(p,q.key,ledger)
	if not now.ok:return now
	if now!=q:return bad("本宠、战绩、学费或原资料变化，请重新预览。")
	var candidate=p.duplicate(true)
	candidate.gold=int(now.wallet)-int(now.fee)
	candidate.pets[now.key][ranks.KEY]={"v":ranks.V,"uid":now.uid,"skill":now.skill,"rank":now.rank}
	var saved=writer.call(candidate.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return bad("保存失败，未扣银或升阶。")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"persisted":true,"message":"这只火云老道的化骨伤筋已修至%d阶。"%now.rank}
func offer(p:Dictionary,key:String)->Dictionary:
	if cfg.is_empty() or not cfg.allow_local_lesson:return bad("本机未开启飞升神技教学。")
	if not p.get("pets") is Dictionary or not p.pets.get(key) is Dictionary:return bad("未选到已入册幻兽。")
	var pet:Dictionary=p.pets[key];var sid=pet.get("type_id")
	if not sid is String or not by_type.has(sid):return bad("没有这只幻兽的已核一级神技。")
	var row:Dictionary=rows[by_type[sid]]
	if pet.has("avatar") and pet.avatar!=row.appearance:return bad("物种和外观不匹配。")
	if pet.has(KEY):return bad("本宠已研习。" if not pet_row(pet).is_empty() else "本宠已有异常研习记录，未收取银两。")
	if not Role._exact_int(p.get("gold"),0,100000000) or not Role._exact_int(p.get("wins"),0,100000000):return bad("银两或战绩数据无效。")
	if int(p.wins)<int(cfg.required_wins):return bad("需普通战胜利≥%d场。"%int(cfg.required_wins))
	if int(p.gold)<int(cfg.silver_fee):return bad("需%d银两；目前余额不足。"%int(cfg.silver_fee))
	return {"ok":true,"skill":row.id,"key":key,"species":sid,"fee":int(cfg.silver_fee),"wallet":int(p.gold),"message":str(row.name)+" · "+str(row.cost)+"法力。"+HINT}
func learn(p:Dictionary,quote:Dictionary,writer:Callable)->Dictionary:
	if not writer.is_valid() or not quote.get("key") is String:return bad("保存不可用。")
	var now=offer(p,quote.key);if not now.ok:return now
	if now!=quote:return bad("名册、价格或余额有变，请重新预览。")
	var candidate=p.duplicate(true);candidate.gold=int(p.gold)-int(now.fee)
	candidate.pets[now.key][KEY]={"schema":"kx.pet-art/local1","type_id":now.species,"skill_id":now.skill,"level":1}
	var result=writer.call(candidate.duplicate(true));if not result is Dictionary or result.get("ok")!=true:return bad("未能保存，没扣钱也没学技。")
	p.clear();p.merge(candidate,true);return {"ok":true,"persisted":true,"message":"已学会本机体验版一级"+str(rows[now.skill].name)+"；该宠出征后在法术菜单使用。"}
static func incoming(v:Dictionary,n:int)->int:
	return roundi(float(n)*(1.+.01*int(v.get("hg_pct",10)))) if int(v.get("hg_turns",0))>0 else n
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,id:String,legal:Array,skill:Dictionary):
	if id=="6101374":
		var picks=[v.id];for uid in legal:
			if uid!=v.id and picks.size()<int(skill.get("targets",2)):picks.append(uid)
		for uid in picks:
			var victim:Dictionary=sim.units[uid]
			if preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,victim,id):continue
			victim.hg_turns=2
			var pct=int(skill.get("percent",10))
			if pct!=10:victim.hg_pct=pct
			else:victim.erase("hg_pct")
			sim._ev(e,"debuff",u.id,uid,id,2);e[-1].stat="incoming_damage";e[-1].percent=pct
		return
	# Use a normal-hit baseline once. Armor, guard and seeded damage rolls are local battle rules.
	if not sim._apply(e,u,v,id,maxi(1,roundi(1.40*sim._damage(u,v,1.0)))):return
	if v.hp<=0 or e.any(func(x):return x.kind=="revive" and x.target==v.id):return
	var mob=bool(v.get("original_monster_target",false))
	var chance=40 if mob else 20
	if sim.rng.randi_range(1,100)<=chance:
		if preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):
			e[-1].chance_pct=chance;return
		v.pet_stun=2;sim._ev(e,"stun",u.id,v.id,id,2)
	else:sim._ev(e,"resist",u.id,v.id,id)
	e[-1].chance_pct=chance
