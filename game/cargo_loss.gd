extends RefCounted
## Official transport death drops the cart cargo. Same-owner manual recovery is a local-only extension.
const R=preload("res://game/role_creation.gd")
const Move=preload("res://game/cargo_movement.gd")
const Raw=preload("res://game/raw_collection.gd")
const Tools=preload("res://game/production_tools.gd")
const Rest=preload("res://game/local_rest.gd")
const Source=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Sections=preload("res://game/wild_drill_sites.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const KEY="local_cargo_death_drops_v1"
const CFG="res://rules/cargo_loss.json";const OVER="user://cargo_loss.local.json"
const LIMIT=1024
static func no(s:String)->Dictionary:return {"ok":false,"changed":false,"message":s}
static func skip()->Dictionary:return {"ok":true,"changed":false,"message":""}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!="kx.cargo-loss/1":return {}
	var d=DirAccess.open("user://");if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>1024:return {}
		var raw=f.get_as_text();var o=JSON.parse_string(raw)
		if not o is Dictionary or o.is_empty():return {}
		for k in o:
			if k=="schema" or not c.has(k) or raw.count('"'+str(k)+'"')!=1:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.get("allow_self_recovery") is bool:return {}
	return c
static func map_ok(v)->bool:
	if not v is String or v.is_empty() or v.length()>64:return false
	for c in v.to_ascii_buffer():
		if not (c>=97 and c<=122 or c>=48 and c<=57 or c in [45,95]):return false
	return true
static func domain_ok(v)->bool:
	return v is String and v.is_valid_int() and str(int(v))==v and int(v)>0 and int(v)<=1000000000
static func coords_ok(c)->bool:
	return c is Array and c.size()==2 and R._exact_int(c[0],0,100000) and R._exact_int(c[1],0,100000)
static func battle_ok(v)->bool:return v is String and not v.is_empty() and v.length()<=160
static func cargo_units(c)->int:
	if not c is Dictionary or c.is_empty() or c.size()>Move.KEYS.size():return 0
	var total=0
	for k in c:
		if k not in Move.KEYS or not R._exact_int(c[k],1,25000):return 0
		total+=int(c[k])
	return total if total<=25000 else 0
static func cart_max(id:String)->int:
	if not Move.cart_id(id):return 0
	return int(Tools.CAPACITY[int(id.substr(3,2))-1][int(id.right(1))])
static func cart_uid(p:Dictionary,id:String)->String:
	if not Move.cart_id(id) or not Move.cart_record(p,id):return ""
	var r=p.get(Tools.KEY,{}).get("families",{}).get("840",{})
	return str(r.uid) if not r.is_empty() and Tools.digest(r.get("uid")) else "legacy_840010" if id=="840010" else ""
static func cart_proof(id,uid)->bool:
	return id is String and Move.cart_id(id) and uid is String and (Tools.digest(uid) or id=="840010" and uid=="legacy_840010")
static func inspect(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	var l=p.get(KEY,{"v":1,"owner":owner,"entries":[]})
	if owner=="" or not l is Dictionary or l.size()!=3 or not R._exact_int(l.get("v"),1,1) or l.get("owner")!=owner or not l.get("entries") is Array or l.entries.size()>LIMIT:return {}
	var seen={};var ix=0
	for d in l.entries:
		ix+=1
		if not d is Dictionary or d.size()!=16 or not R._exact_int(d.get("n"),ix,ix) or not battle_ok(d.get("battle_id")) or seen.has(d.battle_id) or not map_ok(d.get("map")) or not domain_ok(d.get("domain")) or not coords_ok(d.get("cell")) or not Tools.digest(d.get("map_sha")) or not Tools.digest(d.get("table_sha")) or not Tools.digest(d.get("raw_source")) or not cart_proof(d.get("vehicle"),d.get("vehicle_uid")) or not R._exact_int(d.get("death_at"),1,Rest.MAX_TIME):return {}
		var units=cargo_units(d.get("cargo"))
		if units<=0 or units>cart_max(d.vehicle) or d.get("state") not in ["ground","picked"]:return {}
		if d.state=="ground":
			if d.get("pickup_vehicle")!="" or d.get("pickup_uid")!="" or not R._exact_int(d.get("picked_at"),0,0):return {}
		elif not cart_proof(d.get("pickup_vehicle"),d.get("pickup_uid")) or not R._exact_int(d.get("picked_at"),int(d.death_at),Rest.MAX_TIME) or units>cart_max(d.pickup_vehicle):return {}
		seen[d.battle_id]=true
	return l
static func source_map(root:String,extra:String,map:String,known:String="")->Dictionary:
	if not map_ok(map) or (known!="" and not domain_ok(known)):return {}
	var r=Source.new();r.open(root,extra)
	var v=r.locate("version.dat");var table=r.locate("ini/GameMap.dat");var path=r.locate("map/map/"+map+".dmap")
	if v=="" or table=="" or path=="":return {}
	var vf=FileAccess.open(v,FileAccess.READ);if vf==null or vf.get_length()>128 or vf.get_as_text().strip_edges()!="5670":return {}
	var tf=FileAccess.open(table,FileAccess.READ);if tf==null or tf.get_length()>8388608:return {}
	var data=tf.get_buffer(tf.get_length());if data.size()!=tf.get_length() or data.has(0):return {}
	var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var all=Sections.new()._sections(c._decode(data,c._utf8_probe(data)).trim_prefix("\uFEFF"));var seen={};var matches=[]
	var wanted="map/map/"+map+".dmap"
	for row in all:
		if not domain_ok(row.get("name")):continue
		seen[row.name]=int(seen.get(row.name,0))+1
		if not row.invalid and str(row.get("file","")).replace("\\","/").to_lower()==wanted:matches.append(row.name)
	if known=="":
		if matches.size()!=1:return {}
		known=matches[0]
	if not known in matches or seen.get(known,0)!=1:return {}
	var f=FileAccess.open(path,FileAccess.READ);if f==null or f.get_length()>128*1024*1024:return {}
	var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(data);var table_sha=hc.finish().hex_encode()
	var sha=FileAccess.get_sha256(path)
	if not Tools.digest(sha) or FileAccess.get_sha256(table)!=table_sha:return {}
	return {"map":map,"domain":known,"map_sha":sha,"table_sha":table_sha}
static func world_proof(w,root:String,extra:String,needs_stationary:bool=true)->Dictionary:
	if not is_instance_valid(w):return {}
	var s=w.state();var cell=s.get("cell")
	if not s.get("external",false) or s.get("tour",false) or not coords_ok(cell) or s.get("jumping",false) or s.get("sword_flying",false) or not R._exact_int(s.get("tile_references"),1,1000000) or s.get("tile_present")!=s.get("tile_references"):return {}
	if needs_stationary and (s.get("steps_left",1)!=0 or s.get("engaged",true)):return {}
	if not w.is_reachable_cell(Vector2i(int(cell[0]),int(cell[1]))):return {}
	var p=source_map(root,extra,str(s.map),str(s.get("known_travel_domain","")))
	if p.is_empty() or p.map_sha!=w._loaded_dmap:return {}
	p.cell=[int(cell[0]),int(cell[1])]
	return p
static func capture(p:Dictionary,w,root:String,extra:String,snap:Dictionary,max_rounds:int)->Dictionary:
	var cfg=config();var s=Move.status(p)
	if cfg.is_empty() or not cfg.enabled or not s.ok or not s.loaded or s.vehicle=="" or Rest.owner(p)=="" or not battle_ok(snap.get("battle_id")) or not R._exact_int(max_rounds,1,10000):return {}
	var l=inspect(p);if l.is_empty() or l.entries.size()>=LIMIT:return {}
	var a=world_proof(w,root,extra)
	if a.is_empty():return {}
	var uid=cart_uid(p,s.vehicle);if uid=="":return {}
	return {"battle_id":snap.battle_id,"owner":Rest.owner(p),"where":a,"raw_source":p[Raw.KEY].source,"cargo":p[Raw.KEY].cargo.duplicate(true),"vehicle":s.vehicle,"vehicle_uid":uid,"max_rounds":max_rounds,"config":cfg}
static func actual_death(p:Dictionary,snap:Dictionary,max_rounds:int)->bool:
	if snap.get("result")!="lose" or not R._exact_int(snap.get("round"),0,max_rounds) or not snap.get("units") is Array or snap.units.is_empty():return false
	var r=R.get_role(p);if r.is_empty():return false
	if snap.has("yuanying") and (not snap.yuanying is Dictionary or snap.yuanying.get("active")!="hero"):return false
	var owner_seen=0;var allies=0
	for u in snap.units:
		if not u is Dictionary:return false
		if u.get("side")!="ally":continue
		allies+=1
		if not R._exact_int(u.get("hp"),0,0):return false
		if u.get("id")=="hero1":
			if u.get("name")!=r.name or u.get("source_appearance")!=r.avatar or u.get("source_type")=="yuan":return false
			owner_seen+=1
	return owner_seen==1 and allies>0
static func stage(p:Dictionary,snap:Dictionary,entry:Dictionary,root:String,extra:String,wrec:Dictionary)->Dictionary:
	if entry.is_empty():return skip()
	if entry.size()!=9 or not battle_ok(entry.get("battle_id")) or not entry.get("where") is Dictionary or not R._exact_int(entry.get("max_rounds"),1,10000) or not Tools.digest(entry.get("raw_source")) or cargo_units(entry.get("cargo"))<=0 or not cart_proof(entry.get("vehicle"),entry.get("vehicle_uid")):return no("落货前置原始状态不完整，原货不动。")
	var map_=entry.where
	if map_.size()!=5 or not map_ok(map_.get("map")) or not domain_ok(map_.get("domain")) or not coords_ok(map_.get("cell")) or not Tools.digest(map_.get("map_sha")) or not Tools.digest(map_.get("table_sha")):return no("落货地图源不完整，原货不动。")
	if not actual_death(p,snap,int(entry.max_rounds)):return skip()
	var c=config()
	if c.is_empty() or not c.enabled or c!=entry.get("config"):return skip()
	if entry.get("owner")!=Rest.owner(p) or entry.get("battle_id")!=snap.get("battle_id") or snap.battle_id in p.get("claimed",[]):return no("胜败票或所属不一致，原货保留。")
	var ledger=inspect(p)
	if ledger.is_empty():return no("原落货记录无效，保留车载。")
	for d in ledger.entries:
		if d.battle_id==snap.battle_id:return {"ok":true,"changed":false,"message":"本场实际死亡落货已登记；不会重复。"}
	if ledger.entries.size()>=LIMIT:return no("落货账已满，保留旧车载。")
	var a=entry.where
	if wrec.get("map")!=a.map or not Compare.same_data(wrec.get("cell"),a.cell):return no("本场原脚格已变，保留车载。")
	var known=str(wrec.get("logical_arrival",""))
	if known!="" and known!=a.domain:return no("本场原逻辑域已变，保留车载。")
	var where=source_map(root,extra,a.map,a.domain)
	if where.is_empty() or where.map_sha!=a.map_sha or where.table_sha!=a.table_sha:return no("原地图源或语义域已变，保留车载。")
	var s=Move.status(p);if not s.ok or not s.loaded or s.vehicle!=entry.vehicle or cart_uid(p,s.vehicle)!=entry.vehicle_uid or not Compare.same_data(p[Raw.KEY].cargo,entry.cargo) or p[Raw.KEY].source!=entry.raw_source:return no("真实车载记录已变；原货保留。")
	var raw=Raw.new()
	if not raw.prepare(root,true) or not raw.fresh():return no("原采集资料未核；原货保留。")
	var st=raw.ledger(p);var now=Rest.now()
	if st.is_empty() or not Compare.same_data(st.cargo,entry.cargo) or not R._exact_int(now,int(st.last),Rest.MAX_TIME):return no("源车载或时钟无效，原货保留。")
	var q=p.duplicate(true);var l=ledger.duplicate(true)
	var d={"n":l.entries.size()+1,"battle_id":snap.battle_id,"map":a.map,"domain":a.domain,"cell":a.cell.duplicate(),"map_sha":a.map_sha,"table_sha":a.table_sha,"raw_source":st.source,"cargo":st.cargo.duplicate(true),"vehicle":s.vehicle,"vehicle_uid":entry.vehicle_uid,"state":"ground","death_at":now,"pickup_vehicle":"","pickup_uid":"","picked_at":0}
	l.entries.append(d);q[KEY]=l;st.cargo={};st.last=now;q[Raw.KEY]=st
	if inspect(q).is_empty() or raw.ledger(q).is_empty():return no("候选落货守恒检查失败，原货保留。")
	return {"ok":true,"changed":true,"profile":q,"drop":d,"message":"本人真实败战死亡，原车载%d单位已登记地面；返回实际格点可自行确认拾取。"%cargo_units(d.cargo)}
static func pending(p:Dictionary)->Array:
	var l=inspect(p);var out=[]
	if l.is_empty():return out
	for d in l.entries:
		if d.state=="ground":out.append(d.duplicate(true))
	return out
static func matching(d:Dictionary,proof:Dictionary,at_cell:bool=true)->bool:
	return not proof.is_empty() and d.get("map")==proof.get("map") and d.get("domain")==proof.get("domain") and d.get("map_sha")==proof.get("map_sha") and d.get("table_sha")==proof.get("table_sha") and (not at_cell or Compare.same_data(d.get("cell"),proof.get("cell")))
static func pickup(p:Dictionary,number:int,proof:Dictionary,raw)->Dictionary:
	var cfg=config();var l=inspect(p)
	if cfg.is_empty() or not cfg.allow_self_recovery:return no("本机自拾已关闭；地面原货继续保留。")
	if l.is_empty() or number<1 or number>l.entries.size():return no("原落货凭证不存在或异常。")
	var d=l.entries[number-1]
	if d.state!="ground" or not matching(d,proof,true):return no("需在确切原图、原逻辑域、原落货脚格，且未领取。")
	if raw==null or not raw.fresh():return no("原采集资料已变，地面货保留。")
	var st=raw.ledger(p);var now=Rest.now();var s=Move.status(p)
	if st.is_empty() or st.source!=d.raw_source or not s.ok or s.vehicle=="" or not R._exact_int(now,maxi(int(st.last),int(d.death_at)),Rest.MAX_TIME):return no("需真实有效运输车、相同原料来源与时钟；地面货保留。")
	var total=cargo_units(d.cargo);var uid=cart_uid(p,s.vehicle)
	if uid=="" or raw.capacity(p)-raw.cargo_total(st)<total:return no("真实运输车剩余容量不足%d；不部分领、不丢原料。"%total)
	var a=p.duplicate(true);var next=l.duplicate(true);var rec=next.entries[number-1];rec.state="picked";rec.pickup_vehicle=s.vehicle;rec.pickup_uid=uid;rec.picked_at=now
	for k in d.cargo:st.cargo[k]=int(st.cargo.get(k,0))+int(d.cargo[k])
	st.last=now;a[KEY]=next;a[Raw.KEY]=st
	if inspect(a).is_empty() or raw.ledger(a).is_empty():return no("候选拾取账未核；地面货保留。")
	return {"ok":true,"changed":true,"profile":a,"units":total,"message":"实际拾回原车载%d单位；同一地面记录只可领一次。"%total}
