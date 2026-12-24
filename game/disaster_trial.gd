extends RefCounted
## Nine independent, no-award battles; source wave composition is guidance,
## not an authenticated original server instance/ascension contract.
const Source=preload("res://game/disaster_source.gd")
const Pool=preload("res://game/source_encounters.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Safe=preload("res://runtime/local_path.gd")
const Formation=preload("res://game/local_battle_formation.gd")
const Capture=preload("res://game/capture_system.gd")
const Care=preload("res://game/pet_care.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Vital=preload("res://game/vital_draughts.gd")
const CONFIG="res://rules/disaster_trial.json"
const LOCAL="user://disaster_trial.local.json"
const MODES={"original":"原候选九战预演","practice":"本机九战演武"}
const STAT=["hp","mp","atk","def","spd"]
const KINDS=["soldier","king","final"]
var root_path=""
var cfg={}
var source_rows={}
var missing=[]
var verified_rosters={}
var source_stamps={}
var verifier
var frozen_book
var team={}
var expected_pets={}
var mode=""
var sim
var index=-1
var completed=0
var state="unprepared"
var seed_=0
var wave={}
var history=[]
var message=""
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func policy(override_path:String=LOCAL)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not d is Dictionary or d.get("schema")!="kx.disaster-trial/1":return {}
	var keys=["enabled","lightning_basis","between_waves","king_growth_pct_per_star"]
	for kind in KINDS:
		for stat in STAT:keys.append(kind+"_"+stat)
	if d.size()!=keys.size()+1:return {}
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var add=JSON.parse_string(f.get_as_text())
		if not add is Dictionary:return {}
		for k in add:
			if k not in keys:return {}
			d[k]=add[k]
	if not d.get("enabled") is bool or d.get("lightning_basis") not in ["max","current"] or d.get("between_waves") not in ["carry","refill"] or not Role._exact_int(d.get("king_growth_pct_per_star"),0,3):return {}
	for kind in KINDS:
		for stat in STAT:
			var k=kind+"_"+stat
			if not Role._exact_int(d.get(k),1,100000):return {}
			d[k]=int(d[k])
	return d
func _stamp(rel:String)->Array:
	var p=Safe.file(root_path,rel)
	if p=="":return []
	var n=FileAccess.get_size(p)
	if n<1 or n>64*1024*1024:return []
	var hash=FileAccess.get_sha256(p)
	return [p,n,FileAccess.get_modified_time(p),hash] if hash.length()==64 else []
func _pin(mode_:String,rows:Array)->bool:
	var files=["ini/monstertype.ini","ini/EudemonType.ini"]
	if mode_=="original":files.append("version.dat")
	for row in rows:
		for leaf in Source.MODEL_FILES:
			var path="c3/monster/"+row.look+"/"+leaf
			if not path in files:files.append(path)
	var stamps={}
	for rel in files:
		var v=_stamp(rel)
		if v.is_empty():return false
		stamps[rel]=v
	source_stamps[mode_]=stamps;return true
func source_current(mode_:String)->bool:
	if not source_stamps.has(mode_):return false
	for path in source_stamps[mode_]:
		if _stamp(path)!=source_stamps[mode_][path]:return false
	return true
func prepare(base:String)->Dictionary:
	if state not in ["unprepared","ready"]:return no("本次九战已经开始，不能换根。")
	root_path=base;cfg=policy();verified_rosters={};source_stamps={};missing=[];source_rows={};state="ready"
	if cfg.is_empty() or not cfg.enabled:return no("本机九战规则已关闭或参数无效。")
	var pre=Source.new();pre.root_path=base;pre._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	verifier=Pool.new();verifier._codec.root_path=base;verifier.root_path=base
	var originals=[];var native=Source.ENEMIES.slice(0,6)
	var version=Yuan.read(base,"version.dat").get_string_from_ascii().strip_edges()=="5670"
	if version:
		var mid=[];var tid=[]
		for row in native:mid.append(row[0]);tid.append(row[2])
		var mon=pre._records("ini/monstertype.ini",mid," ",4*1024*1024)
		var pets=pre._records("ini/EudemonType.ini",tid,"\t",4*1024*1024)
		for row in native:
			var m=mon.get(row[0],[]);var t=pets.get(row[2],[])
			var match_=m.size()>=3 and m[1]==row[1] and m[2]==row[2] and t.size()>=81 and t[79]==row[3] and t[80]==row[3]
			var absent=[]
			if match_:
				for leaf in Source.MODEL_FILES:
					var rel="c3/monster/"+row[3]+"/"+leaf
					if Safe.file(base,rel)=="" or FileAccess.get_size(Safe.file(base,rel))<=0:absent.append(rel)
			var info={"monster_id":row[0],"name":row[1],"type_id":row[2],"look":row[3],"avatar":"monster_"+row[3],"missing":absent,"matched":match_}
			source_rows[row[0]]=info
			if not match_:missing.append(row[1]+"：原怪物→幻兽→外形外键不符");continue
			if not absent.is_empty():missing.append(row[1]+"：缺 "+", ".join(absent));continue
			var body=verifier._check_model(row[3])
			if not body.ok:missing.append(row[1]+"："+body.message);continue
			originals.append(info)
	else:missing.append("原候选模式仅核验已知5670版原明文。")
	if originals.size()==6 and _pin("original",originals):verified_rosters.original=originals
	var pool=Pool.new();var found=pool.load_local(base)
	var chosen=[];var used={}
	if found.ok:
		for row in pool.options():
			if row.look in used or str(row.get("second_look",""))!=row.look or str(row.get("avatar",""))!="monster_"+row.look:continue
			used[row.look]=true;chosen.append({"monster_id":str(row.monster_ids[0]),"name":row.name,"type_id":row.type_id,"look":row.look,"avatar":row.avatar})
			if chosen.size()==6:break
	if chosen.size()==6 and _pin("practice",chosen):verified_rosters.practice=chosen
	else:missing.append("本机替代演武需要6种不同已核原身体；实际只有%d种。"%chosen.size())
	message="原候选与本机替代分开；实际原天劫未开放。"
	return {"ok":not verified_rosters.is_empty(),"modes":verified_rosters.keys(),"missing":missing.duplicate(),"message":message}
static func slot_count(w:int)->int:
	if w<0 or w>=9:return 0
	return int(Source.SOLDIERS[w])+int(Source.KINGS[w])+(1 if w==8 else 0)
func required_slots(w:int)->int:return slot_count(w)
func lightning_for(w:int)->int:return int(Source.LIGHTNING[w])
func wave_roster(mode_:String,w:int)->Array:
	if not verified_rosters.has(mode_) or slot_count(w)==0:return []
	var source:Array=verified_rosters[mode_];var out=[]
	for i in int(Source.SOLDIERS[w]):
		var a=source[0].duplicate(true);a.kind="soldier";a.local_stars=5;out.append(a)
	for i in int(Source.KINGS[w]):
		var a=source[1+i].duplicate(true);a.kind="king";a.local_stars=int(Source.KING_STARS[w]);out.append(a)
	if w==8:
		var a=source[5].duplicate(true);a.kind="final";a.local_stars=0;out.append(a)
	return out
func stats(row:Dictionary)->Dictionary:
	var d={}
	for stat in STAT:
		var v=int(cfg[row.kind+"_"+stat])
		if row.kind=="king" and stat in ["hp","atk","def"]:
			v=mini(100000,roundi(v*(1.0+.01*int(cfg.king_growth_pct_per_star)*int(row.local_stars))))
		d[stat]=v
	return d
func _actual_team(base,p:Dictionary)->Dictionary:
	if base==null or Role.opening_mode(p)!="adventure" or Yuan.owner(p).is_empty() or not p.get("pets") is Dictionary:return {}
	var formed=Capture.formation(p);var wanted={}
	for seat in formed:
		var q=formed[seat]
		if not q.get("id") is String or not p.pets.has(q.id):return {}
		var owned=Care.new().subject(p,q.id)
		if owned.is_empty() or owned.uid=="" or base.vital_effects.births==null or not base.vital_effects.births.inspect(owned.pet).ok:return {}
		wanted[seat]={"roster":q.id,"type":str(owned.pet.type_id),"uid":owned.uid}
	return {"pets":wanted,"name":Yuan.owner(p).name}
func begin(base,p:Dictionary,mode_:String,seed_value:int)->Dictionary:
	if state!="ready" or not verified_rosters.has(mode_):return no("未核此模式、原资料已更换或已经开始。")
	var ident=_actual_team(base,p)
	if ident.is_empty():return no("需要已保存的正式人物和实际可核出征个体，不能借用演示队。")
	team=p.duplicate(true);team.erase(Vital.KEY)
	expected_pets=ident.pets;mode=mode_;seed_=seed_value;frozen_book=Book.new();base.snapshot_for_battle(frozen_book)
	var r=_make(0,{})
	if not r.ok:state="aborted";message=r.message;return r
	return _install(r)
func _carry()->Dictionary:
	var c={}
	for id in sim.units:
		var u=sim.units[id]
		if u.side=="ally":c[id]={"hp":int(u.hp),"mp":int(u.mp),"type":u.source_type,"roster":u.source_pet_id,"name":u.name}
	return c
func _make(w:int,carry:Dictionary)->Dictionary:
	if not source_current(mode):return no("开战以来原资料内容已变更；终止本次预演，不写档。")
	var rows=wave_roster(mode,w)
	var count=rows.size()
	if count!=required_slots(w) or count==0:return no("本机波次编队不一致。")
	var copy=Book.new();frozen_book.snapshot_for_battle(copy)
	if not Formation.extend_disaster(copy.encounter,count):return no("九战独立编队创建失败。")
	var appearances={}
	for i in count:
		var t=rows[i];var u=copy.encounter.units[i+4];var seat=str(u.id)
		u.name="%s · %d"%[t.name,i+1] if t.kind=="soldier" else t.name
		u.source_type=t.type_id;u.source_appearance=t.avatar;u.skills=[];copy.encounter.enemy_auto[seat]=["attack"]
		u.merge(stats(t),true);appearances[seat]=t.avatar
	var err=copy._validate_encounter(copy.encounter,copy.catalog,count,true)
	if not err.is_empty():return no("本机波次校验失败："+str(err))
	var next=Sim.new().setup(copy)
	next.start(team.duplicate(true),seed_+w*7919,0,false)
	next.battle_id="" # no ordinary/quest settlement ticket even if caller bypasses host
	if not next.units.has("hero1") or next.units.hero1.name!=Yuan.owner(team).name:return no("正式人物未进入战斗。")
	var present={}
	for seat in ["pet1","pet2"]:
		if next.units.has(seat):
			var u=next.units[seat];var actual=expected_pets.get(seat,{})
			if actual.is_empty() or u.source_pet_id!=actual.roster or u.source_type!=actual.type:return no("实际宠身份不一致；不以样例替换。")
			present[seat]=true
	if present.size()!=expected_pets.size():return no("已选出征幻兽有原资料未就绪；不能悄悄跳过。")
	var actors=[]
	for id in next.units:
		var u=next.units[id];appearances[id]=u.source_appearance
		if u.side!="ally":continue
		actors.append(id)
		if not carry.is_empty():
			if not carry.has(id) or carry[id].name!=u.name or carry[id].type!=u.source_type or carry[id].roster!=u.source_pet_id:return no("跨波队伍身份出现变化；停止预演。")
			var old=carry[id]
			var alive=int(old.hp)>0
			if cfg.between_waves=="refill" and alive:u.hp=u.max_hp;u.mp=u.max_mp
			else:u.hp=clampi(int(old.hp),0,int(u.max_hp));u.mp=clampi(int(old.mp),0,int(u.max_mp))
	if not carry.is_empty() and carry.size()!=actors.size():return no("跨波队伍席位有变化；停止预演。")
	# Local split: percent of each currently alive allied unit's max/current HP.
	# This is not a normal attack or original special-effect assertion.
	var losses=[];var events=[];var percent=lightning_for(w)
	for id in actors:
		var u=next.units[id];var before=int(u.hp);var basis=int(u.max_hp if cfg.lightning_basis=="max" else before)
		var loss=mini(before,maxi(0,roundi(basis*percent*.01))) if before>0 else 0
		u.hp=before-loss
		losses.append({"seat":id,"name":u.name,"from":before,"hp":int(u.hp),"max_hp":int(u.max_hp),"mp":int(u.mp),"basis":basis,"loss":loss})
		if loss>0:next._ev(events,"local_disaster_lightning","",id,"local_disaster_lightning",loss)
		if before>0 and u.hp==0:next._ev(events,"defeat","",id,"local_disaster_lightning",0)
	next._check_end()
	if next.result=="":
		# No extra action for units now down. Preserve normal initiative ordering.
		next.pos=0
		while next.pos<next.order.size() and int(next.units[next.order[next.pos]].hp)<=0:next.pos+=1
		next.actor=next.order[next.pos]
		next._apply_opening(team)
	return {"ok":true,"sim":next,"avatars":appearances,"index":w,"percent":percent,"losses":losses,"events":events,"rows":rows,"mode":mode}
func _install(r:Dictionary)->Dictionary:
	index=r.index;sim=r.sim;wave={"index":r.index,"percent":r.percent,"losses":r.losses,"rows":r.rows}
	state="running"
	update_result()
	return r
func update_result()->String:
	if state=="running" and sim!=null and sim.result!="":
		if sim.result=="win":
			completed=index+1;state="complete" if completed==9 else "await_next"
		else:state="failed"
		history.append({"wave":index+1,"result":sim.result,"losses":wave.losses.duplicate(true),"remaining":_carry()})
	return state
func advance()->Dictionary:
	if update_result()!="await_next" or index<0 or index>=8 or completed!=index+1:return no("需先实际获胜，再次确认才能进入下一战。")
	var r=_make(index+1,_carry())
	if not r.ok:state="aborted";message=r.message;return r
	return _install(r)
func cancel():
	if state not in ["complete","failed","aborted"]:state="cancelled"
