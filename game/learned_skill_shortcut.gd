extends RefCounted
## A reference to a real learned source technique, not another grant or a combat order.
const Role=preload("res://game/role_creation.gd")
static func canonical(v)->bool:
	if not v is Dictionary or v.size()!=3 or v.get("kind")!="skill" or not Role._exact_int(v.get("school"),1,6):return false
	var id=v.get("id")
	return id is String and id.length()==6 and id.is_valid_int() and int(id)>=100000 and str(int(id))==id
static func owned_receipt(p:Dictionary,ref:Dictionary)->bool:
	if not canonical(ref) or int(Role.get_role(p).get("school_id",0))!=int(ref.school):return false
	var school=int(ref.school);var record=p.get("penglai_lessons" if school==2 else "martial_lessons")
	if not record is Dictionary or not Role._exact_int(record.get("v"),1,1) or record.get("kind")!=("penglai" if school==2 else "school_"+str(school)):return false
	return record.get("known") is Dictionary and Role._exact_int(record.known.get(ref.id),1,12)
static func trainer(h,school:int):
	if h==null or h.book==null or int(Role.get_role(h.profile).get("school_id",0))!=school:return null
	return h.book.school_training if school==2 else h.book.combat_school_advanced.get(school)
static func row(h,ref:Dictionary)->Dictionary:
	if not owned_receipt(h.profile,ref):return {}
	var m=trainer(h,int(ref.school))
	if m==null or not m.ready() or not m.has_method("current_row"):return {}
	var receipt=m.read(h.profile)
	if not receipt.ok or not receipt.known.has(ref.id):return {}
	var x=m.current_row(h.profile,ref.id)
	if not x is Dictionary or x.is_empty() or x.get("id")!=ref.id or x.get("passive",false) or x.get("world_passive",false) or x.get("target_kind","")=="passive":return {}
	return x
static func list(h)->Array:
	var out=[];var school=int(Role.get_role(h.profile).get("school_id",0));var m=trainer(h,school)
	if m==null:return out
	var receipt=m.read(h.profile)
	if not receipt.ok:return out
	var ids=receipt.known.keys();ids.sort()
	for id in ids:
		var ref={"kind":"skill","id":id,"school":school};var r=row(h,ref)
		if not r.is_empty():out.append({"ref":ref,"name":str(r.get("name",id)),"rank":int(receipt.known[id])})
	return out
static func label(h,ref:Dictionary)->String:
	var m=trainer(h,int(ref.get("school",0)))
	return str(m.rows.get(ref.id,{}).get("name",ref.id)) if m!=null else str(ref.id)
static func key(h,hud,e:InputEvent,bindings)->bool:
	if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.ctrl_pressed or e.shift_pressed or e.meta_pressed:return false
	var k=int(e.keycode if e.keycode!=0 else e.physical_keycode)-int(KEY_F1)+1
	if k<1 or k>8 or not is_instance_valid(h) or h.training or h.block_save or h.screen!="battle" or not is_instance_valid(h.stage):return false
	var focus=h.get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit or h._player_settings_modal() or not hud.is_visible_in_tree() or hud.modes not in ["order","aim","magic","list"]:return false
	var keys=bindings.state(h.profile)
	if not keys.ok:return false
	var ref=keys.slots.get(str(k));if not canonical(ref):return false
	if h.sim==null or h.sim.actor!="hero1" or h.sim.yuan_active!="hero" or h.automated or h.sim.result!="" or h.battle_presentation_blocked() or hud.cast_lock:
		h.tell("此快捷位只在本人可以下指令时选择法术。");return true
	var r=row(h,ref)
	if r.is_empty() or h.sim._school_rows.get(ref.id,{}).is_empty() or int(h.sim._school_rows[ref.id].get("rank",1))!=int(r.get("rank",1)):
		h.tell("这场未核实本人已学的此法术；未用其他同名技能代替。");return true
	for a in h.sim.actions():
		if a.id!=ref.id:continue
		if not a.enabled or h.sim.targets(ref.id).is_empty():h.tell("现在不能用"+str(r.name)+"；"+str(a.get("description","请检查法力、前置和目标。")));return true
		h.pick_battle_command(ref.id);return true # arms exactly the normal command; only a later real target click acts/spends
	h.tell("当前行动者没有此主动指令。");return true
