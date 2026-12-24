extends RefCounted
## Ordinary equipment-as-material, independently gated by the original hints.
const DB=preload("res://runtime/content_db.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const CLUES=["281317=该装备已经追加过，作为副装备时，其所有追加经验将传递给主装备","251360=该物品与主位物品不同类型，不能进行合成追加。","251362=该物品对本次追加不会有任何的贡献","251363=对不起，主物品与副物品追加后将超过该物品的上限追加。","251357=对不起，该物品已损坏！","281486=灵魂绑定物品不可作为副材料进行装备锻造","281646=镶嵌龙魂的装备不允许作为追加的副材料。","281643=本次批量追加需要花费"]
var root=""
var stamp={}
func load_local(path:String)->bool:
	root=path;stamp={}
	var db=DB.new();db.root_path=path
	var src=db._safe_file(["ini","StrRes.ini"]);var f=FileAccess.open(src,FileAccess.READ) if src!="" else null
	if f==null or f.get_length()<1 or f.get_length()>16777216:return false
	var sha=FileAccess.get_sha256(src);var size=f.get_length();var time=FileAccess.get_modified_time(src)
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var txt=db._decode(f.get_buffer(size),false)
	for s in CLUES:
		if not txt.contains(s):return false
	stamp={"file":src,"sha":sha,"size":size,"mtime":time}
	return current(path,true)
func current(path:String,deep:=false)->bool:
	if stamp.is_empty() or path!=root:return false
	var db=DB.new();db.root_path=path
	var src=db._safe_file(["ini","StrRes.ini"]);var f=FileAccess.open(src,FileAccess.READ) if src!="" else null
	return f!=null and src==stamp.file and f.get_length()==stamp.size and FileAccess.get_modified_time(src)==stamp.mtime and (not deep or FileAccess.get_sha256(src)==stamp.sha)
static func no(msg:String,code:="invalid")->Dictionary:return {"ok":false,"message":msg,"code":code}
static func ledger_ok(p:Dictionary,a:Dictionary)->bool:
	return not a.is_empty() and State.valid_material(p,a) and State.valid_socket_material(p,a) and State.valid_repair_material(p,a) and State.valid_refine_material(p,a) and State.valid_dragon_material(p,a) and State.valid_attach_basic(p,a)
static func worn(p:Dictionary,id:String)->bool:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return true
	# Check the raw slot references as well; a broken or unrecognized worn record
	# must not make a previously selected item silently consumable.
	if p.get("equipped")==id or Iron.hand(p)==id or p.get(Iron.KEY)==id:return true
	for key in ["equipment_slots","armor_worn_v1"]:
		var slots=p.get(key,{})
		if not slots is Dictionary:return true
		if id in slots.values():return true
	return false
static func owned_issue(p:Dictionary,id:String,facts,auxiliary:=false,deep:=false)->String:
	var r=facts.row(id)
	if r.is_empty() or not facts.item_current(id,deep) or not State.number(p.get("inventory",{}).get(id),1,999999) or int(p.get("level",0))<int(r.level):return "须实际持有、人物等级允许且有当前原追加谱的装备。"
	if not State.usable(p,id,r):return "完全损坏的物件不能追加。"
	var src=p
	if auxiliary and facts.weapon_rows.has(id):
		src=p.duplicate(true);src[Iron.KEY]=id
	return facts.role_issue(src,id,deep)
static func preview(p:Dictionary,main:String,donor:String,cfg:Dictionary,facts)->Dictionary:
	if not cfg.get("donor_enabled",false):return no("单机普通装备副件路线未启用。","disabled")
	if main.begins_with("570") or donor.begins_with("570"):return no("罗刹匕首本机审阅仅开放实际普通补天石；副件身份退役未核，不消耗装备。","review")
	var a=State.inspect(p)
	if not ledger_ok(p,a):return no("独立装备或材料账本异常。","ledger")
	if main==donor or donor=="" or main=="" or main.left(3)!=donor.left(3):return no("原要求同类型、两个不同物理件；当前旧库存不能同时选同ID两个独立追加件。","type")
	var err=owned_issue(p,main,facts)
	if err!="":return no(err,"main")
	err=owned_issue(p,donor,facts,true)
	if err!="":return no(err,"donor")
	if worn(p,donor):return no("本机防误吞：先卸下副件。","worn")
	var d=a.pieces.get(donor,{})
	if d.is_empty():return no("副物件未有实际追加经验，对本次无贡献。","donor_empty")
	if d.has("binding") or d.has("dragon"):return no("原灵魂绑定、镶龙魂的物件不能做追加副材料。","protected")
	for k in ["socket","nimbus","seal","refine","soul","soul_offer","advanced_add"]:
		if d.has(k):return no("本机防误吞：副件有孔、灵气、封印、精炼、附灵或高级追加投资，不能作为材料。","protected")
	# Do not infer that high-grade or rare unidentified objects are disposable.
	# Current catalog contains only known normal types, but its fourth quality
	# rank is valuable; require default policy to avoid silently sacrificing it.
	if donor.ends_with("4") and not cfg.get("donor_allow_top_quality",false):return no("原有贵重副件确认提示；本机默认保护品质4副件，可在参数中明确授权放开。","valuable")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var unknown=p[k]
			if not ((unknown is Array or unknown is Dictionary) and unknown.is_empty()):return no("存在未核旧装备锁定状态。","lock")
	if not facts.supports_piece(donor,d) or int(d.rank)>State.NORMAL_MAX:return no("副件追加阶原谱未核或属高级追加。","rank")
	var rank_d=int(d.rank);var base=int(facts.contributions.get(str(rank_d),0));var added=base+int(d.points)
	if rank_d>0 and base<1:return no("副件该阶原累计点数缺失。","source")
	if added<1:return no("副件对本次无追加经验贡献。","donor_empty")
	var m=a.pieces.get(main,{"uid":a.next,"rank":0,"points":0})
	if m.has("soul_offer") or m.has("advanced_add"):return no("主件有未处理付费附灵候选或高级追加祈祷，先处理。","pending")
	var rank=int(m.rank);var pts=int(m.points);var maximum=int(cfg.max_rank)
	if cfg.get("donor_historical_rank_limit",false) and rank_d>maxi(1,rank):return no("已启用旧版可选口径：主0允许副+1，否则副阶不高于主。","historical_rank")
	if rank>=maximum or not facts.supports_piece(main,m) or (not a.pieces.has(main) and a.next>=1000000000):return no("主装备已达普通限制，或当前真实个体追加谱未核。","rank")
	var bonus=facts.row(main).bonus;pts+=added
	while rank<maximum:
		var need=int(facts.thresholds.get(str(rank),0))
		if need<1 or not bonus.has(str(rank+1)):return no("下一实际原追加阶资料未核；不消耗副装备。","source")
		if pts<need:break
		pts-=need;rank+=1
		if pts==0:break
	# Source 251363 refuses main+aux that exceeds its limit. The stone route
	# retains its existing explicit overflow behavior; no donor item is wasted.
	if rank==maximum and pts>0:return no("原规则：两件追加经验总值超过普通上限；不消耗副装备，不舍弃其投资。","cap")
	var fee=int(cfg.donor_silver)
	if int(p.gold)<fee:return no("本机银两不足。","money")
	var result=m.duplicate(true);result.uid=int(m.uid);result.rank=rank;result.points=pts
	var desc="主%s #%d：+%d（%d点）→+%d（%d点）。永久消耗一件%s #%d，副件原累计%d及其未满进度%d全数转入；同ID普通余件不变。单次本机费用%d银（原批量费有提示，单次价未知）。"%[facts.row(main).name,m.uid,m.rank,m.points,rank,pts,facts.row(donor).name,d.uid,base,d.points,fee]
	return {"ok":true,"message":desc,"op":"donor","id":main,"donor":donor,"donor_uid":int(d.uid),"fee":fee,"piece":result,"points_added":added,"overflow":0}
static func retire_weapon_receipt(p:Dictionary,id:String,facts)->void:
	# True ownership receipts are retired with the last physical weapon, just
	# as an original grade/level transform retires its old ID. This allows a
	# future legitimate purchase, not a second free weapon or skill reset.
	if not facts.weapon_rows.has(id):return
	var key=School.RECEIPTS if School.eligible(p) else Iron.RECEIPTS
	var receipts=p.get(key,{})
	if receipts is Dictionary and receipts.has(id):receipts.erase(id);p[key]=receipts
