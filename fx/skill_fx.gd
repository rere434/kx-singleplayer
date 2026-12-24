extends Node2D
## FX presentation never changes game state. Positions supplied in this Node2D's local space.
signal action_cue(skill_id: String, phase: String, source_action: int)
signal asset_missing(skill_id: String, field: String, name: String, reason: String)
const ExternalAudio = preload("res://audio/external_audio.gd")
const EffectLists=preload("res://fx/native_effect_lists.gd")
var effect_lists=EffectLists.new()
var pet_direct_media=EffectLists.new()
var _presentation_scale=1.0
var audio := ExternalAudio.new()
var routes := {}
var groups := {}
var cache_root := ""
var active: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _textures := {}
var issued_fx := 0
var issued_sounds := 0
var missing_counts := {}
var view_factor := 1.0 # UI zoom; does not change time.
var last_action := ""

func setup(asset_root: String, cache_dir: String = "") -> bool:
	clear_fx()
	routes.clear()
	groups.clear()
	_textures.clear()
	cache_root = cache_dir if not cache_dir.is_empty() else OS.get_environment("KX_FX_CACHE")
	if cache_root.is_empty():
		cache_root = "user://kx_fx"
	if audio.get_parent() == null:
		add_child(audio)
	var path := cache_root.path_join("effects.json")
	var result: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not result is Dictionary or result.get("version", 0) != 1:
		effect_lists.setup(asset_root,cache_root,{})
		pet_direct_media.setup_pet_direct(asset_root,cache_root,{},"")
		audio.setup(asset_root)
		return false
	routes = result.get("routes", {})
	groups = result.get("groups", {})
	effect_lists.setup(asset_root,cache_root,result)
	var pet_profile=result.get("petBatchMediaCandidates",{})
	pet_direct_media.setup_pet_direct(asset_root,cache_root,pet_profile if pet_profile is Dictionary else {},str(result.get("materialPolicy","")))
	audio.setup(asset_root,result.get("audio", {}))
	return not routes.is_empty()

func describe(id: Variant, level: int = 1) -> Dictionary:
	return routes.get(str(id) + ":" + str(level), {})

func material_notice(id:Variant,level:int=1)->String:
	var route:=describe(id,level)
	if route.is_empty():return "无本机技能缓存"
	var absent=0;var unpainted=0;var part=0;var unique={};var notes=[]
	for ref in route.get("groups",[]):
		var name_=str(ref.name)
		if unique.has(name_):continue
		unique[name_]=true
		if effect_lists.is_composite(name_):
			var layers=effect_lists.phase_leaves(str(id),level,ref,route)
			if layers.is_empty():notes.append("原组合未核/未准备："+name_)
			else:
				var available=0
				for leaf in layers:
					if effect_lists.check_child(leaf.group,groups).get("ok",false) and _material_texture(str(leaf.group))!=null:
						available+=1
						part+=groups[leaf.group].get("missing",[]).size()
				if available<layers.size():notes.append("原组合%s：%d/%d子组可绘"%[name_,available,layers.size()])
			continue
		var info:Dictionary=groups.get(name_,{})
		if not info.has("src"):
			if info.get("status","")=="no_renderable_material" and not info.get("missing",[]).is_empty():unpainted+=1
			else:absent+=1
		else:part+=info.get("missing",[]).size()
	var unavailable=[]
	if unpainted:
		if absent:unavailable.append("缺%d组原演出"%absent)
		unavailable.append("%d组有动作、无可用贴图"%unpainted)
		if part:unavailable.append("另缺%d层材质"%part)
	elif absent and part:unavailable.append("缺%d组 / %d层材质"%[absent,part])
	elif absent:unavailable.append("缺%d组原演出"%absent)
	elif part:unavailable.append("缺%d层材质"%part)
	notes.append_array(unavailable)
	return " / ".join(notes)

func missing_audio_refs(id:Variant,level:int=1)->Array:
	var missing:Array=[]
	for v in describe(id,level).get("sounds",{}).values():
		var k=str(v).to_lower()
		if not audio.inventory.has(k) or not FileAccess.file_exists(audio.source_root.path_join(audio.inventory[k])):
			if not k in missing:missing.append(k)
	return missing

func _missing(id: String, field: String, key: String, reason: String) -> void:
	var s := field + "/" + key + "/" + reason
	missing_counts[s] = int(missing_counts.get(s,0)) + 1
	asset_missing.emit(id,field,key,reason)

# Decode only exact, safe prepared source atlas; a manifest entry alone
# cannot hold the presentation gate open if the actual file is missing/bad.
func _material_texture(key:String):
	if _textures.has(key):return _textures[key]
	var g:Dictionary=groups.get(key,{})
	var rel=str(g.get("src",""))
	if rel.contains("..") or not rel.begins_with("atlases/") or rel.count("/")!=1 or not FileAccess.file_exists(cache_root.path_join(rel)):return null
	var img=Image.load_from_file(cache_root.path_join(rel))
	if not img or img.is_empty():return null
	if _textures.size()>=16:_textures.erase(_textures.keys()[0])
	_textures[key]=ImageTexture.create_from_image(img)
	return _textures[key]

func _push_layer(id:String,ref:Dictionary,pos:Vector2)->bool:
	var key:=str(ref.name)
	if effect_lists.is_composite(key):
		_missing(id,str(ref.field),key,"composite parent is not a direct atlas")
		return false
	var g:Dictionary=groups.get(key,{})
	if not g.has("src"):
		_missing(id,str(ref.field),key,g.get("status","not prepared"))
		return false
	var tex=_material_texture(key)
	if tex==null:
		_missing(id,str(ref.field),key,"atlas unreadable")
		return false
	active.append({"meta":g,"texture":tex,"pos":pos,"time":0.0,"screen":ref.anchor=="screen","source_group":key,"anchor_kind":ref.anchor,"skill_id":id})
	issued_fx += 1
	queue_redraw()
	return true

# Child layers inherit the original phase's exact positional anchor. They
# are only art, never additional source actions, sounds, hits or game state.
func _push_phase_ref(sid:String,level:int,ref:Dictionary,pos:Vector2,caster:Vector2,target:Vector2,route:Dictionary)->bool:
	var parent=str(ref.name)
	if not effect_lists.is_composite(parent):return _push_layer(sid,ref,pos)
	var leaves=effect_lists.phase_leaves(sid,level,ref,route)
	if leaves.is_empty():
		_missing(sid,str(ref.field),parent,effect_lists.failure);return false
	var shown=false
	for leaf in leaves:
		var key=str(leaf.group);var verified=effect_lists.check_child(key,groups)
		if not verified.get("ok",false):
			_missing(sid,str(ref.field),key,str(verified.get("reason","original composite child unavailable")));continue
		if _material_texture(key)==null:
			_missing(sid,str(ref.field),key,"original composite child atlas unreadable");continue
		var child=ref.duplicate();child.name=key
		var delay=float(leaf.delay_ms)*.001*_presentation_scale
		if delay<=0.:
			shown=_push_layer(sid,child,pos) or shown
		else:
			_queue.append({"id":sid,"ph":ref.phase,"src":caster,"dst":target,"pos":pos,"parent":parent,"child_ref":child,"level":level,"time":delay})
			shown=true
	return shown


func play_phase(id: Variant, phase: String, caster: Vector2, target: Vector2, level: int = 1, impact: Dictionary = {}) -> bool:
	var sid := str(id)
	var r := describe(sid, level)
	if r.is_empty():
		_missing(sid,"skill",sid,"level absent")
		return false
	if phase=="hit" and impact.has("contacts") and impact.contacts.is_empty():return false # no second hit for defeated targets
	var fields: Dictionary = r.actions
	var gate := {"intone":"bHasIntone","attack":"bHasAtk","hit":"bHasHit","back":"bHasBack"}
	if not gate.has(phase) or int(fields.get(gate[phase],0)) == 0:
		return false
	var source_action := int(fields.get({"intone":"uIntoneAction","attack":"uAtkAction","hit":"uHitAction","back":"uBackAction"}[phase],0))
	last_action = sid + ":" + phase + ":" + str(source_action)
	action_cue.emit(sid,phase,source_action)
	var sounded := false
	var sound := str(r.sounds.get(phase,""))
	if not sound.is_empty():
		if audio.play(sound):
			sounded = true
			issued_sounds += 1
		else: _missing(sid,phase+"Sound",sound,"external audio absent")
	var shown := false
	for ref in r.groups:
		if ref.phase != phase:
			continue
		if phase=="hit" and ref.anchor=="target" and impact.has("contacts"):
			for contact in impact.contacts:shown=_push_phase_ref(sid,level,ref,contact.pos,caster,target,r) or shown
			continue
		var pos := caster if ref.anchor == "caster" else target
		if phase=="hit" and ref.anchor=="ground" and impact.has("ground"):pos=impact.ground
		if ref.anchor == "screen":
			pos = get_global_transform_with_canvas().affine_inverse() * get_viewport_rect().get_center()
		shown = _push_phase_ref(sid,level,ref,pos,caster,target,r) or shown
	return shown or sounded

func play_skill(id: Variant, caster: Vector2, target: Vector2, level: int = 1, impacts: Array = []) -> bool:
	var r := describe(id,level)
	if r.is_empty():
		_missing(str(id),"skill",str(id),"level absent")
		return false
	var a: Dictionary = r.actions
	var t := maxf(0,float(a.uTimeDelayBeforeStart)) / 1000.0
	for ph in ["intone","attack","hit","back"]:
		var gate: String = {"intone":"bHasIntone","attack":"bHasAtk","hit":"bHasHit","back":"bHasBack"}[ph]
		if int(a.get(gate,0)) == 0: continue
		var count := clampi(int(a.uHitCount),1,64) if ph=="hit" else 1
		for i in count:
			var step := {"id":id,"ph":ph,"src":caster,"dst":target,"level":level,"time":t}
			if ph=="hit" and i<impacts.size():step.impact=impacts[i]
			if t <= 0: play_phase(id,ph,caster,target,level,step.get("impact",{}))
			else: _queue.append(step)
			if ph == "hit" and i < count-1: t += maxf(0,float(a.uHitInterval))/1000.0
		if ph == "intone": t += maxf(0,float(a.uIntoneDelay))/1000.0
		if ph == "attack": t += maxf(0,float(a.uAtkDelay))/1000.0
	if int(a.bHasFly):
		_missing(str(id),"uFlyIndex",str(a.uFlyIndex),"flight not implemented")
	return true

# Drop pending/visible art belonging to the retired occupant. Other targets still receive
# their original layers; never let a delayed hit on the old pet land on its replacement.
func retire_seat(id:String,body:Vector2,feet:Vector2)->void:
	var retained:Array[Dictionary]=[]
	for ev in _queue:
		if ev.src.is_equal_approx(body):continue
		if ev.has("impact") and ev.impact.has("contacts"):
			var before=ev.impact.contacts.size()
			ev.impact.contacts=ev.impact.contacts.filter(func(c):return str(c.get("id",""))!=id and not c.pos.is_equal_approx(body))
			if before>0 and ev.impact.contacts.is_empty():continue
			var count_after=ev.impact.contacts.size()
			if count_after<before and ev.impact.has("ground"):
				ev.impact.ground=(ev.impact.ground*before-feet*(before-count_after))/float(count_after)
		elif ev.ph=="hit" and ev.dst.is_equal_approx(body):continue
		retained.append(ev)
	_queue=retained
	active=active.filter(func(s):return not (s.anchor_kind in ["target","caster","ground"] and (s.pos.is_equal_approx(body) or s.pos.is_equal_approx(feet))))
	queue_redraw()

# A next accepted action invalidates only turn-owned layers; authoritative
# ongoing states survive until the separately verified snapshot expires.
func retire_turn_fx()->void:
	_presentation_scale=1.
	active=active.filter(func(q):return q.has("status_key"))
	_queue.clear()
	audio.retire_action_voices()
	queue_redraw()

func presentation_timings()->Dictionary:
	var duration=0.;var has_media=false;var ready=[]
	for q in active:
		if q.has("status_key"):continue
		has_media=true
		duration=maxf(duration,clampf(float(q.meta.get("duration",0.))-float(q.time),0.,20.))
	var heard=audio.presentation_span()
	if heard>0.:has_media=true;duration=maxf(duration,clampf(heard,0.,20.))
	# Empty contact hit steps are known no-ops (e.g. after true defeat).
	# They never extend a native gate or generate a late effect.
	_queue=_queue.filter(func(q):return not (q.ph=="hit" and q.get("impact",{}).has("contacts") and q.impact.contacts.is_empty()))
	for q in _queue:
		var t=maxf(0.,float(q.time))
		if q.has("child_ref"):
			var child=str(q.child_ref.name)
			if effect_lists.check_child(child,groups).get("ok",false) and _material_texture(child)!=null:
				has_media=true;duration=maxf(duration,t+clampf(float(groups[child].get("duration",0.)),0.,20.));ready.append({"id":str(q.id),"phase":q.ph,"at":t,"child_group":child})
			continue
		duration=maxf(duration,t)
		var r=describe(q.id,int(q.level));var avail=false
		for ref in r.get("groups",[]):
			if ref.phase!=q.ph:continue
			if effect_lists.is_composite(str(ref.name)):
				for leaf in effect_lists.phase_leaves(str(q.id),int(q.level),ref,r):
					var child=str(leaf.group)
					if effect_lists.check_child(child,groups).get("ok",false) and _material_texture(child)!=null:
						avail=true;duration=maxf(duration,t+float(leaf.delay_ms)*.001+clampf(float(groups[child].get("duration",0.)),0.,20.))
				continue
			if _material_texture(str(ref.name))!=null:
				avail=true
				duration=maxf(duration,t+clampf(float(groups[ref.name].get("duration",0.)),0.,20.))
		var sound=str(r.get("sounds",{}).get(q.ph,""))
		if not sound.is_empty():
			var n=audio.source_length(sound)
			if n>=0.:avail=true;duration=maxf(duration,t+clampf(n,0.,20.))
		if avail:has_media=true;ready.append({"id":str(q.id),"phase":q.ph,"at":t})
	return {"span":duration,"has_media":has_media,"ready":ready}

func scale_pending_presentation(factor:float)->void:
	_presentation_scale*=factor
	for q in _queue:q.time=float(q.time)*factor

func clear_fx() -> void:
	_presentation_scale=1.
	active.clear()
	_queue.clear()
	queue_redraw()

# Native status art exists only when the original table's exact group
# exists. Looping a baked native sequence while authoritative status is
# active is a local timing policy; no replacement graphic is synthesized.
func status_layer(id:String,key:String,ref:Dictionary,pos:Vector2)->bool:
	for slot in active:
		if slot.get("status_key")==key:
			slot.pos=pos;slot.skill_id=id;return true
	if not _push_layer(id,ref,pos):return false
	active[-1].status_key=key
	return true

func prune_status(keys:Dictionary)->void:
	var before=active.size()
	active=active.filter(func(slot):return not slot.has("status_key") or keys.has(slot.status_key))
	if active.size()!=before:queue_redraw()

func _process(dt: float) -> void:
	if active.is_empty() and _queue.is_empty(): return
	for slot in active:
		slot.time += dt
		if slot.has("status_key") and float(slot.meta.duration)>0.:slot.time=fmod(float(slot.time),float(slot.meta.duration))
	var redraw := not active.is_empty()
	active = active.filter(func(s): return s.time < float(s.meta.duration))
	var todo := _queue
	_queue = []
	for ev in todo:
		ev.time -= dt
		if ev.time <= 0:
			if ev.has("child_ref"):
				var key=str(ev.child_ref.name)
				if effect_lists.check_child(key,groups).get("ok",false):_push_layer(str(ev.id),ev.child_ref,ev.pos)
			else:play_phase(ev.id,ev.ph,ev.src,ev.dst,ev.level,ev.get("impact",{}))
		else: _queue.append(ev)
	if redraw: queue_redraw()

func _draw() -> void:
	for slot in active:
		var g: Dictionary = slot.meta
		var n := mini(int(g.frames)-1,int(float(slot.time)*float(g.fps)))
		var cols := int(g.cols)
		var cell := Vector2(g.cellW,g.cellH)
		var extent := float(g.displayW)*view_factor*(float(g.screenScale) if slot.screen else 1.0)
		var sz := Vector2(extent,extent*cell.y/cell.x)
		var src := Rect2(Vector2(n%cols,floori(float(n)/cols))*cell,cell)
		var dest := Rect2(slot.pos-Vector2(g.anchor[0],g.anchor[1])*sz,sz)
		draw_texture_rect_region(slot.texture,dest,src)
