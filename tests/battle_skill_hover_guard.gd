extends SceneTree
## Lightweight real Viewport input. Actual original 5670 course row and
## illustration lookup; authored test combat body, not a claimed player's save.
const Hud=preload("res://app/battle_hud.gd")
const Detail=preload("res://app/battle_skill_detail.gd")
const Card=preload("res://app/slot_detail_card.gd")
const School=preload("res://game/martial_school.gd")
const Battle=preload("res://game/battle_sim.gd")
const Book=preload("res://rules/rule_book.gd")
var checks:Dictionary={}
var choices:Array=[]
var commits=0
var screen_path=""
var source=""
func _initialize():call_deferred("run")
func ck(k:String,ok:bool)->bool:
	checks[k]=ok
	if not ok:printerr("BATTLE_DETAIL_FAIL ",k)
	return ok
func finish():
	print("BATTLE_DETAIL_GUARD ",JSON.stringify({"passed":checks.values().count(true),"failed":checks.keys().filter(func(k):return not checks[k]),"checks":checks}))
	quit(0 if not false in checks.values() else 1)
func node_text(n:Node)->String:
	var s=n.text+"\n" if n is Label else ""
	for c in n.get_children():s+=node_text(c)
	return s
func mouse(p:Vector2,key:int=0,pressed:bool=false):
	var e:InputEvent
	if key==0:
		var mv=InputEventMouseMotion.new();mv.position=p;mv.global_position=p;e=mv
	else:
		var b=InputEventMouseButton.new();b.position=p;b.global_position=p;b.button_index=key;b.pressed=pressed;e=b
	root.push_input(e,true)
func row_for(a:Array,id:String)->Dictionary:
	for r in a:
		if str(r.id)==id:return r
	return {}
func at(h,id:String)->Button:
	for n in h.menu.get_children():
		if n is Button and n.get_meta("skill_id","")==id:return n
	return null
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--screenshot="):screen_path=arg.trim_prefix("--screenshot=")
	if not ck("isolated HOME",OS.get_environment("HOME").get_file().begins_with("kx-hover-") and not FileAccess.file_exists("user://slot-01.json")):finish();return
	var m=School.new().setup_school(6)
	if not ck("actual 5670 source",m.load_source(source,"").get("ok",false)):finish();return
	var original=m.rank_row("600008",12)
	if not ck("exact original XII",int(original.get("rank",0))==12 and original.id=="600008" and original.get("route_proof") is Dictionary):finish();return
	var book=Book.new();book.setup()
	var b=Battle.new().setup(book)
	var own={"id":"hero1","name":"验阶者","side":"ally","source_appearance":"191","source_type":"","source_pet_id":"","hp":431,"max_hp":900,"mp":900,"max_mp":1000,"god_power":320,"max_god_power":1200,"skills":["600008"],"atk":500,"def":80,"spd":33}
	b.units={"hero1":own,"enemy1":{"id":"enemy1","name":"验证敌方","side":"enemy","hp":900,"max_hp":900}}
	b.actor="hero1";b.round_no=3;b._school_rows={"600008":original}
	var s=b.snapshot();var pre=b.actions()
	var notes={};var opts=b.actions(notes);var r=row_for(opts,"600008")
	ck("parallel notes preserve exact original action row",pre==opts and not r.has("ui_hp_cost") and not r.has("ui_unavailable_reason"))
	if not ck("cached HP actual calculation",r.get("enabled",false) and int(notes.get("600008",{}).get("hp_cost",0))==b.life_cost(own,r)):finish();return
	var state=b.snapshot();var rng=b.rng.state
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(960,640)
	var bg=ColorRect.new();bg.color=Color("#2a3d38");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(bg)
	var h=Hud.new();root.add_child(h);h.setup(source);h.sync(s,opts,false,true,notes)
	h.choose.connect(func(id):choices.append(id);h.arm(id))
	h.submit.connect(func():commits+=1)
	h.open_mode("magic")
	await process_frame;await process_frame
	var btn=at(h,"600008")
	if not ck("actual original skill button",is_instance_valid(btn)):finish();return
	var detail=btn.detail_snapshot();var info=Detail.as_text(detail)
	ck("same row rank, exact MP, real HP cost and actor",info.contains("12 阶") and info.contains(str(r.cost)+" 消耗") and info.contains(str(notes["600008"].hp_cost)+" 消耗") and info.contains("验阶者") and info.contains("900/1000") and info.contains("431/900"))
	ck("current stat only; no invented GP price",info.contains("额外消耗未列") and info.contains("320/1200") and info.contains("在场敌方"))
	var icon=h.command_art.lookup("600008",0)
	ck("exact ANI original icon retained",icon!=null and btn.icon==icon and detail.icon==icon)
	var card=btn._make_custom_tooltip(btn.tooltip_text);card.position=Vector2(18,64);root.add_child(card)
	var texts=node_text(card)
	ck("actual card facts same as plain accessibility",texts.contains("12 阶") and texts.contains("验阶者") and texts.contains(str(r.cost)+" 消耗"))
	var p=btn.get_global_rect().get_center()
	var hover_count=[0];btn.mouse_entered.connect(func():hover_count[0]+=1)
	mouse(Vector2(4,4));await process_frame;mouse(p);await process_frame
	ck("actual Viewport mouse hover only",hover_count[0]==1 and b.snapshot()==state and b.rng.state==rng and choices.is_empty() and commits==0 and h.modes=="magic")
	mouse(p,MOUSE_BUTTON_RIGHT,true);mouse(p,MOUSE_BUTTON_RIGHT,false);await process_frame
	ck("right click does not cast or select",h.modes=="magic" and choices.is_empty() and commits==0 and b.snapshot()==state)
	# Capture the real UI-only course card with exact original icon if a real
	# rendering driver was supplied. No authored background is called an original game.
	if screen_path!="" and DisplayServer.get_name()!="headless":
		await process_frame;await process_frame;RenderingServer.force_draw()
		var image=root.get_texture().get_image()
		ck("actual viewport PNG",image!=null and not image.is_empty() and image.save_png(screen_path)==OK)
	mouse(p,MOUSE_BUTTON_LEFT,true);mouse(p,MOUSE_BUTTON_LEFT,false);await process_frame
	ck("left click selects exactly once, no resource debit",choices==["600008"] and h.chosen=="600008" and h.modes=="aim" and commits==0 and b.snapshot()==state and b.rng.state==rng)
	card.queue_free()
	# Accessible list receives same exact cached data, not an extra model query.
	h.open_mode("list")
	h.clear_list_details()
	h.skill_picker.clear()
	for a in opts:
		var i=h.skill_picker.item_count
		h.skill_picker.add_item(str(a.name));h.skill_picker.set_item_metadata(i,str(a.id));h.skill_picker.set_item_disabled(i,not a.enabled);h.bind_list_skill(i,a)
	var i=1;h.skill_picker.select(i);h.skill_picker.refresh_selected_detail()
	ck("native popup and selected list detail equal grid",h.skill_picker.get_popup().get_item_tooltip(i)==info and h.skill_picker.detail_snapshot(i)==detail and h.skill_picker.tooltip_text==info)
	var selected_card=h.skill_picker._make_custom_tooltip(info)
	ck("same original style card for selected row",node_text(selected_card)==texts and selected_card.name=="SourceSlotDetailCard")
	selected_card.free()
	# Real current low resource reason retained, with original skill signature unchanged.
	own.mp=0;own.hp=1
	var badnotes={};var badopts=b.actions(badnotes);var bad=row_for(badopts,"600008");var bads=b.snapshot()
	ck("sim rejects unaffordable MP/HP with explicit reasons",not bad.enabled and badnotes["600008"].reason.contains("法力不足") and badnotes["600008"].reason.contains("生命不足") and badnotes["600008"].hp_cost==1)
	h.sync(bads,badopts,false,true,badnotes);h.open_mode("magic")
	await process_frame
	var disabled=at(h,"600008")
	var disabled_text=disabled.tooltip_text
	ck("disabled row exposes actual grey ANI frame and both reasons",disabled.icon!=null and disabled.icon==h.command_art.lookup("600008",1) and disabled.disabled and disabled_text.contains("法力不足") and disabled_text.contains("生命不足") and disabled_text.contains("当前不可用"))
	var denied_state=b.snapshot()
	var q=disabled.get_global_rect().get_center();mouse(q);mouse(q,MOUSE_BUTTON_LEFT,true);mouse(q,MOUSE_BUTTON_LEFT,false);await process_frame
	ck("disabled mouse cannot select/cast",choices.size()==1 and commits==0 and b.snapshot()==denied_state)
	# Authored future tier/mode row contract; no claim of original paid learning.
	var variant={"id":"400040","name":"原阶显示验证","rank":11,"level":190,"cost":65,"gp_cost":500,"enabled":false,"source_mode":"actual_5670","gate_mode":"original_grade","target_kind":"ground","targets":2,"description":"当前说明 /home/private/hidden"}
	var vv=Detail.payload(variant,s,{"reason":"神力不足 /tmp/private/hidden"},null,["F1","F8"])
	var vt=Detail.as_text(vv)
	ck("generic future tier/mode/target/GP/hotkey safe",vt.contains("11 阶") and not vt.contains("190 阶") and vt.contains("500 消耗") and vt.contains("5670原表口径") and vt.contains("合法空地格 · 上限 2") and vt.contains("快捷位 F1/F8") and not vt.contains("/home/") and not vt.contains("/tmp/"))
	ck("unknown data not inferred",Detail.as_text(Detail.payload({"id":"123","name":"缺字段"},s)).contains("未列实际阶"))
	h.clear_list_details();h.skill_picker.clear()
	ck("clear replaced rows",h.skill_picker.detail_snapshot(i).is_empty() and h.skill_picker.tooltip_text=="")
	h.queue_free();bg.queue_free();await process_frame
	finish()
