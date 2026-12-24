extends RefCounted
## A failed 8003000 attempt awards person XP, not a ball or its daily use.
const Attach=preload("res://game/equipment_attach_smith.gd")
const State=preload("res://game/addition_state.gd")
const XP=preload("res://game/experience_progression.gd")
const Ball=preload("res://game/body_expball.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const FILE="res://rules/ordinary_forge_policy.json"
const LOCAL="user://ordinary_forge.local.json"
const LIMITS={"weapon_bp":[1,9999],"other_bp":[1,9999],"ball_fraction_bp":[0,10000],"half_round_up":[0,1]}
const MATERIAL=Attach.BASIC
var terms=preload("res://game/ordinary_forge_terms.gd").new()
var book
var path=""
var cached={}
var rng=RandomNumberGenerator.new()
func _init():rng.randomize()
static func config()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not a is Dictionary or a.size()!=6 or a.get("schema")!="kx.local-ordinary-forging/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k!="enabled" and not LIMITS.has(k):return {}
		a.merge(o,true)
	if not a.get("enabled") is bool:return {}
	for k in LIMITS:
		if not State.number(a.get(k),LIMITS[k][0],LIMITS[k][1]):return {}
	return a
func setup(b,path_:String)->void:
	book=b;path=path_;cached=config()
func ready(deep:=false)->bool:
	if book==null or cached.is_empty() or not cached.enabled or cached!=config():return false
	if not Attach.ensure_source(book,path,deep):return false
	var r=book.attach_source.rows.get(MATERIAL,{})
	return r.get("ordinary_level_forge")==true and r.get("id")==MATERIAL and r.get("name")=="斑斓石" and r.get("price")==12 and r.get("sha","").length()==64
func stock(p:Dictionary)->int:return Attach.material_qty(p,State.inspect(p),MATERIAL)
func chance(kind:String)->int:return int(cached.get("weapon_bp" if kind=="weapon" else "other_bp",0))
func rolled(bp:int)->bool:return rng.randi_range(1,10000)<=bp
func take(c:Dictionary)->bool:
	var a=State.inspect(c)
	if not Attach.update_material(c,a,MATERIAL,-1):return false
	c[State.KEY]=a
	return not State.inspect(c).is_empty()
func compensation(p:Dictionary)->Dictionary:
	var cfg=Ball.rules();var y=Yuan.status(p);var br=Breeder.state(p)
	if cfg.is_empty() or not y.ok or br.is_empty() or br.active:return XP.fail("经验规则、元婴或育宠修行模式不支持本体补偿，未扣石。")
	if not XP.integer(p.get("level"),1,1000000) or not XP.integer(p.get("xp"),0,XP.MAX) or not XP.source_matches(p,book.experience_source):return XP.fail("本体经验状态与本机来源不一致。")
	var gain=floori(float(int(cfg.hero_xp)*int(cached.ball_fraction_bp))/10000.0)
	var cap=130 if y.exists else XP.NATIVE_LIMIT
	# An existing over-cap legacy avatar never loses stored levels or XP.
	var projected=XP.preview(p,"hero",int(p.level),int(p.xp),gain,int(book.values.level_xp),maxi(cap,int(p.level)))
	if not projected.ok:return projected
	return {"ok":true,"level":projected.level,"xp":projected.xp,"accepted":projected.accepted,"discarded":projected.discarded,"requested":gain,"level_before":int(p.level),"xp_before":int(p.xp),"cap":cap,"ball_hero_xp":int(cfg.hero_xp),"fraction_bp":int(cached.ball_fraction_bp)}

## Only this ordinary-stone route is covered by this change. Broken/partly worn sources
## remain the player's to repair; never silently repair as part of a forge transaction.
func failure_terms(p:Dictionary,id:String,deep:=false)->Dictionary:
	if not terms.checked(path,deep) or book==null or not book.wear_source.current(deep) or not book.wear_source.item_current(id,deep):return XP.fail("缺少本机原耐久/锻造条款；不耗石。")
	var src=book.wear_source;var cap=int(src.row(id).get("max",0));var a=State.inspect(p)
	if cap<1 or a.is_empty():return XP.fail("本件耐久上限或实物账本异常。")
	var rec=a.pieces.get(id,{});var lost=int(rec.get("wear",0))
	if lost!=0:return XP.fail("普通斑斓石锻造需满耐久，先修理这件装备；未扣石。")
	if rec.is_empty() and (p.inventory.get(id)!=1 or int(a.next)>=1000000000):return XP.fail("先取得可区分的单件实物，未暗选同ID普通件。")
	var left=half_remaining(cap,int(cached.half_round_up))
	return {"ok":true,"uid":int(rec.get("uid",a.next)),"original_max":cap,"before":cap,"after":left,"lost":cap-left,"terms_sha":terms.snapshot.sha}
static func half_remaining(v:int,round_up:int)->int:return (v+round_up)/2
func mark_failure(p:Dictionary,id:String,q:Dictionary)->bool:
	var a=State.inspect(p)
	if a.is_empty() or not q.get("ok",false):return false
	var old=a.pieces.get(id,{})
	if old.is_empty():
		if int(a.next)!=int(q.uid) or p.inventory.get(id)!=1:return false
		old={"uid":int(a.next),"points":0,"rank":0};a.next=int(a.next)+1
	elif int(old.uid)!=int(q.uid) or int(old.get("wear",0))!=0:return false
	old.wear=int(q.lost);a.pieces[id]=old;p[State.KEY]=a
	return not State.inspect(p).is_empty()
