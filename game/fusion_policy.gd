extends RefCounted
## Read-only qualification check. Game-day boundaries are local calendar days, not simulated server time.
## Settings are separate from the user's rate and from the local implementation of attribute absorption.
const LocalStar=preload("res://game/local_star_assessment.gd")
const Grass=preload("res://game/fusion_grass.gd")
const Home=preload("res://game/local_home.gd")
const PATH := "res://rules/fusion_policy.json"
const OVERRIDE_PATH := "user://fusion_policy.local.json"
const RANGES := {
	"guide":{"main_min_level":[1,999],"higher_star_threshold":[0,10000],"known_aux_level_floor":[1,999],"free_per_day":[0,1000],"practice_per_confirmation":[0,10000]},
	"local":{"low_star_aux_floor":[1,999],"grass_per_extra_confirmation":[1,1000],"starter_grass":[0,100000],"reward_grass_per_win":[0,10000],"starter_main_level":[1,999],"starter_total_stars":[0,10000],"starter_aux_level":[1,999]}
}
var cfg: Dictionary = {}
var error := ""
var customized := false

func _init() -> void:
	load_files()

func _invalid(reason: String)->Dictionary:
	error=reason;customized=false
	return {"ok":false,"error":reason}

func _read_obj(path:String)->Dictionary:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return {"ok":false,"error":"不能读取 "+path}
	if file.get_length()>65536: return {"ok":false,"error":path+" 超出64 KiB。"}
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK:
		return {"ok":false,"error":"%s 第%d行：%s"%[path,parser.get_error_line(),parser.get_error_message()]}
	if not parser.data is Dictionary:return {"ok":false,"error":path+" 顶层必须为对象。"}
	return {"ok":true,"data":parser.data}

func load_files(source: String=PATH, override_file:String=OVERRIDE_PATH)->Dictionary:
	var base:=_read_obj(source)
	if not base.ok:return _invalid(base.error)
	var checked:=_verify(base.data)
	if not checked.is_empty():return _invalid("基础表："+checked)
	# Valid baseline can still seed a playable party; error always blocks fusion rather than executing this fallback.
	cfg=base.data.duplicate(true)
	if not override_file.is_empty() and FileAccess.file_exists(override_file):
		var over:=_read_obj(override_file)
		if not over.ok:return _invalid(over.error)
		return configure(base.data,over.data)
	return configure(base.data,{})

func configure(base:Variant, overrides:Variant={})->Dictionary:
	var base_error:=_verify(base)
	if not base_error.is_empty():return _invalid("基础表："+base_error)
	if not overrides is Dictionary: return _invalid("覆盖必须是对象。")
	var merged:Dictionary=base.duplicate(true)
	for section in overrides:
		if section not in ["guide","local"] or not overrides[section] is Dictionary:
			return _invalid("只允许覆盖 guide/local 规则对象；非法字段："+str(section))
		for key in overrides[section]:
			if not merged[section].has(key):
				return _invalid("未知规则 "+str(section)+"."+str(key))
			merged[section][key]=overrides[section][key]
	var why:=_verify(merged)
	if not why.is_empty():return _invalid("规则覆盖："+why)
	cfg=merged;error="";customized=not overrides.is_empty()
	return {"ok":true}

func _verify(b:Variant)->String:
	if not b is Dictionary: return "顶层不是规则对象。"
	if b.size()!=4 or b.get("schema")!="kx.fusion/1" or b.get("guide_url")!="https://kx.99.com/guide/pet/huanhua.shtml":
		return "未知字段、版本或来源。"
	for section in RANGES:
		var entries=b.get(section)
		if not entries is Dictionary or entries.size()!=RANGES[section].size()+(1 if section=="guide" else 0):return "参数个数不符："+section
		for key in RANGES[section]:
			var n=entries.get(key);var bounds:Array=RANGES[section][key]
			if not _valid_uint(n) or n<bounds[0] or n>bounds[1]:return section+"."+key+" 需要范围内的整数 "+str(bounds)
	var tiers=b.guide.get("slots")
	if not tiers is Array or tiers.is_empty() or tiers.size()>16:return "槽位表需要1～16档。"
	var previous_min:=-1;var previous_cap:=0
	for t in tiers:
		if not t is Dictionary or t.size()!=2 or not _valid_uint(t.get("min_stars")) or not _valid_uint(t.get("capacity")):
			return "槽位只接受 min_stars 和 capacity 整数。"
		var cur:=int(t.min_stars);var cap:=int(t.capacity)
		if cur>10000 or cap>16 or cur<=previous_min or cap<=previous_cap or (previous_min<0 and cur!=0):
			return "槽位应从0星开始，星级和容量分别严格增加，容量最多16。"
		previous_min=cur;previous_cap=cap
	var start_floor:int=int(b.guide.known_aux_level_floor) if int(b.local.starter_total_stars)>=int(b.guide.higher_star_threshold) else int(b.local.low_star_aux_floor)
	if b.local.starter_main_level<b.guide.main_min_level or b.local.starter_aux_level<start_floor:return "新档样例的主、副等级未满足设置的门槛。"
	return ""
func slots_for(stars: int) -> int:
	if stars < 0 or not error.is_empty() or cfg.is_empty(): return 0
	var capacity := 0
	for row in cfg.guide.slots:
		if stars >= int(row.min_stars): capacity = int(row.capacity)
	return capacity

func calendar_day() -> String:
	return Time.get_date_string_from_system(false)

func _valid_uint(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and v == floor(v) and v >= 0

func _reject(result: Dictionary, code: String, msg: String) -> Dictionary:
	result.ok = false; result.code = code; result.message = msg
	return result

## Safety applies to the offline donor, not an eligibility claim about the original server.
## Compare roster keys and immutable UIDs, never visible names, art or species alone.
static func donor_guard(profile:Dictionary,key:String,pet:Dictionary)->Dictionary:
	var pact=preload("res://game/pet_soul_pact.gd").protection(profile,pet)
	if pact!="":return {"code":"blood_pact","message":pact}
	if pet.get("deployed",true)!=false or pet.get("field_slot","")!="":return {"code":"deployed","message":"出阵伙伴受保护，不能作为副宠。"}
	var roster=profile.get("pets")
	if not roster is Dictionary or not roster.has(key) or roster[key]!=pet:return {"code":"identity","message":"副宠的名册个体已变，未消耗。"}
	var born=pet.get("birth6",{})
	if not born is Dictionary:return {"code":"identity","message":"副宠个体记录不完整，未消耗。"}
	var uid=born.get("uid","")
	if pet.has("birth6") and (not uid is String or uid.is_empty()):return {"code":"identity","message":"副宠缺少可核实的 UID，未消耗。"}
	if pet.has("relief_deputy"):return {"code":"reserve","message":"这只幻兽是已登记的副将，先到「出征」手动撤下该个体。"}
	if pet.has("relief_first_echelon"):return {"code":"reserve","message":"这只幻兽已登记第一梯队，先到「出征」手动撤下该个体。"}
	if uid!="":
		for k in roster:
			if k==key:continue
			var v=roster[k]
			if v is Dictionary and v.get("birth6") is Dictionary and v.birth6.get("uid")==uid:return {"code":"identity","message":"随身名册存在相同 UID，未消耗任何幻兽。"}
	# Verify the complete office ledger once before labeling this exact record.
	# A mismatched old assignment is an error, not a claim that another sibling serves.
	if Home.office_move_reason(profile,key,false)!="":
		return {"code":"office_record","message":"官职与个体归属未能核实，未消耗任何幻兽。"}
	if assigned_donor(profile,key,pet):
		return {"code":"assigned","message":"该幻兽正在任职，先到幻兽官职手动卸任，不能直接消耗。"}
	return {}
## Old saves have no immutable UID. Compare the full old record in memory while the
## confirmation is open instead of assigning a new identity or writing a migration.
static func confirmation_ids(profile:Dictionary,main:String,items:Array)->Dictionary:
	var p=profile.get("pets");var out={}
	if not p is Dictionary or items.is_empty():return {}
	for k in [main]+items:
		if not k is String or not p.get(k) is Dictionary or out.has(k):return {}
		var v=p[k];var b=v.get("birth6",{})
		if not b is Dictionary:return {}
		if v.has("birth6"):
			var uid=b.get("uid","")
			if not uid is String or uid.is_empty() or uid in out.values():return {}
			out[k]=uid
		else:out[k]={"legacy":v.duplicate(true)}
	return out
static func assigned_donor(profile:Dictionary,key:String,pet:Dictionary)->bool:
	var q=profile.get("local_pet_offices",{})
	if not q is Dictionary or not q.get("roles",{}) is Dictionary:return false
	var rec=pet.get("birth6",{});var uid=str(rec.get("uid","")) if rec is Dictionary else ""
	for a in q.get("roles",{}).values():
		if uid!="" and a is Dictionary and a.get("key")==key and a.get("uid")==uid and a.get("type")==pet.get("type_id"):return true
	return false
func qualify(profile: Dictionary, main_id: String, selection: Variant, day: String = "", source:String="", reviewed_crystal_uid:String="") -> Dictionary:
	var pets = profile.get("pets", {})
	var mode := str(profile.get("fusion_mode", "guide"))
	var r := {"ok":false,"code":"","message":"","mode":mode,"slots":0,"main_level":null,"total_stars":null,"aux_min_level":null,
		"daily_used":0,"grass_cost":0,"grass_available":0,"practice_gain":0,"aux_ids":[],"day":day if not day.is_empty() else calendar_day(),"notes":[]}
	if not error.is_empty(): return _reject(r,"config","幻化已停用（规则配置出错）："+error)
	if customized: r.notes.append("当前使用自定义本地参数；与官网默认门槛可能不同。")
	if cfg.is_empty() or mode not in ["guide","quick"]:
		return _reject(r, "mode", "未识别的幻化规则；不会消耗任何物品。")
	if not pets is Dictionary or not pets.has(main_id) or not pets[main_id] is Dictionary:
		return _reject(r,"main_missing","主宠不存在。")
	var main: Dictionary=pets[main_id]
	r.main_level = main.get("level")
	r.total_stars = main.get("total_stars")
	var ids: Array = [selection] if selection is String else selection.duplicate() if selection is Array else []
	r.aux_ids = ids
	var strict := mode == "guide"
	if strict:
		if not _valid_uint(r.main_level) or int(r.main_level) < int(cfg.guide.main_min_level):
			return _reject(r,"main_level","主宠需达到%d级，当前%s级；已有等级和属性保持不变。"%[int(cfg.guide.main_min_level),str(r.main_level)])
		if not _valid_uint(r.total_stars):
			return _reject(r,"unknown_stars","缺少主宠总星级记录，无法核对副宠槽及草；不从内丹、评分或等级推算。")
		r.original_stars=int(r.total_stars)
		var stars:int=maxi(r.original_stars,LocalStar.effective(main))
		r.total_stars=stars
		if stars>r.original_stars:r.notes.append("已确认的单机初值星用作离线门槛；原存普通星不变。")
		r.slots = slots_for(stars)
		var high := stars >= int(cfg.guide.higher_star_threshold)
		r.aux_min_level = int(cfg.guide.known_aux_level_floor) if high else int(cfg.local.low_star_aux_floor)
		if not high: r.notes.append("低星副宠等级门槛为离线配置，官网未给精确数值。")
		if high: r.notes.append("按官网已列副宠等级下限；完整高星分档未公布。")
		var record = main.get("fusion_daily", {})
		var stock = profile.get("fusion_grass",0)
		if not record is Dictionary or not _valid_uint(record.get("used",0)) or not _valid_uint(stock) or not _valid_uint(main.get("fusion_practice",0)):
			return _reject(r,"record","幻化计数、历练或草记录异常；未修改存档。")
		if record.get("day","") == r.day: r.daily_used = int(record.get("used",0))
		var g=Grass.count(profile,source)
		if not g.ok:return _reject(r,"record","旧幻化草记录错误。")
		r.grass_available=int(g.total);r.grass_legacy=int(g.legacy);r.grass_real=int(g.real)
		if not g.verified_real:r.notes.append("发现未能核对的原草实物或付款收据；不计入可消耗数。")
		if high and int(r.daily_used) >= int(cfg.guide.free_per_day): r.grass_cost = int(cfg.local.grass_per_extra_confirmation)
		r.practice_gain = int(cfg.guide.practice_per_confirmation)
	else:
		r.slots = int(cfg.guide.slots[-1].capacity)
		r.notes.append("快速体验：不检查等级、总星、种类或每日草；不累计指南历练或次数。")
	if ids.is_empty(): return _reject(r,"empty","至少选择一只副宠，不必填满。")
	if ids.size() > int(r.slots): return _reject(r,"capacity","此主宠最多放%d只副宠。"%int(r.slots))
	var picked := {}
	for id in ids:
		if not id is String or id == main_id or picked.has(id):
			return _reject(r,"duplicate","副宠不能是主宠，也不能重复占位。")
		picked[id] = true
		if not pets.has(id) or not pets[id] is Dictionary: return _reject(r,"aux_missing","所选副宠不在背包。")
		var sub: Dictionary=pets[id]
		var guard=donor_guard(profile,id,sub)
		if not guard.is_empty():return _reject(r,guard.code,guard.message)
		if strict:
			var kind := str(main.get("type_id",""))
			var crystal=not reviewed_crystal_uid.is_empty() and ids.size()==1 and kind!="" and kind!="109900" and sub.get("type_id")=="109900" and sub.get("birth6",{}).get("uid")==reviewed_crystal_uid and sub.get("birth6",{}).get("acquired",{}).get("egg_item_id")=="10109900"
			if kind.is_empty() or (str(sub.get("type_id",""))!=kind and not crystal):
				return _reject(r,"species","本机仅接入明确同种的副宠；不会按名字、外观或红宠标签推断兼容。")
			if not _valid_uint(sub.get("level")) or int(sub.level)<int(r.aux_min_level):
				return _reject(r,"aux_level","%s未达到当前副宠要求（%d级%s）。"%[str(sub.get("name",id)),r.aux_min_level,"，低星为离线设定" if int(r.total_stars)<int(cfg.guide.higher_star_threshold) else ""])
	if int(r.grass_available)<int(r.grass_cost):
		return _reject(r,"grass","该主宠今日已幻化%d次；本次需要%d棵幻化草，现有%d棵。"%[r.daily_used,r.grass_cost,r.grass_available])
	r.ok = true; r.code = "eligible"; r.message = "条件满足，仅预览。"
	return r
