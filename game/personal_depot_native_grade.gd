extends RefCounted
## Independent verified equipment custody. Pure ID/mark shape is never an item
## title. Source data is loaded only for actual held/stored non-legacy pieces.
const A=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Q=preload("res://game/quality_source.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const ARMOR=["131","132","133","134","135","136","160","161","180","181"]
const WEAPON=["410","420","431","440","500","560","561","570"]
const MARK_KEYS=["uid","rank","points","wear","socket","nimbus","soul","refine","dragon","advanced_add"]
var root=""
var proof=Q.new()
var rows={}
var services={}
static func canonical(id)->bool:
	return id is String and id.length()==6 and id.is_valid_int() and str(int(id))==id and int(id.right(1))<=4
static func weapon(id)->bool:
	return canonical(id) and id.left(3) in WEAPON and int(id.right(3))<=Scope.MAX_WEAPON_SUFFIX
static func candidate(id)->bool:
	return canonical(id) and (Gear.slot_for(id)!="" or weapon(id) or (id.left(3) in ARMOR and int(id.right(3))<=Scope.MAX_PRIMARY_ACCESSORY_SUFFIX))
static func shape(p:Dictionary,id:String,mark)->bool:
	if not candidate(id) or not mark is Dictionary or not A.number(mark.get("uid"),1,999999999):return false
	# A sealed living pet, pending paid affix candidate, binding or an unknown
	# marker must never cross to passive storage. No field is silently removed.
	for k in mark:
		if k not in MARK_KEYS:return false
	var a=A.inspect(p)
	if a.is_empty() or int(mark.uid)>=int(a.next):return false
	var projected=p.duplicate(true);var book=a.duplicate(true)
	book.pieces[id]=mark.duplicate(true);projected[A.KEY]=book
	projected.inventory[id]=maxi(1,int(projected.inventory.get(id,0)))
	return not A.inspect(projected).is_empty()
func load_source(path:String)->bool:
	root=path;proof=Q.new();rows={};services={}
	var base=Gear.read_external(path)
	if not base.ok or not proof.load_local(path,base.items):return false
	rows=proof.all_accessories();rows.merge(proof.armor_grade.all_items());rows.merge(proof.weapon_grade.all_rows())
	return not rows.is_empty() and proof.current(true)
func reusable()->bool:
	# A partial source may become complete later; never cache it as complete.
	return proof.current(true) and proof.armor_grade.current(true) and proof.weapon_grade.current(true)
func row_current(id:String,deep:=false)->bool:return rows.has(id) and proof.entry_current(id,deep)
func get_service(path:String):
	if services.has(path):
		var old=services[path]
		return old if old.current(true) else null
	var svc=load(path).new()
	var ok=svc.load_local(root,proof) if path.ends_with("/addition_source.gd") else svc.load_local(root)
	if not ok or not svc.current(true):return null
	services[path]=svc
	return svc
func issue(p:Dictionary,id:String,mark:Dictionary)->String:
	if not row_current(id,true) or A.wear_cap(rows[id])<=0:return "原同品级/耐久/武器谱尚未核，不转移。"
	if mark.is_empty():return "" # first UID assigned from the actual held piece, not a granted item
	if not shape(p,id,mark) or int(mark.get("wear",0))>A.wear_cap(rows[id]):return "原实体标记、耐久、绑定/封印或待选附灵仍需处理。"
	if int(mark.rank)>0 or int(mark.points)>0:
		var add=get_service("res://game/addition_source.gd")
		if add==null or not add.item_current(id,true) or not add.supports_piece(id,mark):return "原追加效果/等级未核，保持该件原处。"
	if mark.has("advanced_add"):
		var hi=get_service("res://game/equipment_high_add_source.gd")
		if hi==null or not hi.piece_ok(id,mark):return "原高追加与已消耗副件记录未核。"
	if mark.has("socket") or mark.has("nimbus"):
		var gem=get_service("res://game/socket_source.gd")
		if gem==null or not gem.item_current(id,true) or not gem.piece_ok(id,mark):return "原孔和实际宝石未核。"
		for item in A.socket_gems(mark):
			if not gem.material_current(item,true):return "实际宝石原来源未核。"
		if mark.has("nimbus") and not gem.nimbus_current(true):return "原灵气来源未核。"
	if mark.has("soul"):
		var soul=get_service("res://game/equipment_attach_source.gd")
		if soul==null or not soul.piece_ok(mark.soul):return "原已确认附灵记录未核。"
	if mark.has("refine"):
		var refine=get_service("res://game/equipment_refine_source.gd")
		if refine==null or not refine.piece_ok(id,mark.refine):return "原精炼等级及属性未核。"
	if mark.has("dragon"):
		var dragon=get_service("res://game/equipment_dragon_source.gd")
		if dragon==null or not dragon.piece_ok(mark.dragon):return "原龙魂来源未核。"
	return ""
