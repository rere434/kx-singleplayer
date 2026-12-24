extends RefCounted
## Historical advanced-earth reward confirms a monkey, not its exact
## source 40-star components or the precise stage. Explicit local substitute:
## one actual born 0-star individual only after all three real receipts.
const ID="211300"
const BODY="monster_443"
const ART="6101342"
const NAME="孙悟空"
const ROUTE="local_ascension_monkey"
const KEY="local_ascension_monkey_v1"
const BASE="res://rules/ascension_monkey_reward.json"
const OVER="user://ascension_monkey_reward.local.json"
const SCHEMA="kx.ascension-monkey/1"
const Rank=preload("res://game/ascension_authority.gd")
const Progress=preload("res://game/immortal_progress_record.gd")
const Points=preload("res://game/immortal_points.gd")
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const Space=preload("res://game/pet_roster_space.gd")
const Local=preload("res://runtime/local_path.gd")
const Reader=preload("res://units/c3_reader.gd")
const BOUNDS={"hp":[7,252],"mp":[5,100],"atk":[3,110],"def":[1,54],"agi":[2,125],"luck":[0,100]}
const ATTRS=["hp","atk","def","spd"]
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=9 or c.get("schema")!=SCHEMA:return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k=="schema" or not c.has(k):return {}
			c[k]=patch[k]
	if not c.get("enabled") is bool or not c.get("require_all_points") is bool:return {}
	for k in ATTRS+["base_mp"]:
		if not Role._exact_int(c.get(k),1,5000):return {}
	if not Role._exact_int(c.get("loyalty"),60,100):return {}
	return c
# Raw 7/8/9 completion is independently checked, not a free rank integer or
# advanced trial's pending flag. Newer heaven grade may extend the source
# authority while the original advanced-earth history still ends at 19.
static func earned(p:Dictionary,root:String)->Dictionary:
	if Role.opening_mode(p)!="adventure":return {}
	var first=Rank.status(p)
	if not first.ok or first.phase!="ascended":return {}
	var done=Progress.status(p,first)
	if not done.ok or done.rank!=19 or done.history.size()!=8:return {}
	var r=Rank.row_grade(root,19)
	if r.is_empty() or r.sha!=first.record.source_sha:return {}
	var owner=first.record.owner
	var tickets=[]
	for i in range(5,8):
		var h=done.history[i]
		if int(h.new_rank)!=i+12 or int(h.stone_cost)!=40:return {}
		tickets.append(str(h.trial.ticket))
	var token=JSON.stringify([str(owner.name),str(int(owner.leader)),str(int(owner.school)),r.sha,tickets],"",true).sha256_text()
	return {"receipt":"asc-monkey:"+token,"owner":owner.duplicate(true),"uid":"asc-monkey-"+token,"key":"asc_monkey_"+token,"source_sha":r.sha}
static func actual_species(root:String,ledger)->Dictionary:
	if ledger==null or ledger.root_path!=root or ledger.version!="5670":return {}
	var source=ledger.rows.get(ID,{})
	if source.get("name")!=NAME or source.get("local_bounds")!=BOUNDS or not Rank.valid_sha(source.get("fingerprint")):return {}
	# Exact client type and both original appearances, no same-name/PID shortcut.
	var file=Local.file(root,"ini/EudemonType.ini")
	var f=FileAccess.open(file,FileAccess.READ) if not file.is_empty() else null
	if not f or f.get_length()>4194304:return {}
	var bytes=f.get_buffer(f.get_length());var seen=0;var start=0
	while start<bytes.size():
		var end=bytes.find(10,start)
		if end<0:end=bytes.size()
		var line=bytes.slice(start,end)
		if line.slice(0,7)=="211300\t".to_ascii_buffer():
			seen+=1
			var col=line.get_string_from_ascii().strip_edges().split("\t",true)
			if col.size()<81 or col[77]!=ART or col[79]!="443" or col[80]!="443":return {}
			var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(line)
			if hc.finish().hex_encode()!=source.get("base_fingerprint"):return {}
		start=end+1
	return source if seen==1 else {}
static func native_975(root:String)->bool:
	var mesh=Local.file(root,"c3/monster/443/1.c3");var motion=Local.file(root,"c3/monster/443/975.c3")
	if mesh.is_empty() or motion.is_empty():return false
	var layout=Reader.layout(mesh)
	if layout.is_empty() or layout.body.is_empty():return false
	var slot=int(layout.names.find("v_body"));var bind=Reader.block_for(layout,"v_body",slot,0)
	if bind.is_empty() or int(layout.body.max_bone)>=int(bind.nb):return false
	var clip=Reader.block_for(Reader.layout(motion),"v_body",slot,bind.nb)
	return not clip.is_empty() and clip.frames>=2 and clip.keys.size()>=2
static func record_matches(p:Dictionary,pet:Dictionary,root:String)->bool:
	var e=earned(p,root);var receipt=p.get(KEY);var b=pet.get("birth6",{})
	if e.is_empty() or not receipt is Dictionary or receipt.size()!=8 or receipt.get("v")!=1 or not Progress.owner_matches(receipt.get("owner"),e.owner) or receipt.get("receipt")!=e.receipt or receipt.get("uid")!=e.uid or receipt.get("key")!=e.key or receipt.get("source_sha")!=e.source_sha or not Role._exact_int(receipt.get("base_mp"),1,5000) or not Rank.valid_sha(receipt.get("birth_source")):return false
	if not b is Dictionary or b.get("uid")!=e.uid or b.get("row_sha256")!=receipt.birth_source or pet.get("origin")!=ROUTE or pet.get("type_id")!=ID or pet.get("avatar")!=BODY or pet.get("reward_base_mp")!=receipt.base_mp:return false
	var a=Journal.proof(pet)
	if a.is_empty() or a.route!=ROUTE or a.receipt!=e.receipt:return false
	var actual=p.get("pets",{}).get(e.key,{})
	if not actual is Dictionary or actual.is_empty() or actual.get("birth6")!=b or str(pet.get("id",e.key))!=e.key:return false
	var count=0
	for id in p.pets:
		if p.pets[id] is Dictionary and p.pets[id].get("birth6",{}).get("uid")==e.uid:count+=1
	return count==1
static func combat_pet(p:Dictionary,pet:Dictionary,ledger)->Dictionary:
	if ledger==null or not record_matches(p,pet,ledger.root_path) or not ledger.inspect(pet).get("ok",false):return {}
	return {"source_appearance":BODY,"skills":[],"mp":int(pet.reward_base_mp),"auto_template":"ascension_monkey"}
static func preview(p:Dictionary,root:String,ledger,pool)->Dictionary:
	var cfg=config()
	if cfg.is_empty() or not cfg.enabled:return no("本机替代领取默认关闭；原历史奖励至少40星且额外9点，本机不伪造。可在开发参数显式开启。")
	if p.has(KEY):return no("已登记过本机孙悟空奖励；离队或寄存也不重复发放。")
	var e=earned(p,root)
	if e.is_empty():return no("须实战完成高级地仙7、8、9三次原材料/渡劫/飞升履历（保守本机门槛）；不能由保存的等级数字直接领取。")
	if cfg.require_all_points:
		var pts=Points.status(p,root)
		if not pts.ok or pts.remaining!=0:return no("当前本机可选领取条件：先完成当阶独立属性次数；不是原授宠证据。")
	var source=actual_species(root,ledger)
	if source.is_empty() or p.get("pet_individual_schema")!=ledger.SCHEMA or pool==null or pool.root_path!=root:return no("原211300个体六维/两处443外观及原6101342源未核。")
	var row:Dictionary=pool.rows.get(ID,{})
	if row.get("look")!="443" or row.get("second_look")!="443" or row.get("associated_field")!=ART or row.get("name")!=NAME or not pool._check_model("443").ok or not native_975(root):return no("需实际原443主体、贴图、同骨架动作及原975；不借体。")
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://rules/capture_policy.json"))
	if not cp is Dictionary or not cp.get("local") is Dictionary or not Role._exact_int(cp.local.get("pet_capacity"),1,100000000):return no("随身容量配置不完整。")
	var room=Space.room(p,int(cp.local.pet_capacity))
	if not room.ok:return room
	if not p.get("pets") is Dictionary or p.pets.has(e.key) or not Journal.valid(p.get(Journal.KEY,Journal.fresh())) or p.get(Journal.KEY,Journal.fresh()).individuals.has(e.uid):return no("同一奖励UID/位置或行历已存在；未领取。")
	e.merge({"ok":true,"config":cfg,"source":source.fingerprint,"carry_limit":room.limit,"message":"历史高级地仙奖励有至少40星孙悟空；本机只领1只原体0★宝宝，按经核一致的初始六维独立出生。不赠40★、9点、神技、飞升、神力；占用1随身格。"})
	return e
static func claim(p:Dictionary,root:String,ledger,pool,quote:Dictionary)->Dictionary:
	var latest=preview(p,root,ledger,pool)
	if not latest.ok:return latest
	if latest!=quote:return no("领取资格、原资源、名册或配置已变，请重新确认。")
	var next=p.duplicate(true);var rng=RandomNumberGenerator.new();rng.seed=str(latest.uid).sha256_text().left(15).hex_to_int()
	var c=latest.config;var attrs={}
	for k in ATTRS:attrs[k]=int(c[k])
	var pet={"id":latest.key,"name":NAME,"type_id":ID,"avatar":BODY,"origin":ROUTE,"level":1,"xp":0,"total_stars":0,"loyalty":int(c.loyalty),"attrs":attrs,"reward_base_mp":int(c.base_mp),"deployed":false}
	if not ledger.assign_new(pet,latest.key,rng,latest.uid):return no("不能从真实原体建立唯一出生记录。")
	pet.birth6.acquired={"route":ROUTE,"type_id":ID,"avatar":BODY,"receipt":latest.receipt}
	if pet.birth6.row_sha256!=latest.source or not ledger.inspect(pet).ok or Journal.proof(pet).is_empty():return no("实际个体出生与原物种证据不一致。")
	next[KEY]={"v":1,"owner":latest.owner,"receipt":latest.receipt,"uid":latest.uid,"key":latest.key,"source_sha":latest.source_sha,"birth_source":latest.source,"base_mp":int(c.base_mp)}
	next.pets[latest.key]=pet
	Journal.released(next,latest.key,ledger)
	if not next.get(Journal.KEY,{}).get("individuals",{}).has(latest.uid) or combat_pet(next,pet,ledger).is_empty():return no("实际新个体行历或出战源无法核验，未领取。")
	return {"ok":true,"profile":next,"message":"孙悟空已加入储备（本机独立0星奖励），请在幻兽名单检视、出征或研习；原资格/库存不变。"}
