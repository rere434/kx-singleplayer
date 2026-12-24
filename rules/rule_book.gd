extends RefCounted
## 校验后整体替换，失败则保留原配置；JSON 只包含标量且不允许引入任意资源。
const DefaultRules = preload("res://rules/default_rules.tres")
const Accessories=preload("res://game/accessory_catalog.gd")
var quality_source=preload("res://game/quality_source.gd").new()
var addition_source=preload("res://game/addition_source.gd").new()
var seal_source=preload("res://game/equipment_seal_source.gd").new()
var refine_source=preload("res://game/equipment_refine_source.gd").new()
var dragon_source=preload("res://game/equipment_dragon_source.gd").new()
var attach_source=preload("res://game/equipment_attach_source.gd").new()
var high_add_source=preload("res://game/equipment_high_add_source.gd").new()
var socket_source=preload("res://game/socket_source.gd").new()
var wear_source=preload("res://game/durability_source.gd").new()
var accessory_status={"ok":false,"count":0,"message":"未载入扩展装备。"}
var pet_offices=preload("res://game/pet_offices.gd").new()
var pet_arts=preload("res://game/pet_arts.gd").new()
var pet_core=preload("res://game/pet_core.gd").new()
const Temper=preload("res://game/pet_tempering_receipts.gd")
var tempering_context:Dictionary={}
var tempering_enabled=false
var native_traits=preload("res://game/native_pet_traits.gd").new()
var vital_effects=preload("res://game/vital_draughts.gd").new()
var legacy_items: Dictionary={}
var combat_school_advanced:Dictionary={}
var school_training=preload("res://game/penglai_ranks.gd").new()
var experience_source=preload("res://game/experience_curve.gd").new()
var hero_training=preload("res://game/hero_growth.gd").new()
var values: Dictionary = {}
var iron_weapon_facts:Dictionary={} # Checked source facts only; not saved with the character.
var armor=preload("res://game/local_loadout.gd").new()
var catalog: Dictionary = {}
var encounter: Dictionary = {}
var schema: Dictionary = {}
## Private battle variants customize only encounter slots; readonly source-backed training services
## keep their actual loaded tables, while mutable encounter and item/weapon facts stay local.
var lower_window_source=null # Only parsed source data for a shop, never a player or payment. Not copied to battles.
var egg_catalog
func attach_egg_source(source:String,births)->void:
	egg_catalog=load("res://game/egg_catalog.gd").new()
	egg_catalog.configure(source,births)
	pet_core.births=births
	pet_offices.load_original(source,births)
	refresh_tempering(source)
func refresh_tempering(source:String)->void:
	var cfg=Temper.config();tempering_enabled=not cfg.is_empty() and cfg.enabled
	tempering_context=Temper.context(source) if tempering_enabled else {}
func snapshot_for_battle(target)->void:
	target.egg_catalog=egg_catalog
	target.values=values.duplicate(true)
	target.encounter=encounter.duplicate(true)
	target.catalog=catalog.duplicate(true)
	target.schema=schema.duplicate(true)
	target.legacy_items=legacy_items.duplicate(true)
	target.quality_source=quality_source
	target.addition_source=addition_source
	target.seal_source=seal_source
	target.refine_source=refine_source
	target.dragon_source=dragon_source
	target.attach_source=attach_source
	target.high_add_source=high_add_source
	target.socket_source=socket_source
	target.wear_source=wear_source
	target.accessory_status=accessory_status.duplicate(true)
	target.iron_weapon_facts=iron_weapon_facts.duplicate(true)
	target.armor=armor
	target.native_traits=native_traits
	target.vital_effects=vital_effects
	target.pet_arts=pet_arts
	target.pet_offices=pet_offices
	target.pet_core=pet_core
	target.tempering_context=tempering_context.duplicate(true)
	target.tempering_enabled=tempering_enabled
	target.school_training=school_training
	target.hero_training=hero_training
	target.experience_source=experience_source
	target.combat_school_advanced=combat_school_advanced.duplicate()
func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
func setup(overrides: Dictionary = {}, preset: Resource = DefaultRules) -> Dictionary:
	var s = _json("res://rules/schema.json")
	var cat = _json("res://rules/source_catalog.json")
	if not s is Dictionary or not cat is Dictionary or preset == null: return {"ok":false,"errors":["缺少规则或资料文件。"]}
	var enc=_json("res://rules/demo_encounter.json")
	var enc_errors:=_validate_encounter(enc,cat)
	if not enc_errors.is_empty(): return {"ok":false,"errors":enc_errors}
	var errors: Array = []
	var next := {}
	for k in overrides:
		if not s.has(k): errors.append("未知参数 "+str(k))
	for k in s:
		var meta:Dictionary=s[k]
		var v=overrides.get(k,preset.get(k))
		var base=preset.get(k)
		if base==null: errors.append("缺参数 "+k);continue
		var good:bool=false
		match typeof(base):
			TYPE_BOOL: good=typeof(v)==TYPE_BOOL
			TYPE_STRING: good=v is String and v in meta.choices
			TYPE_FLOAT,TYPE_INT:
				if typeof(v) in [TYPE_FLOAT,TYPE_INT]:
					good=is_finite(float(v)) and v>=meta.min and v<=meta.max and (typeof(base)!=TYPE_INT or v==floor(v))
					if good: v=int(v) if typeof(base)==TYPE_INT else float(v)
		if good: next[k]=v
		else: errors.append("非法参数 "+k+" = "+str(v))
	if errors.is_empty() and next.hp_wave_min>next.hp_wave_max: errors.append("剑气千秋伤害下限不能高于上限")
	if errors.is_empty():
		vital_effects=preload("res://game/vital_draughts.gd").new()
		quality_source=preload("res://game/quality_source.gd").new()
		addition_source=preload("res://game/addition_source.gd").new()
		socket_source=preload("res://game/socket_source.gd").new()
		wear_source=preload("res://game/durability_source.gd").new()
		combat_school_advanced={}
		armor=preload("res://game/local_loadout.gd").new()
		school_training=preload("res://game/penglai_ranks.gd").new()
		values=next;schema=s;catalog=cat;encounter=enc;legacy_items=cat.items.duplicate(true);accessory_status={"ok":false,"count":0,"message":"未载入扩展装备。"}
	return {"ok":errors.is_empty(),"errors":errors}
func load_override_file(path:String) -> Dictionary:
	var content=_json(path)
	if not content is Dictionary: return {"ok":false,"errors":["覆盖文件必须是可读 JSON 对象。"]}
	return setup(content)


func _validate_encounter(enc:Variant,c:Dictionary,enemy_count:int=2,disaster_private:bool=false)->Array:
	# Base roster stays six; explicitly checked private encounters may add enemy seats.
	var formation=preload("res://game/local_battle_formation.gd")
	var seats=formation.disaster_ids(enemy_count) if disaster_private else formation.ids(enemy_count)
	if seats.is_empty() or not enc is Dictionary or not enc.get("units") is Array or enc.units.size()!=4+enemy_count:return ["编队需要四个友方模板及指定的2至10个敌方模板。"]
	if not enc.get("player_auto") is Dictionary or not enc.get("enemy_auto") is Dictionary:return ["缺少自动行动优先级"]
	var ids=["hero1","hero2","pet1","pet2"]+seats
	var errors=[]
	for i in ids.size():
		var u=enc.units[i]
		if not u is Dictionary or u.get("id")!=ids[i] or not u.get("skills") is Array or str(u.get("name","")).is_empty():return ["编队ID/技能列表/名字有误"]
		for key in ["hp","mp","atk","def","spd"]:
			var n=u.get(key)
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n!=floor(n) or n<=0 or n>100000:errors.append("非法编队数值 "+u.id+"."+key)
		for sk in u.skills:
			if not c.skills.has(sk):errors.append("未找到编队技能 "+str(sk))
		var ai=enc.player_auto.get(u.id,enc.enemy_auto.get(u.id))
		if not ai is Array or not "attack" in ai:return ["自动行动缺少普攻保底："+u.id]
		for sk in ai:
			if not sk in u.skills and sk not in ["attack","defend"]:errors.append("自动行动含未习得技能 "+str(sk))
	return errors

func load_native_traits(source:String)->Dictionary:
	pet_arts.load_local(source)
	var r=native_traits.load_local(source)
	pet_core.load_local(source,native_traits)
	return r

func load_quality(source:String)->Dictionary:
	quality_source=preload("res://game/quality_source.gd").new()
	for id in catalog.items.keys():
		if catalog.items[id].has("quality_rank"):catalog.items.erase(id)
	if not accessory_status.ok or not quality_source.load_local(source,catalog.items):return {"ok":false,"count":0,"message":quality_source.error}
	var all_accessories=quality_source.all_accessories()
	for id in all_accessories:
		if id not in Accessories.IDS:catalog.items[id]=all_accessories[id].duplicate()
	return {"ok":true,"count":quality_source.edges.size(),"message":"同等级四次升品，无按同名跨物品穿戴。"}

func load_additions(root:String)->bool:
	for id in catalog.get("items",{}):catalog.items[id].erase("addition_rows")
	addition_source=preload("res://game/addition_source.gd").new()
	if not addition_source.load_local(root,quality_source):return false
	var all_additions=addition_source.all_accessory_rows()
	for id in all_additions:
		if catalog.items.has(id):catalog.items[id].addition_rows=all_additions[id].bonus.duplicate(true)
	return true

func load_sockets(root:String)->bool:
	for id in catalog.get("items",{}):
		catalog.items[id].erase("socket_mana");catalog.items[id].erase("socket_gems")
	socket_source=preload("res://game/socket_source.gd").new()
	if not socket_source.load_local(root):return false
	var all_sockets=socket_source.all_accessory_items()
	for id in all_sockets:
		if catalog.items.has(id):
			catalog.items[id].socket_mana=all_sockets[id].mp;catalog.items[id].socket_gems=all_sockets[id].gems.duplicate(true)
	return true

func load_durability(path:String)->bool:
	wear_source=preload("res://game/durability_source.gd").new()
	return wear_source.load_local(path)

func load_accessories(source:String)->Dictionary:
	refine_source=preload("res://game/equipment_refine_source.gd").new();refine_source.root=source
	dragon_source=preload("res://game/equipment_dragon_source.gd").new();dragon_source.root=source
	attach_source=preload("res://game/equipment_attach_source.gd").new();attach_source.root=source
	high_add_source=preload("res://game/equipment_high_add_source.gd").new();high_add_source.root=source
	seal_source=preload("res://game/equipment_seal_source.gd").new();seal_source.load_local(source)
	wear_source=preload("res://game/durability_source.gd").new()
	socket_source=preload("res://game/socket_source.gd").new()
	addition_source=preload("res://game/addition_source.gd").new()
	quality_source=preload("res://game/quality_source.gd").new()
	if catalog.is_empty():return {"ok":false,"count":0,"message":"基础规则尚未载入。"}
	catalog.items=legacy_items.duplicate(true)
	var r=Accessories.read_external(source)
	if r.ok:catalog.items=r.items
	accessory_status={"ok":r.ok,"count":r.count,"message":r.message}
	return accessory_status.duplicate()

func load_school_training(source:String,cancelled:Callable=Callable())->Dictionary:
	var batch={}
	school_training.batch_text=batch
	var base=school_training.load_source(source)
	school_training.batch_text=null
	combat_school_advanced={}
	for faction in [1,3,4,5,6]:
		if cancelled.is_valid() and cancelled.call():return {"ok":false,"message":"已取消。"}
		var model=preload("res://game/martial_school.gd").new().setup_school(faction)
		model.batch_text=batch
		model.load_source(source)
		model.batch_text=null
		combat_school_advanced[faction]=model
	return base
