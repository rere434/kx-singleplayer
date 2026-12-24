extends SceneTree
## Actual original Act.ini, 0003 C3 bound emotes, original DDS previews, and real
## isolated slot CAS. Controlled map/host glue; not a full map or player save.
const Disk=preload("res://app/persistence.gd")
const Keys=preload("res://game/role_emote_shortcuts.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Reader=preload("res://world/source_reader.gd")
const EmotesPanel=preload("res://world/role_emote_window.gd")
const Field=preload("res://world/role_emote_bindings.gd")
const Slot=preload("res://app/source_slot_button.gd")
const School=preload("res://game/martial_school.gd")
const Skill=preload("res://game/learned_skill_shortcut.gd")
class CountCatalog extends "res://world/role_emote_catalog.gd":
	var checks=0
	func proof(w,code:int)->Dictionary:
		checks+=1
		return super.proof(w,code)
class WorldContext extends Control:
	var _root=""
	var _s=Reader.new()
	var _actor
	var _formal_appearance=true
	var _m={"external":true}
	var _tour=false
	var _occupied=false
	var _jump_active=false
	var _route=[]
	var _walk=false
	var emote_catalog=CountCatalog.new()
	var played=0
	func _merchant_open():return false
	func is_jumping():return _jump_active
	func actor_hand(_id):return ""
	func do_emote(code:int)->Dictionary:
		var p=emote_catalog.proof(self,code)
		if p.ok:
			if not _actor.start_emote(code,p.group):return {"ok":false,"why":"原动作不可应用"}
			played+=1
		return p
class HostContext extends Control:
	var source=""
	var screen="world"
	var world_view
	var training=false
	var block_save=false
	var profile={}
	var slot_revision=""
	var book=null
	var writes=0
	var captures=0
	func _wild_slot_sha():return FileAccess.get_sha256(Disk.slot_path(1))
	func capture_world():captures+=1
	func _commit_mode_candidate(candidate:Dictionary,expected_screen:String,expected_root:String)->Dictionary:
		if screen!=expected_screen or source!=expected_root or training or block_save:return {"ok":false,"message":"模式或资源变动"}
		var r=Disk.write_json_if_sha(Disk.slot_path(1),Disk.pack_slot(candidate,{"map":"bamboo"},"5670"),slot_revision)
		if r.ok:slot_revision=r.sha256;writes+=1
		return r
class HudContext extends Control:
	var dock_width=154.
	var bottom=[]
	var emotes
	var last_notice=""
	func _style(c:Color,e:Color,r:int)->StyleBoxFlat:
		var s=StyleBoxFlat.new();s.bg_color=c;s.border_color=e;s.set_border_width_all(1);s.set_corner_radius_all(r);return s
	func _notice(msg:String):last_notice=msg
var results={}
func _initialize():call_deferred("run")
func ck(k:String,ok:bool)->bool:
	results[k]=ok
	if not ok:printerr("FIELD_DETAIL_FAIL ",k)
	return ok
func finish():
	print("FIELD_DETAIL_GUARD ",JSON.stringify({"passed":results.values().count(true),"failed":results.keys().filter(func(k):return not results[k]),"checks":results}))
	quit(0 if not false in results.values() else 1)
func mouse(p:Vector2,key:int=0,down:bool=false):
	var ev:InputEvent
	if key==0:
		var m=InputEventMouseMotion.new();m.position=p;m.global_position=p;ev=m
	else:
		var b=InputEventMouseButton.new();b.position=p;b.global_position=p;b.button_index=key;b.pressed=down;ev=b
	root.push_input(ev,true)
func click(b:BaseButton):
	var p=b.get_global_rect().get_center()
	mouse(p);mouse(p,MOUSE_BUTTON_LEFT,true);mouse(p,MOUSE_BUTTON_LEFT,false)
func choose(f,slot:int,code:int):
	f.select(slot);f.choice.select(f.choice.get_item_index(code));f.choice.item_selected.emit(f.choice.selected)
func policy(value:bool):
	var f=FileAccess.open("user://interaction_policy.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"confirm_ordinary":value}));f.close()
func key(n:int)->InputEventKey:
	var e=InputEventKey.new();e.keycode=int(KEY_F1)+n-1;e.pressed=true;return e
func run():
	var source=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	if not ck("isolated test-only slot",OS.get_environment("HOME").get_file().begins_with("kx-field-detail-") and not Disk.slot_artifacts(Disk.slot_path(1))):finish();return
	var h=HostContext.new();root.add_child(h);h.source=source;h.profile={"created_role":{"version":1,"name":"快捷验证","leader":1,"school_id":6,"avatar":"player_0003","starter_type":"312000"},"gold":600,"level":30,"wins":2,"pets":{}}
	var first=Disk.write_first_slot(Disk.slot_path(1),Disk.pack_slot(h.profile,{"map":"bamboo"},"5670"))
	if not ck("real writer in isolated controlled fixture",first.ok):finish();return
	h.slot_revision=first.sha256
	var m=School.new().setup_school(6)
	if not ck("actual 5670 lesson source",m.load_source(source,"").get("ok",false)):finish();return
	var learn=m.quote(h.profile,"600008")
	if not ck("real model explicitly purchases fixture lesson",learn.ok and m.commit(h.profile,learn.token,func(p):return h._commit_mode_candidate(p,"world",source)).ok and Skill.owned_receipt(h.profile,{"kind":"skill","school":6,"id":"600008"})):finish();return
	h.book={"school_training":null,"combat_school_advanced":{6:m}}
	var w=WorldContext.new();w._root=source;w._s.open(source);w.emote_catalog.open(source);root.add_child(w);h.world_view=w
	var a=Avatar.new();w.add_child(a);w._actor=a
	if not ck("real unarmed original male texture/body/motion",a.configure(source,"player_0003","idle","")):finish();return
	a.hide();a.playing=false
	var true_clip=w.emote_catalog.proof(w,190)
	if not ck("real Act.ini and C3 190 exact",true_clip.ok and true_clip.src=="c3/0003/000/190.c3" and true_clip.frames>1):finish();return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(960,640)
	var hud=HudContext.new();root.add_child(hud);hud.size=Vector2(960,640)
	for i in range(8):
		var b=Slot.new();hud.add_child(b);b.position=Vector2(20+i*65,8);b.size=Vector2(63,25)
		var mark=Label.new();mark.name="KeyMarker";mark.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(mark)
		var cap=Label.new();cap.text="菜单"+str(i+1);cap.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.add_child(cap)
		b.set_meta("base_tip","原菜单说明");hud.bottom.append([b,null,cap])
	var ep=EmotesPanel.new();hud.add_child(ep);ep.setup(hud,w);hud.emotes=ep
	var f=Field.new();hud.add_child(f);f.setup(hud,w,h)
	await process_frame
	var money=int(h.profile.gold);var writes=h.writes;var oldsha=h._wild_slot_sha()
	ep.toggle()
	await process_frame
	var ec=w.emote_catalog.checks
	var eb=ep.rows[190]
	var hover_events=[0];eb.mouse_entered.connect(func():hover_events[0]+=1)
	var pt=eb.get_global_rect().get_center();mouse(Vector2(4,4));await process_frame;mouse(pt);await process_frame
	ck("actual original emote hover uses cached proof and original portrait",hover_events[0]==1 and w.emote_catalog.checks==ec and ep.preview.texture!=null and ep.caption.text.contains("原帧") and not eb.tooltip_text.contains("c3/") and h.writes==writes)
	mouse(pt,MOUSE_BUTTON_RIGHT,true);mouse(pt,MOUSE_BUTTON_RIGHT,false);await process_frame
	ck("emote card right button never plays",w.played==0 and w.emote_catalog.checks==ec)
	ep.toggle();f.toggle();await process_frame;f.place();await process_frame
	choose(f,2,190)
	var ix=f.choice.selected;var cardtext=f.choice.tooltip_text
	ck("original F action tooltip and selected native popup row share cached facts",cardtext.contains("招呼") and cardtext.contains("原帧") and not cardtext.contains("c3/") and f.choice.detail_snapshot(ix).icon!=null and f.choice.get_popup().get_item_tooltip(ix)==cardtext)
	var count=w.emote_catalog.checks
	var selected_card=f.choice._make_custom_tooltip(cardtext);selected_card.free()
	var sb=f.buttons[2];var seen=[0];sb.mouse_entered.connect(func():seen[0]+=1)
	mouse(Vector2(4,4));await process_frame;mouse(sb.get_global_rect().get_center());await process_frame
	ck("actual shortcut hover is read-only",seen[0]==1 and w.emote_catalog.checks==count and h._wild_slot_sha()==oldsha and h.writes==writes and f.pending.is_empty())
	click(f.apply);await process_frame
	if not ck("one real mouse click saves exact original action through slot CAS",Keys.state(h.profile).slots=={"2":190} and h.writes==writes+1 and f.pending.is_empty() and h._wild_slot_sha()!=oldsha and int(h.profile.gold)==money and f.advice.text.contains("已保存")):finish();return
	ck("current world and editor detail card surface same binding",hud.bottom[1][0].tooltip_text.contains("招呼") and f.buttons[2].tooltip_text.contains("招呼") and not f.buttons[2].tooltip_text.contains("c3/"))
	var keysha=h._wild_slot_sha();f.apply.pressed.emit()
	ck("repeated identical direct action does not write again",h.writes==writes+1 and h._wild_slot_sha()==keysha)
	f.shut()
	ck("actual F2 still runs exact original clip without a write",f.consume(key(2)) and w.played==1 and a.action=="emote:000:190" and h._wild_slot_sha()==keysha)
	f.toggle();await process_frame;f.place();await process_frame
	var skill_i=-1
	for i in f.choice.item_count:
		var ref=f.choice.get_item_metadata(i);if ref is Dictionary and ref.get("id")=="600008":skill_i=i
	if not ck("real paid fixture skill offered with original icon",skill_i>=0 and f.choice.detail_snapshot(skill_i).get("icon")!=null):finish();return
	f.select(3);f.choice.select(skill_i);f.choice.item_selected.emit(skill_i)
	var si=f.choice.tooltip_text
	ck("learned grade/MP/target only, no field cast",si.contains("绝命之刃") and si.contains("已学阶：1") and si.contains("原/本机法力费：10") and si.contains("在场敌方") and si.contains("不是场外动作"))
	click(f.apply);await process_frame
	var bound=Keys.state(h.profile).slots
	ck("single click binds actual paid school reference, no extra learning fee",bound.get("3",{})=={"kind":"skill","school":6,"id":"600008"} and h.writes==writes+2 and int(h.profile.gold)==money)
	f.shut();var unchanged=h._wild_slot_sha()
	ck("battle skill F3 in field only warns, never casts",f.consume(key(3)) and h._wild_slot_sha()==unchanged and w.played==1 and hud.last_notice.contains("不会在地图上释放"))
	f.toggle();await process_frame;f.place();await process_frame;f.select(2);click(f.undo);await process_frame
	ck("one explicit clear same slot other survives",not Keys.state(h.profile).slots.has("2") and Keys.state(h.profile).slots.has("3") and h.writes==writes+3 and f.pending.is_empty())
	var resetsha=h._wild_slot_sha();click(f.reset);await process_frame
	ck("reset all stages one confirmation without writing",not f.pending.is_empty() and h._wild_slot_sha()==resetsha and h.writes==writes+3)
	f.shut();ck("closing protected reset changes nothing",f.pending.is_empty() and Keys.state(h.profile).slots.has("3") and h._wild_slot_sha()==resetsha)
	f.toggle();await process_frame;f.place();await process_frame;click(f.reset);await process_frame;click(f.reset);await process_frame
	ck("explicit second reset acceptance clears whole bar once",Keys.state(h.profile).slots.is_empty() and h.writes==writes+4 and int(h.profile.gold)==money)
	f.shut();policy(true);f.toggle();await process_frame;f.place();await process_frame;choose(f,2,190);click(f.apply);await process_frame
	var pending_sha=h._wild_slot_sha()
	ck("configurable ordinary confirmation preserves safe first step",not f.pending.is_empty() and h.writes==writes+4)
	a.unit_id="player_0001";f.apply.pressed.emit()
	ck("changed body rejects pending actual write",f.pending.is_empty() and h._wild_slot_sha()==pending_sha and h.writes==writes+4)
	a.unit_id="player_0003";f.shut();policy(false);f.toggle();await process_frame;choose(f,2,190)
	var other=h.profile.duplicate(true);other.gold+=1
	var external=Disk.write_json_if_sha(Disk.slot_path(1),Disk.pack_slot(other,{"map":"bamboo"},"5670"),h.slot_revision)
	if not ck("external fixture revision truly changed",external.ok and external.sha256!=h.slot_revision):finish();return
	f.apply.pressed.emit()
	ck("direct first click rejects stale real disk revision",h._wild_slot_sha()==external.sha256 and h.writes==writes+4 and f.advice.text.contains("改变") and Keys.state(h.profile).slots.is_empty())
	f.shut();h.profile.assign(other);h.slot_revision=external.sha256
	h.profile.created_role.school_id=1;h.profile.created_role.starter_type="402700"
	f.toggle();await process_frame;choose(f,8,190)
	ck("Shushan original F8 reserved",f.apply.disabled and f.buttons[8].tooltip_text.contains("御剑") and not Keys.propose(h.profile,8,190).ok)
	hud.free();w.free();h.free();finish()
