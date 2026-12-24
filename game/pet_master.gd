extends RefCounted
## Source describes two different flows: training the MASTER and giving the participating
## pet a portion of the owner's regular award. Never duplicate that same pool.
const Role=preload("res://game/role_creation.gd")
const XP=preload("res://game/experience_progression.gd")
const Reader=preload("res://world/source_reader.gd")
const Guard=preload("res://game/mature_egg_custody.gd")
const Level=preload("res://game/pet_leveling.gd")
const KEY="local_pet_master_v1"
const RULE="res://rules/pet_master.json"
const OVER="user://pet_master.local.json"
static var source_memo={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func source_ok(root:String)->bool:
	if root=="":return false
	var rr=Reader.new();rr.open(root)
	var a=rr.locate("ini/StrRes.ini");var b=rr.locate("ini/HeroAchievementType.dat")
	if a=="" or b=="" or FileAccess.get_size(a)>2097152 or FileAccess.get_size(b)>2097152:return false
	var sha=FileAccess.get_sha256(a)+FileAccess.get_sha256(b);if sha.length()!=128:return false
	if source_memo.get("root")==root and source_memo.get("sha")==sha:return source_memo.ok
	var required=["162001","162111","162124","215351","215352","215353"];var seen={};var consistent=true
	for line in FileAccess.get_file_as_bytes(a).get_string_from_ascii().split("\n",false):
		var t=line.strip_edges();var k=t.get_slice("=",0)
		if k in required:
			var v=t.substr(t.find("=")+1)
			if seen.has(k) and seen[k]!=v:consistent=false
			seen[k]=v
	var nm=str(seen.get("162001",""))
	var name_ok=nm in ["d1f8b3e8b4f3caa6".hex_decode().get_string_from_ascii(),"养宠大师".to_utf8_buffer().get_string_from_ascii()]
	var achievement=FileAccess.get_file_as_bytes(b).get_string_from_ascii().split("\n",false)
	var matches=0
	for row in achievement:
		if row.begins_with("412 "):
			if name_ok and row.contains(nm):matches+=1
			else:consistent=false
	var ok=consistent and seen.size()==required.size() and name_ok and str(seen.get("162111","")).contains(nm) and str(seen.get("215351","")).contains("%d%%") and matches==1
	source_memo={"root":root,"sha":sha,"ok":ok};return ok
static func parse_flat(txt:String)->Dictionary:
	txt=txt.strip_edges()
	if not txt.begins_with("{") or not txt.ends_with("}"):return no("参数不是JSON对象。")
	var out={};var body=txt.substr(1,txt.length()-2).strip_edges()
	if body=="":return {"ok":true,"data":out}
	for elem in body.split(",",true):
		var kv=elem.split(":",true)
		if kv.size()!=2:return no("参数不是简单有类型的布尔或整数。")
		var k=kv[0].strip_edges();var x=kv[1].strip_edges()
		if not k.begins_with('"') or not k.ends_with('"') or k.length()<3:return no("字段名无效。")
		k=k.substr(1,k.length()-2);if out.has(k):return no("参数字段重复。")
		match k:
			"enabled","allow_local_enrollment","use_offline_rates":
				if x not in ["true","false"]:return no("开关只能是布尔。")
				out[k]=x=="true"
			"initial_pct","levels_per_point","max_pct":
				if not x.is_valid_int() or str(x.to_int())!=x:return no("比例/等级只接受整数。")
				out[k]=x.to_int()
			_:return no("未知参数。")
	return {"ok":true,"data":out}
static func rules()->Dictionary:
	var b=parse_flat(FileAccess.get_file_as_string(RULE))
	if not b.ok or b.data.size()!=6:return {}
	var a=b.data
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>1024:return {}
		var d=parse_flat(f.get_as_text());if not d.ok:return {}
		a.merge(d.data,true)
	if not Role._exact_int(a.get("initial_pct"),0,15) or not Role._exact_int(a.get("levels_per_point"),1,100) or not Role._exact_int(a.get("max_pct"),0,50) or a.initial_pct>a.max_pct:return {}
	return a
static func owner(p:Dictionary)->String:
	var r=Role.get_role(p)
	return "" if r.is_empty() or Role.opening_mode(p)!="adventure" else "%s|%d|%s|%s"%[r.name,int(r.school_id),r.avatar,r.starter_type]
static func state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"exists":false,"active":false}
	var s=p[KEY];var o=owner(p)
	if o=="" or not s is Dictionary or s.size()!=5 or s.get("v")!=1 or s.get("owner")!=o or not s.get("active") is bool or not Role._exact_int(s.get("level"),1,250) or not Role._exact_int(s.get("xp"),0,1000000000000000):return {}
	return s.duplicate(true)
static func active(p:Dictionary)->bool:return state(p).get("active",false)==true
static func pct(s:Dictionary,cfg:Dictionary)->int:
	if not cfg.get("use_offline_rates",false) or not s.has("level"):return 0
	@warning_ignore("integer_division")
	return mini(int(cfg.max_pct),int(cfg.initial_pct)+(int(s.level)-1)/int(cfg.levels_per_point))
static func change(p:Dictionary,root:String,op:String,writer:Callable)->Dictionary:
	var s=state(p);var cfg=rules()
	if s.is_empty() or owner(p)=="" or not writer.is_valid() or op not in ["join","enter","exit"]:return no("当前角色或个体修行记录无效。")
	if op!="exit" and (cfg.is_empty() or not cfg.enabled or not source_ok(root)):return no("当前本机原修行资料不支持此操作。")
	var other=p.get("nursery_training_v1",{"active":false})
	if not other is Dictionary or not other.get("active") is bool:return no("保育员状态异常，不能切换。")
	if op=="join":
		if p.has(KEY):return no("已经就职，不重复登记。")
		if not cfg.allow_local_enrollment:return no("原入职指向寒云子，未核原任务完成凭证。本机简化登记默认关。")
		s={"v":1,"owner":owner(p),"level":1,"xp":0,"active":false}
	elif op=="enter":
		if not p.has(KEY) or s.active or s.level>=250 or other.active:return no("须先就职并退出保育员，且大师仍可升级。")
		s.active=true
	elif not p.has(KEY) or not s.active:return no("没有可退出的大师状态。")
	else:s.active=false
	var n=p.duplicate(true);n[KEY]=s
	var result=writer.call(n)
	if not result is Dictionary or not result.get("ok",false):return no("未能保存，原状态不动。")
	p.assign(n);return {"ok":true,"message":{"join":"已按本机简化口径登记养宠大师，不算完成原任务，未进入专修。","enter":"已进入养宠大师：普通野外人物基础经验转入本职业。","exit":"已退出专修，保留职业等级及经验。"}[op]}
static func training(p:Dictionary,root:String,base:int,need:int)->Dictionary:
	var s=state(p);var cfg=rules()
	if s.is_empty() or not s.get("active",false) or cfg.is_empty() or not cfg.enabled or not source_ok(root):return no("大师专修记录或规则无法核实，本场未发奖；可退出后再玩。")
	var x=XP.preview(p,"hero",int(s.level),int(s.xp),base,need,250)
	if not x.ok:return x
	if x.level>=250:s.active=false
	s.level=x.level;s.xp=x.xp
	return {"ok":true,"state":s,"xp":x.accepted,"overflow":base-x.accepted}
const RECEIPT="participating_pet_master_v1"
static func tag(u:Dictionary,pet:Dictionary,ledger):
	var b=ledger.inspect(pet)
	if b.ok:u.master_uid=b.uid
static func participants(sim)->Dictionary:
	var members=sim.units.values()
	if sim.relief!=null:
		for k in sim.relief.entered:
			if sim.relief.bank.has(k):members.append(sim.relief.bank[k])
	var out={}
	for u in members:
		if u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or not u.get("master_uid") is String:continue
		var k=str(u.get("source_pet_id",""))
		if k!="":out[k]={"uid":u.master_uid,"type":u.source_type,"avatar":u.source_appearance}
	return out
static func verified_participants(result:Dictionary)->Dictionary:
	var id=result.get("battle_id");var r=result.get(RECEIPT,{})
	if result.get("result")!="win" or not id is String or id=="" or not r is Dictionary or r.get("battle_id")!=id or not r.get("pets") is Dictionary:return {}
	return r.pets
static func share(p:Dictionary,root:String,owner_base:int,elig:Array,ordinary_amounts:Dictionary,ledger,v:Dictionary,witness:Dictionary)->Dictionary:
	var out={"ok":true,"sum":0,"portions":{},"uids":{},"percent":0}
	var cfg=rules();var s=state(p)
	if s.is_empty():return no("大师个体记录无效，不改档。")
	if cfg.is_empty():out.warning="本机大师调参无效，未分流，原基础经验仍归人物。";return out
	if not cfg.enabled or not cfg.use_offline_rates or not s.has("level") or s.get("active",false):return out
	if not s.has("level") or int(s.xp)>=XP.threshold(p,"hero",int(s.level),int(v.level_xp)):return no("大师等级与经验记录不符，不扣人物经验。")
	if not source_ok(root):return no("已选择估算分流，但原修行资料未核；关闭估算可继续普通结算。")
	var rate=pct(s,cfg);out.percent=rate
	@warning_ignore("integer_division")
	var total=(owner_base*rate)/100
	if total<=0:return out
	var seats={};var ids=elig.duplicate();ids.sort()
	for k in ids:
		if seats.has(k) or not p.pets.has(k) or not ordinary_amounts.has(k):continue
		var pet=p.pets[k];var proof=ledger.inspect(pet)
		if not proof.ok or witness.get(k)!= {"uid":proof.uid,"type":pet.type_id,"avatar":pet.avatar} or Guard.conflict(p,k,proof.uid,"roster",k)!="":continue
		var n=int(ordinary_amounts[k]);var normal=Level.preview(pet,n,v,p);var extra=Level.preview(pet,n+total,v,p)
		if normal.ok and extra.ok and extra.earned>normal.earned:
			seats[k]=int(extra.earned)-int(normal.earned)
	var left=total;var eligible=seats.keys()
	# Even split over viable real participants. Deterministic remainder, bounded by seat capacity;
	# the entire unused part remains with the owner.
	while left>0 and not eligible.is_empty():
		@warning_ignore("integer_division")
		var step=maxi(1,left/eligible.size())
		var remaining=[]
		for k in eligible:
			var add=mini(left,mini(step,int(seats[k])-int(out.portions.get(k,0))))
			if add>0:out.portions[k]=int(out.portions.get(k,0))+add;left-=add
			if int(out.portions.get(k,0))<seats[k]:remaining.append(k)
		eligible=remaining
	out.sum=total-left
	for k in out.portions:out.uids[k]=witness[k].uid
	return out
