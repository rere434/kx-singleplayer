extends Control
## A real player-initiated map prop course, not a recovered server spawn or loot table.
const Assets=preload("res://world/break_assets.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Roles=preload("res://game/role_creation.gd")
var hud
var w
var host
var cfg:Dictionary={}
var proof:Dictionary={}
var looks:Array=[]
var idx:=0
var hits:=0
var cleared:=0
var prop
var button:Button
var label:Label
var cell:=Vector2i(-1,-1)
var phase:="off"
var clip_left:=0.
var cooldown:=0.
var hero_left:=0.
var hero_actor
var world_id:=""
var ended_n:=0
var next_index:=0
var message:=""
func setup(h,world,app)->void:
	name="BreakCourse";hud=h;w=world;host=app
	set_anchors_and_offsets_preset(PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	button=Button.new();button.name="StrikeOriginalProp";button.text="";button.focus_mode=Control.FOCUS_NONE;button.flat=true
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for theme in ["normal","hover","pressed","focus","disabled"]:button.add_theme_stylebox_override(theme,StyleBoxEmpty.new())
	add_child(button);button.pressed.connect(try_strike)
	label=hud._label(15,hud.GOLD);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;add_child(label)
	button.hide();label.hide()
	w.map_changed.connect(func(_id):stop_course())
func say(s:String)->void:
	message=s;w.notice.emit(s)
func _context()->bool:
	return is_instance_valid(w) and is_visible_in_tree() and host.screen=="world" and not host.training and not host.block_save and not Roles.get_role(host.profile).is_empty() and w._m.get("external",false) and not w._tour and not w._occupied and not w._merchant_open() and (not is_instance_valid(w._poi_dialog) or not w._poi_dialog.visible)
func _reset_hero()->void:
	if is_instance_valid(hero_actor) and hero_actor.action=="source:401":hero_actor.set_action("walk" if w._walk else "idle")
	hero_left=0.;hero_actor=null
func _drop()->void:
	if is_instance_valid(prop) and not prop.is_queued_for_deletion():prop.hide();prop.queue_free()
	prop=null;label.hide();button.hide()
func stop_course()->void:
	_reset_hero();_drop();phase="off";world_id="";cooldown=0;clip_left=0
func toggle_course()->bool:
	if phase!="off":stop_course();say("已收起演武物件。");return true
	if not _context():return false
	cfg=Assets.settings()
	if cfg.is_empty():say("演武配置有误；没有摆放物件。");return false
	if not cfg.enabled:say("本地演武已关闭。");return false
	if w._ready_count<=0 or w._ready_count!=w._ref_count or not w._m.get("missing_layers",[]).is_empty() or not w.has_viewable_source_terrain():
		say("当前地图底图不全，不在缺图上布阵。");return false
	proof=Assets.glyph_source(w._s)
	if proof.is_empty():say("本机缺少一致的物件受击与破碎配置，不用替身。");return false
	looks=Assets.catalog(w._s)
	if looks.is_empty():say("没有可击破的完整原物件。");return false
	var full=looks.duplicate();looks=[]
	for n in mini(int(cfg.max_targets),full.size()):looks.append(full[(next_index+n)%full.size()])
	idx=0;cleared=0;hits=0
	world_id=w._current_id
	return _place()
func _place()->bool:
	var avoid=[w._cell,w._entry,w._quest,w._poi_cell]
	var best:=-1.;var found:=Vector2i(-1,-1);var src:Vector2i=w._cell
	for dx in range(-4,5):
		for dy in range(-4,5):
			var off=Vector2i(dx,dy);var next=src+off
			if maxi(absi(dx),absi(dy))<2 or maxi(absi(dx),absi(dy))>4 or next in avoid or not w.is_reachable_cell(next):continue
			var adj=false
			for offset in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				if w.is_reachable_cell(next+offset) and w._can_step(next+offset,next):adj=true;break
			if not adj:continue
			var diff:Vector2=w._xy(next)-w._feet
			var score:=1000.-absf(diff.x-(112. if idx%2==0 else -112.))-.7*absf(diff.y+8.)
			if score>best:best=score;found=next
	if found.x<0:stop_course();say("近处没有可走到的演武空地。");return false
	_drop();var fresh=Avatar.new();fresh.name="OriginalDestructible";w._plane.add_child(fresh)
	if not fresh.configure(w._root,"object_"+str(looks[idx]),"idle") or not fresh.has_source_action(320) or not fresh.has_source_action(330):
		fresh.queue_free();stop_course();say("本机原物件蒙皮或动作不符；不显示假模型。");return false
	# A single repeated pose is not a substitute for a real destruction motion.
	for code in [320,330]:
		var clip=fresh._clips["source:"+str(code)]
		if clip.frames<2 or clip.tracks[0].keys.size()<2:
			fresh.queue_free();stop_course();say("原物件缺少有效动作帧。");return false
	var tex=w._s.texture(w._s._under(w._root,"c3/destroyedrole/%s/1.dds"%looks[idx]))
	if tex==null or tex.get_image()==null or not tex.get_image().get_used_rect().has_area():
		fresh.queue_free();stop_course();say("原物件纹理不能显示。");return false
	prop=fresh;cell=found;fresh.position=w._xy(cell);fresh.set_height_px(cfg.height)
	hits=0;cooldown=0.;clip_left=0.;phase="ready"
	label.show();button.show();_position()
	say("破阵演武 %d/%d：点击地上的物件，走近后再点一下出招。" %[idx+1,looks.size()]);return true
func in_reach()->bool:
	if not w._route.is_empty() or w._feet.distance_to(w._xy(w._cell))>1.:return false
	var d:Vector2i=w._cell-cell
	return maxi(absi(d.x),absi(d.y))<=int(cfg.get("reach_steps",1)) and (d==Vector2i.ZERO or w._can_step(w._cell,cell))
func approach()->bool:
	var best:=-1.;var found=Vector2i(-1,-1)
	for d in w.DIRS:
		var n:Vector2i=cell+d
		if not w.is_reachable_cell(n) or not w._can_step(n,cell):continue
		var dist:float=w._xy(n).distance_to(w._feet)
		if best<0 or dist<best:best=dist;found=n
	if found.x>=0 and w.move_to_cell(found,false,true):say("正走近物件；到位后再点物件出招。");return true
	say("此处没有可达的攻击站位。");return false
func try_strike()->bool:
	if not _context() or world_id!=w._current_id or not is_instance_valid(prop) or phase!="ready":return false
	if not in_reach():return approach()
	if cooldown>0:return false
	if not is_instance_valid(w._actor) or not w._actor.has_source_action(401):say("当前角色缺少可用的原挥击动作。");return false
	var last=hits+1>=int(cfg.strikes)
	var code:int=proof.smash if last else proof.wound
	if not prop.play_source_action(code):say("本机物件动作不可播放。");return false
	w._face=1 if prop.position.x>w._feet.x else -1;w._actor.set_facing(w._face)
	w._actor.play_source_action(401);w._actor.reset_action();hero_actor=w._actor;hero_left=proof.attack_ms/1000.
	hits+=1;prop.reset_action();cooldown=proof.interval_ms/1000.;phase="breaking" if last else "wound"
	clip_left=float(prop._active.frames)/prop.FPS if last else minf(float(prop._active.frames)/prop.FPS,proof.wound_ms/1000.)
	_position();return true
func _position()->void:
	if not is_instance_valid(prop):return
	var pos:Vector2=prop.get_global_transform_with_canvas().origin
	var scale_factor:float=w._camera_scale()
	var h:float=cfg.height*scale_factor;var width:=maxf(42,h*.95)
	button.position=pos-Vector2(width/2,h);button.size=Vector2(width,h)
	label.position=pos-Vector2(100,h+25);label.size=Vector2(200,24)
	label.text="演武 %d/%d　%s"%[idx+1,looks.size(),"已击破" if phase=="breaking" else "%d/%d"%[hits,int(cfg.strikes)]]
	button.tooltip_text="原物件 %s · 点击走近／出招，演武不掉落。"%str(looks[idx])
	var show_target=not hud.drawer.visible and _context()
	button.visible=show_target and phase!="breaking";label.visible=show_target
func _process(dt:float)->void:
	if phase=="off":return
	if not _context() or w._current_id!=world_id or not is_instance_valid(prop) or prop.get_parent()!=w._plane:
		stop_course();return
	cooldown=maxf(0.,cooldown-dt)
	if hero_left>0:
		hero_left-=dt
		if hero_left<=0:_reset_hero()
	_position()
	if phase not in ["wound","breaking"]:return
	clip_left-=dt
	if clip_left>0:return
	if phase=="wound":prop.set_action("idle");phase="ready";return
	cleared+=1;idx+=1
	if idx>=looks.size():ended_n+=1;next_index+=looks.size();stop_course();say("阵破！已击碎 %d 件原物件。演武不消耗物品，也不发放掉落。"%cleared)
	else:_place()
