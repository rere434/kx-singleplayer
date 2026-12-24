extends RefCounted
## Optional, read-only-to-gameplay records. Append inside already-permitted writes only.
## Never unlock a pet or award anything. Older/malformed records are not backfilled or rewritten.
const KEY="local_pet_journal"
const Role=preload("res://game/role_creation.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const LIMIT=512
const SPEC={"100110":["10033","monster_400"],"401800":["10007","monster_480"],"200110":["10022","monster_101"]}
const PARK=preload("res://game/school_park_rules.gd")
const MAPS={"southgate":"南门","hou-pk01":"演武场"}
static func text_ok(v,max_n:int=160)->bool:return v is String and not v.is_empty() and v.length()<=max_n
static func egg_digits(s,n:int)->bool:
	if not s is String or s.is_empty() or s.length()>n:return false
	for c in s.to_ascii_buffer():
		if c<48 or c>57:return false
	return true
static func proof(pet:Dictionary)->Dictionary:
	var b=pet.get("birth6");var a=b.get("acquired") if b is Dictionary else null
	if not a is Dictionary or not text_ok(a.get("receipt"),256):return {}
	var sid=pet.get("type_id")
	if a.get("route")=="local_egg_hatch":
		var serial=str(a.receipt).trim_prefix("egg:hatched_")
		var egg=a.get("egg_item_id")
		var avatar=str(pet.get("avatar",""))
		if not egg_digits(sid,8) or not egg_digits(egg,9) or pet.get("origin")!="local_egg_hatch" or not avatar.begins_with("monster_") or not egg_digits(avatar.trim_prefix("monster_"),4) or a.get("type_id")!=sid or a.get("avatar")!=avatar or not str(a.receipt).begins_with("egg:hatched_") or not egg_digits(serial,9) or int(serial)<1 or int(serial)>100000000:return {}
		if a.has("egg_binding"):
			if not text_ok(a.egg_binding,64) or str(a.egg_binding).length()!=64:return {}
		elif not (sid=="100110" and egg=="10100110" and avatar=="monster_400"):return {}
		return {"route":"local_egg_hatch","egg_item":egg,"receipt":a.receipt,"where":""}
	if a.get("route")=="original_quest_6133":
		var receipt=str(a.get("receipt",""));var token=receipt.trim_prefix("cultivation-6133:")
		if sid!="402100" or a.size()!=4 or a.get("type_id")!=sid or a.get("avatar")!="monster_401" or pet.get("avatar")!="monster_401" or pet.get("origin")!="original_quest_6133" or not receipt.begins_with("cultivation-6133:") or token.length()!=64 or not token.is_valid_hex_number() or token!=token.to_lower():return {}
		return {"route":"original_quest_6133","receipt":receipt,"where":"百灵山","source":"original_quest_reward"}
	if a.get("route")=="local_ascension_monkey":
		var receipt=str(a.get("receipt",""));var token=receipt.trim_prefix("asc-monkey:")
		if sid!="211300" or a.size()!=4 or a.get("type_id")!=sid or a.get("avatar")!="monster_443" or pet.get("avatar")!="monster_443" or pet.get("origin")!="local_ascension_monkey" or not receipt.begins_with("asc-monkey:") or token.length()!=64 or not token.is_valid_hex_number() or token!=token.to_lower():return {}
		return {"route":"local_ascension_monkey","receipt":receipt,"where":"本机飞升领取","source":"historical_reward"}
	if a.get("route")=="local_school_park":
		for q in PARK.PARK.values():
			if sid!=q[4]:continue
			var f=str(a.receipt).split(":",true)
			if a.size()!=5 or f.size()!=4 or f[0]!="school-park" or f[1]!=q[1] or not PARK.hex(f[2]) or f[3]!=sid or a.get("type_id")!=sid or a.get("monster_id")!=q[7] or a.get("avatar")!="monster_"+q[6] or pet.get("avatar")!=a.avatar or pet.get("origin")!=a.route or pet.get("name")!=q[5] or pet.get("manifested_variant")!="local_native_ordinary":return {}
			return {"route":a.route,"monster":q[7],"receipt":a.receipt,"where":"后山·"+q[0]}
		return {}
	if not SPEC.has(sid):return {}
	var check:Array=SPEC[sid]
	if a.get("type_id")!=sid or a.get("monster_id")!=check[0] or a.get("avatar")!=check[1] or pet.get("avatar")!=check[1]:return {}
	var route=a.get("route");var receipt:String=a.receipt;var where=""
	match route:
		"ordinary_local":
			var f=receipt.split(":",true)
			if f.size()!=5 or f[0]!="ordinary" or f[2].is_empty() or f[3] not in ["enemy1","enemy2"] or f[4]!=sid or ((sid=="200110" and f[1]!="hou-pk01") or (sid!="200110" and f[1]!="southgate")) or pet.get("origin")!="ordinary_local":return {}
			where=MAPS[f[1]]
		"training":
			if sid!="200110" or not receipt.begins_with("cap-"):return {}
		"bamboo_field_contract":
			if sid!="200110" or receipt!="kx-field:202:10022:v1":return {}
			where="竹林"
		"contract":
			if sid not in ["100110","401800"] or not receipt.begins_with("tame-"+sid+"-"):return {}
		_:return {}
	return {"route":route,"monster":check[0],"receipt":receipt,"where":where}
static func fresh()->Dictionary:return {"version":1,"seen":{},"individuals":{}}
static func valid(j)->bool:
	if not j is Dictionary or j.size()!=3 or j.get("version")!=1 or not j.get("seen") is Dictionary or not j.get("individuals") is Dictionary or j.seen.size()>LIMIT or j.individuals.size()>LIMIT:return false
	for sid in j.seen:
		var s=j.seen[sid]
		if not text_ok(sid,12) or not sid.is_valid_int() or not s is Dictionary or s.size()!=4 or not text_ok(s.get("name"),80) or not text_ok(s.get("avatar"),32) or not text_ok(s.get("fp"),64) or s.get("source") not in ["settled","captured"]:return false
	for uid in j.individuals:
		var r=j.individuals[uid]
		if not text_ok(uid) or not r is Dictionary or r.size()!=11 or not text_ok(r.get("key")) or not text_ok(r.get("type"),12) or not text_ok(r.get("name"),80) or not text_ok(r.get("fp"),64) or not r.get("born") is Dictionary or r.born.size()!=6 or not r.get("released") is bool or not r.get("entered") is bool or not Role._exact_int(r.get("wins"),0,100000000) or not Role._exact_int(r.get("earned"),0,2100000000) or not r.get("acq") is Dictionary or not r.get("created") is bool:return false
		for k in Birth.Keys:
			if not Role._exact_int(r.born.get(k),0,100000):return false
		var a=r.acq
		var egg=a.get("route")=="local_egg_hatch"
		if egg:
			var rec=str(a.get("receipt",""));var sn=rec.trim_prefix("egg:hatched_")
			if a.size()!=4 or not egg_digits(r.type,8) or not egg_digits(a.get("egg_item"),9) or a.get("where")!="" or not rec.begins_with("egg:hatched_") or not egg_digits(sn,9) or int(sn)<1:return false
		elif a.get("route")=="original_quest_6133":
			var fake={"origin":a.route,"type_id":r.type,"avatar":"monster_401","birth6":{"acquired":{"route":a.route,"type_id":r.type,"avatar":"monster_401","receipt":a.get("receipt","")}}}
			if r.type!="402100" or uid!="cult-fox-"+str(a.get("receipt","")).trim_prefix("cultivation-6133:") or proof(fake)!=a:return false
		elif a.get("route")=="local_ascension_monkey":
			var fake={"origin":a.route,"type_id":r.type,"avatar":"monster_443","birth6":{"acquired":{"route":a.route,"type_id":r.type,"avatar":"monster_443","receipt":a.get("receipt","")}}}
			if r.type!="211300" or uid!="asc-monkey-"+str(a.get("receipt","")).trim_prefix("asc-monkey:") or proof(fake)!=a:return false
		elif a.get("route")=="local_school_park":
			if not uid.begins_with("caught-") or not PARK.hex(uid.substr(7)) or not str(r.key).begins_with("captured_"):return false
			var yes=false
			for q in PARK.PARK.values():
				if r.type!=q[4] or r.name!=q[5]:continue
				var fake={"origin":a.route,"type_id":r.type,"name":r.name,"avatar":"monster_"+q[6],"manifested_variant":"local_native_ordinary","birth6":{"acquired":{"route":a.route,"type_id":r.type,"avatar":"monster_"+q[6],"monster_id":q[7],"receipt":a.get("receipt","")}}}
				yes=proof(fake)==a
			if not yes:return false
		elif not a.is_empty() and (a.size()!=4 or a.get("route") not in ["ordinary_local","training","bamboo_field_contract","contract"] or not SPEC.has(r.type) or a.get("monster")!=SPEC[r.type][0] or not text_ok(a.get("receipt"),256) or a.get("where") not in ["","南门","演武场","竹林"]):return false
		if r.created!=a.is_empty():return false
		if not a.is_empty() and not egg and a.get("route") not in ["local_ascension_monkey","original_quest_6133","local_school_park"]:
			var fake={"origin":a.route,"type_id":r.type,"avatar":SPEC[r.type][1],"birth6":{"acquired":{"route":a.route,"type_id":r.type,"avatar":SPEC[r.type][1],"monster_id":a.get("monster",""),"egg_item_id":a.get("egg_item",""),"receipt":a.receipt}}}
			if proof(fake)!=a:return false
	return true
static func copy_for_write(p:Dictionary,ledger)->Dictionary:
	if Role.get_role(p).is_empty() or ledger==null or ledger.version!="5670" or ledger.rows.is_empty():return {}
	var j=p.get(KEY,fresh())
	return j.duplicate(true) if valid(j) else {}
static func individual(pet:Dictionary,key:String,ledger,released:bool)->Dictionary:
	if ledger==null:return {}
	var b=ledger.inspect(pet)
	if not b.get("ok",false):return {}
	var a=proof(pet)
	return {"uid":b.uid,"record":{"key":key,"type":pet.type_id,"name":str(pet.get("name","")),"fp":pet.birth6.row_sha256,"born":b.born,"acq":a,"released":released,"entered":false,"wins":0,"earned":0,"created":a.is_empty()}}
static func put(j:Dictionary,pet:Dictionary,key:String,ledger,released:bool)->Dictionary:
	var item=individual(pet,key,ledger,released)
	if item.is_empty():return {}
	var uid=item.uid;var r=item.record
	if j.individuals.has(uid):
		var old=j.individuals[uid]
		if old.type!=r.type or old.fp!=r.fp or old.born!=r.born or old.acq!=r.acq:return {}
		old.key=key;old.released=old.released or released
		return old
	if j.individuals.size()>=LIMIT:return {}
	j.individuals[uid]=r
	return j.individuals[uid]
static func see(j:Dictionary,u:Dictionary,ledger,kind:String)->void:
	var sid=u.get("source_type");var row=ledger.rows.get(sid,{})
	if row.is_empty() or u.get("side")!="enemy" or u.get("source_pet_id")!="" or not u.get("original_monster_target",false) or row.name!=u.get("name") or not str(u.get("source_appearance","")).begins_with("monster_"):return
	if j.seen.has(sid) or j.seen.size()>=LIMIT:return
	j.seen[sid]={"name":row.name,"avatar":u.source_appearance,"fp":row.fingerprint,"source":kind}
static func participants(p:Dictionary,snap:Dictionary)->Array:
	var keys=[]
	for u in snap.get("units",[]):
		if not u is Dictionary or u.get("side")!="ally" or not u.get("id") in ["pet1","pet2"]:continue
		var k=u.get("source_pet_id")
		if p.pets.has(k) and p.pets[k].get("type_id")==u.get("source_type") and not k in keys:keys.append(k)
	# M17 validated relief participants include pets actually entered, even returned or fallen.
	for k in snap.get("relief_participants",[]):
		if p.pets.has(k) and not k in keys:keys.append(k)
	return keys
static func record_encounter(j:Dictionary,p:Dictionary,snap:Dictionary,ledger,kind:String,awards:Dictionary={}) -> void:
	for u in snap.get("units",[]):
		if u is Dictionary:see(j,u,ledger,kind)
	for key in participants(p,snap):
		var r=put(j,p.pets[key],str(key),ledger,true)
		if r.is_empty():continue
		r.entered=true
		if kind=="settled":r.wins=mini(100000000,int(r.wins)+1);r.earned=mini(2100000000,int(r.earned)+maxi(0,int(awards.get(key,0))))
static func captured(p:Dictionary,snap:Dictionary,key:String,ledger)->void:
	var j=copy_for_write(p,ledger)
	if j.is_empty():return
	var pet=p.get("capture",{}).get("cages",{}).get(key,{}).get("pet",{})
	if not put(j,pet,key,ledger,false).is_empty():
		record_encounter(j,p,snap,ledger,"captured")
		if valid(j):p[KEY]=j
static func released(p:Dictionary,key:String,ledger)->void:
	var j=copy_for_write(p,ledger)
	if j.is_empty() or not p.pets.has(key):return
	var r=put(j,p.pets[key],key,ledger,true)
	if not r.is_empty() and valid(j):p[KEY]=j
static func settled(p:Dictionary,snap:Dictionary,ledger,awards:Dictionary)->void:
	var j=copy_for_write(p,ledger)
	if j.is_empty() or snap.get("result")!="win" or not snap.get("battle_id") in p.get("claimed",[]):return
	record_encounter(j,p,snap,ledger,"settled",awards)
	if valid(j):p[KEY]=j
static func authority(rec:Dictionary,ledger)->bool:
	if ledger==null or ledger.version!="5670" or not ledger.rows.has(rec.get("type")) or ledger.rows[rec.type].fingerprint!=rec.get("fp"):return false
	var bounds:Dictionary=ledger.rows[rec.type].bounds
	if rec.has("born"):
		for k in Birth.Keys:
			if not Role._exact_int(rec.born.get(k),bounds[k][0],bounds[k][1]):return false
	return true
static func project(p:Dictionary,ledger)->Dictionary:
	var raw=p.get(KEY,fresh());var intact=valid(raw);var j=raw if intact else fresh()
	var out=[];var used={};var seen=[]
	for sid in j.seen:
		var r=j.seen[sid].duplicate(true);r.type=sid;r.verified=authority(r,ledger);seen.append(r)
	var home_record=p.get("singleplayer_home",{});var held=home_record.get("pets",{}) if home_record is Dictionary else {}
	var sealed={}
	var marks=preload("res://game/addition_state.gd").inspect(p)
	for id in marks.get("pieces",{}):
		var seal=marks.pieces[id].get("seal",{})
		if not seal.is_empty():sealed["装备#"+str(marks.pieces[id].uid)]=seal.pet
	var school=p.get("local_pet_classroom_v1",{})
	var studying=school.get("active",{}) if school is Dictionary else {}
	var barracks=p.get("local_pet_barracks_v1",{})
	var stationed=barracks.get("stationed",{}) if barracks is Dictionary else {}
	var city=p.get("local_city_pet_keeper_v1",{});var keept=city.get("pets",{}) if city is Dictionary else {}
	for sid in ["cage","roster","home","sealed","classroom","barracks","city"]:
		var pets=p.get("capture",{}).get("cages",{}) if sid=="cage" else (p.get("pets",{}) if sid=="roster" else (held if sid=="home" else (sealed if sid=="sealed" else (studying if sid=="classroom" else stationed))))
		if sid=="city":pets=keept
		if not pets is Dictionary:continue
		for k in pets:
			var q=pets[k]
			if sid in ["cage","classroom","barracks"]:q=q.get("pet",{}) if q is Dictionary else {}
			if not q is Dictionary:continue
			var x=individual(q,str(k),ledger,sid!="cage")
			var r={"key":str(k),"type":str(q.get("type_id","")),"name":str(q.get("name","未命名")),"born":{},"acq":{},"released":sid!="cage","entered":false,"wins":0,"earned":0}
			var uid="unverified:"+sid+":"+str(k);var ok=not x.is_empty()
			if ok:
				uid=x.uid;r.merge(x.record,true)
				var stored=j.individuals.get(uid,{})
				if not stored.is_empty() and stored.type==r.type and stored.born==r.born and stored.acq==r.acq and stored.fp==r.fp:r.merge(stored,true)
				r.released=sid!="cage";r.current=q.birth6.current.duplicate(true)
			if used.has(uid):
				var first=out[used[uid]]
				first.verified=false;first.entered=false;first.wins=0;first.earned=0;first.acq={}
				r.entered=false;r.wins=0;r.earned=0;r.acq={};ok=false;uid="duplicate:"+sid+":"+str(k)
			used[uid]=out.size();r.key=str(k);r.uid=uid;r.verified=ok;r.location=sid;r.level=int(q.get("level",0));r.xp=int(q.get("xp",0));r.deployed=q.get("deployed",false);r.deputy=int(q.get("relief_deputy")) if Role._exact_int(q.get("relief_deputy"),1,2) else 0;r.first_echelon=int(q.get("relief_first_echelon",0)) if Role._exact_int(q.get("relief_first_echelon"),1,9) else 0;out.append(r)
	for uid in j.individuals:
		if used.has(uid):continue
		var r=j.individuals[uid].duplicate(true);r.uid=uid;r.verified=authority(r,ledger);r.location="archive";r.deployed=false;r.deputy=0;out.append(r)
	# Only source-validated ordinary acquisitions prove an actual wild sighting. An own/loaned pet doesn't.
	for r in out:
		if r.verified and r.acq.get("route")=="ordinary_local" and not seen.any(func(s):return s.type==r.type and s.verified):
			seen.append({"type":r.type,"name":r.name,"source":"captured","verified":true,"avatar":SPEC[r.type][1]})
	seen.sort_custom(func(a,b):return a.type<b.type);out.sort_custom(func(a,b):return (a.location+a.key)<(b.location+b.key))
	return {"seen":seen,"individuals":out,"intact":intact,"full":j.individuals.size()>=LIMIT or j.seen.size()>=LIMIT}
static func tag(r:Dictionary)->String:
	if r.location=="cage":return "笼中"
	if r.location=="city":return "仙隐城公共幻兽仓库"
	if r.location=="home":return "房屋仓库"
	if r.location=="classroom":return "幻兽课堂托管"
	if r.location=="barracks":return "幻兽兵营驻扎"
	if r.location=="sealed":return "已封印 · "+str(r.key)
	if r.location=="archive":return "已不在当前名册" if r.released else "曾入笼"
	if r.deployed:return "当前出征"
	if r.deputy>0:return "第%d候补"%r.deputy
	if r.get("first_echelon",0)>0:return "第一梯队 %d"%r.first_echelon
	return "储备"
static func route_text(r:Dictionary)->String:
	if not r.verified:return "来源待核验（旧档或资料缺失／冲突）"
	match r.acq.get("route",""):
		"ordinary_local":return "实抓 · "+r.acq.where+"普通战"
		"training":return "捕兽演练所得"
		"bamboo_field_contract":return "竹林安抚委托所得"
		"contract":return "驯兽委托所得"
		"local_egg_hatch":return "本机原蛋孵化所得 · 非野捕"
		"original_quest_6133":return "原6133任务实领10星秘色狐 · 非野捕"
		"local_ascension_monkey":return "本机飞升领取（历史孙悟空奖励的独立0星替代） · 非野捕"
	return "本机出生；没有捕捉收据"
static func six(r:Dictionary)->String:
	if not r.verified:return "出生六维未获核验，不反推"
	var a=[]
	for k in Birth.Keys:
		var v=int(r.born[k]);var c=int(r.get("current",r.born).get(k,v))
		a.append(Birth.Titles[k]+" "+str(v)+("→"+str(c) if c!=v else ""))
	return " · ".join(a.slice(0,3))+"\n"+" · ".join(a.slice(3,6))
static func detail(r:Dictionary)->String:
	if r.is_empty():return "没有选中个体"
	var s=str(r.name)+"　"+tag(r)+"\n"+route_text(r)
	if r.verified and not r.acq.is_empty():
		if r.acq.get("route")=="local_egg_hatch":s+="　｜　蛋物品 "+str(r.acq.egg_item)
		elif r.acq.get("route")=="original_quest_6133":s+="　｜　本人原6133实际两凝神晶奖励"
		elif r.acq.get("route")=="local_ascension_monkey":s+="　｜　真实高级地仙三次履历 · 非原40星发放"
		else:s+="　｜　怪物 "+str(r.acq.get("monster","未核"))
	s+="\n物种 "+r.type+" · 个体 "+r.key
	if r.verified:s+=" · "+str(r.uid).sha256_text().left(8)
	s+="\n"+six(r)
	if r.location=="roster":s+="\nLv.%d · 当前经验 %d"%[r.level,r.xp]
	s+="\n"+("有实战出阵记录 · 已结算胜场 %d · 记录经验 +%d"%[r.wins,r.earned] if r.verified and r.entered else "尚无存档实战收据（旧档历史未知）")
	if r.acq.get("route")=="ordinary_local":s+="\n来源是本机可收服配置，非官服刷新/可捕证明"
	return s
