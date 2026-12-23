extends RefCounted
## Read-only first self-earned visible pet guidance. Earning and deployment use existing actions.
const Catch=preload("res://game/ordinary_capture.gd")
const Fields=preload("res://game/field_encounters.gd")
const Cap=preload("res://game/capture_system.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Journal=preload("res://game/pet_journal.gd")
const Role=preload("res://game/role_creation.gd")
const Names={"southgate":"南门","hou-pk01":"演武场"}
const HATCH_PREF=["100110","401800","200110"]
var root=""
var births
var field_catalog
var egg_index
var routes={}
var hatch_cfg={}
var hatch_option={}
var owned={}
var native_body=false
var native_known=false
var native_face=false
var field_ready=false
var art_checked={}
var reason=""
static func is_adventure(p:Dictionary)->bool:return Role.get_role(p).get("opening_mode","")=="adventure"
func _body(reg,look:String)->bool:
	if reg==null or look=="":return false
	if not art_checked.has(look):art_checked[look]=reg._check_model(look).get("ok",false)
	return art_checked[look]
func prepare(source:String,p:Dictionary,ledger,field,eggs)->void:
	root=source;births=ledger;field_catalog=field;egg_index=eggs;routes={};owned={};hatch_cfg=Hatch.rules();hatch_option={};native_body=false;native_known=false;native_face=false;field_ready=false;art_checked={};reason=""
	if not is_adventure(p) or not p.get("pets") is Dictionary or births==null or births.root_path!=source:return
	# Reuse ordinary encounter registry; expensive verification occurs only on guide opening.
	if field_catalog==null or field_catalog.root_path!=source:
		field_catalog=Fields.new()
		var loaded=field_catalog.load_local(source)
		field_ready=loaded.ok
		if not loaded.ok:reason=str(loaded.message)
	else:field_ready=field_catalog.registry!=null and field_catalog.policy_error=="" and not field_catalog.rows.is_empty()
	var reg=field_catalog.registry if field_catalog!=null else null
	if reg!=null:
		for mid in Names:
			var inspected=field_catalog.inspect(mid)
			if not inspected.get("ok",false):continue
			var checker=Catch.new();var specs=checker.source_specs(source,reg,mid,births,p)
			var options=[]
			for sid in inspected.types:
				if specs.has(sid) and _body(reg,str(reg.rows[sid].look)):options.append(specs[sid])
			if not options.is_empty():
				routes[mid]={"catch":checker,"options":options,"name":Names[mid]}
		var starter=p.pets.get("starter",{});var native=Role.unit_pet(starter)
		if not native.is_empty():
			native_known=true;native_body=_body(reg,native.look);native_face=Role.png_face(source,native.look)!=null
	if egg_index!=null and egg_index.root_path==source and not hatch_cfg.is_empty() and hatch_cfg.enabled:
		for sid in HATCH_PREF:
			if not sid in hatch_cfg.get("allowed_species",["100110"]):continue
			var e=egg_index.ensure(sid)
			if not e.is_empty() and e.state in ["ready","not_allowed"]:
				hatch_option=e.duplicate(true);break
	var view=Journal.project(p,births)
	for row in view.individuals:
		if not row.verified or row.location not in ["cage","roster"] or row.acq.get("route") not in ["ordinary_local","bamboo_field_contract","contract","local_egg_hatch"]:continue
		var pet=p.pets.get(row.key,{}) if row.location=="roster" else p.get("capture",{}).get("cages",{}).get(row.key,{}).get("pet",{})
		if pet.is_empty():continue
		var visual=false
		if row.acq.route=="local_egg_hatch":visual=egg_index!=null and not egg_index.combat_pet(pet).is_empty()
		elif reg!=null:
			var source_row=reg.rows.get(row.type,{})
			visual=source_row.get("avatar","")!="" and source_row.get("avatar")==pet.get("avatar") and _body(reg,str(source_row.get("look","")))
		if visual:owned[row.uid]=true
func capture_route(_p:Dictionary,maps:Array,allowed:Callable,current:String)->Dictionary:
	var visible=[]
	for row in maps:
		if row is Dictionary:visible.append(row.get("id"))
	var order=[current,"southgate","hou-pk01"];var used=[];var blocked=""
	for mid in order:
		if mid in used or not routes.has(mid):continue
		used.append(mid)
		if not mid in visible or not allowed.is_valid() or not allowed.call(mid):continue
		var data:Dictionary=routes[mid];var c=data.catch
		var q=c.quota_reason()
		if q!="":blocked=q;continue
		if int(c.cfg.base_bp)==0 and int(c.cfg.injury_bonus_bp)==0:blocked="当前本机有效捕率为零。";continue
		var names=[];for o in data.options:names.append(o.name)
		return {"ok":true,"map":mid,"name":data.name,"names":names,"base_bp":int(c.cfg.base_bp),"injury_bonus_bp":int(c.cfg.injury_bonus_bp)}
	return {"ok":false,"message":blocked if blocked!="" else ("当前原图、原模型或收服许可名单未同时满足。"+reason)}
func earned(p:Dictionary)->Dictionary:
	if births==null:return {}
	var rows=[];var model=Journal.project(p,births)
	var cap=Cap.new();cap.egg_catalog=egg_index;var valid=cap.attach_profile(p,false).ok
	for r in model.individuals:
		if not r.verified or not owned.has(r.uid) or r.location not in ["cage","roster"]:continue
		var state="entered" if r.entered and r.deployed else ("deployed" if r.deployed else ("cage" if r.location=="cage" else "reserve"))
		var preview=cap.deploy_preview(p,r.key) if valid and state=="reserve" else {}
		var rank={"entered":0,"deployed":1,"reserve":2,"cage":3}[state]
		rows.append({"state":state,"rank":rank,"key":r.key,"name":r.name,"route":Journal.route_text(r),"xp":r.xp,"earned":r.earned,"level":r.level,"preview":preview,"uid":r.uid})
	rows.sort_custom(func(a,b):return a.rank<b.rank if a.rank!=b.rank else a.key<b.key)
	return rows[0] if not rows.is_empty() else {}
func incubation(p:Dictionary)->Dictionary:
	if not Hatch.valid_save(p):return {"ok":false,"message":"本机孵化存档待核，保留原记录。"}
	var job=p.get(Hatch.KEY,{}).get("job",{})
	if not job.is_empty():
		var seconds=maxi(0,int(job.due)-int(Time.get_unix_time_from_system()))
		return {"ok":true,"pending":true,"name":str(job.pet.name),"remaining":seconds,"message":"已有真实购蛋记录；是否可领取以孵化所源验证为准。"}
	if hatch_cfg.is_empty() or not hatch_cfg.enabled:return {"ok":false,"message":"本机购蛋配置关闭或无效。"}
	if hatch_option.is_empty():return {"ok":false,"message":"首宠推荐目录暂无核实可购的海狮、酋长或火云；可在原孵化所查看完整名单。"}
	var cost=int(hatch_cfg.price_silver)
	return {"ok":true,"pending":false,"name":hatch_option.name,"price":cost,"seconds":int(hatch_cfg.seconds),"short":maxi(0,cost-int(p.gold))}
