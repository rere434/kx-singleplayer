extends SceneTree
## Uses real Viewport mouse input on authored test controls, not .pressed.emit
## or an actual transaction. Domain owners separately test real quote/CAS.
const Slot=preload("res://app/source_slot_button.gd")
const Card=preload("res://app/slot_detail_card.gd")
const Policy=preload("res://app/interaction_policy.gd")
class MapProbe extends Control:
	var unhandled:Array=[]
	func _unhandled_input(e:InputEvent)->void:
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
			unhandled.append({"pressed":e.pressed,"position":e.position})
var passed=0;var errors=[]
var pane:MapProbe
var slot_a:Button
var slot_b:Button
var selected="A"
var pending={"id":"A","token":17}
var quotes:Array=[]
var commits:Array=[]
var left_clicks=0
var recreate=true
var card_measure=[]
func ck(b:bool,s:String):
	if b:passed+=1
	else:errors.append(s)
func _initialize():run.call_deferred()
func item(id:String)->Dictionary:
	return {"title":id+" 原名称","subtitle":"实际ID "+id,"rows":[{"label":"叠加个数","value":"不可叠加"},{"label":"购买价格","value":"1 灵石","tone":"good"}],"description":"原用途文字与现有本机可用条件。","reason":"不足时仍须实际核验。","right_hint":"右键购买"}
func build_slot(id:String,x:float,y:float,callback:Callable)->Button:
	var b=Slot.new();pane.add_child(b);b.position=Vector2(x,y);b.size=Vector2(100,48)
	b.text=id;b.bind_slot(item(id),{"id":id,"uid":id+"/instance"},callback)
	return b
func transaction(binding:Dictionary)->void:
	# Author mock only. No original currency, item source or player files.
	var id=str(binding.id)
	quotes.append(id);pending={"id":id,"token":quotes.size()};commits.append(id);pending={}
	if recreate:
		var old=slot_b;pane.remove_child(old);old.queue_free()
		slot_b=build_slot("C",220,70,transaction)
		recreate=false
func motion(pos:Vector2):
	var ev=InputEventMouseMotion.new();ev.position=pos;ev.global_position=pos
	root.push_input(ev,true)
	await process_frame
func click_event(pos:Vector2,down:bool,btn:int=MOUSE_BUTTON_RIGHT):
	var ev=InputEventMouseButton.new();ev.position=pos;ev.global_position=pos
	ev.button_index=btn;ev.pressed=down
	ev.button_mask=(MOUSE_BUTTON_MASK_RIGHT if btn==MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT) if down else 0
	root.push_input(ev,true)
	await process_frame
func click_pair(pos:Vector2,btn:int=MOUSE_BUTTON_RIGHT):
	await motion(pos);await click_event(pos,true,btn);await click_event(pos,false,btn)
func texts(n:Node)->Array:
	var q=[]
	if n is Label:q.append(n.text)
	for c in n.get_children():q.append_array(texts(c))
	return q
func fully_ignored(n:Node)->bool:
	if n is Control and n.mouse_filter!=Control.MOUSE_FILTER_IGNORE:return false
	for c in n.get_children():
		if not fully_ignored(c):return false
	return true
func policy_guards():
	var base=JSON.parse_string(FileAccess.get_file_as_string("res://rules/interaction_policy.json"))
	var p=Policy.policy_from_json(base,{})
	ck(p.ok and p.thresholds=={"silver":5000,"spirit":500} and not p.confirm_ordinary,"actual default UI price thresholds")
	ck(not Policy.review("silver",4999,[],p).confirm and Policy.review("silver",5000,[],p).confirm,"silver boundary")
	ck(not Policy.review("spirit",499,[],p).confirm and Policy.review("spirit",500,[],p).confirm,"spirit boundary")
	ck(not Policy.review("none",0,[],p).confirm and not Policy.review("silver",10,["deterministic_learning"],p).confirm,"ordinary free and low-price step direct")
	for tag in Policy.RISK:
		var d=Policy.review("none",0,[tag],p)
		ck(d.confirm and d.kind=="explicit_risk" and d.valid,"explicit high-risk protects once "+tag)
	ck(Policy.review("coin",1,[],p).confirm and Policy.review("coin",1,[],p).valid,"unconfirmed currency threshold preserves one confirm")
	ck(Policy.review("none",0,["future_unknown"],p).confirm and Policy.review("none",0,["future_unknown"],p).valid,"unknown risk permits conservative confirmation, not direct")
	ck(Policy.review("silver",-1,[],p).confirm and not Policy.review("silver",-1,[],p).valid and not Policy.review("silver",1.5,[],p).valid,"invalid actual quote cannot auto-commit")
	var custom=Policy.policy_from_json(base,{"thresholds":{"spirit":20,"silver":100}})
	ck(custom.ok and not Policy.review("spirit",19,[],custom).confirm and Policy.review("spirit",20,[],custom).confirm,"configurable UI-only threshold")
	var all=Policy.policy_from_json(base,{"confirm_ordinary":true})
	ck(Policy.review("silver",1,[],all).confirm,"opt-in ordinary single confirmation")
	var invalid=Policy.policy_from_json(base,{"price":1})
	ck(not invalid.ok and Policy.review("silver",1,[],invalid).confirm and Policy.review("silver",1,[],invalid).valid and not Policy.review("silver",-1,[],invalid).valid,"invalid UI policy keeps once, amount still rejected")
func run():
	policy_guards()
	pane=MapProbe.new();pane.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(pane);pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_a=build_slot("A",60,70,func(b):quotes.append(str(b.id)))
	slot_a.pressed.connect(func():left_clicks+=1)
	slot_b=build_slot("B",220,70,transaction)
	var authored=Image.create(16,16,false,Image.FORMAT_RGBA8);authored.fill(Color("#ffe080"))
	var payload=item("B");payload.icon=ImageTexture.create_from_image(authored)
	var binding={"id":"B","uid":"B/instance"};slot_b.bind_slot(payload,binding,transaction)
	binding.id="WRONG"
	var card=slot_b._make_custom_tooltip(slot_b.tooltip_text)
	var lines=texts(card);var style=card.get_theme_stylebox("panel")
	ck("B 原名称" in lines and "叠加个数：不可叠加" in lines and "购买价格：1 灵石" in lines and payload.description in lines and payload.right_hint in lines,"original-style card actual label rows and description")
	ck(card.find_child("SourceSlotDetailIcon",true,false)!=null and fully_ignored(card) and style is StyleBoxFlat and style.bg_color.a>.55 and style.bg_color.a<1.,"card actual icon, translucent shell and cannot intercept mouse")
	pane.add_child(card);card.position=Vector2(18,200);await process_frame
	var csize=card.get_combined_minimum_size();card_measure=[csize.x,csize.y,style.bg_color.a]
	ck(csize.x<=340. and csize.y>0.,"compact card width")
	card.free()
	var legacy=Card.make({},"旧物品名\n原用途");ck("旧物品名" in texts(legacy) and "原用途" in texts(legacy),"old plain tooltip compatible");legacy.free()
	var private_card=Card.make({"title":"真实物品","rows":[{"label":"当前生命","value":"3/10"},{"label":"来源","value":"原物品表"}],"description":"真实说明\nD:/My Private/secret/client.dds\n后续用途","reason":"原件错误 /workspace/private/assets/file.dds"})
	var displayed="|".join(texts(private_card));private_card.free()
	ck("真实说明" in displayed and "后续用途" in displayed and "3/10" in displayed and "原物品表" in displayed and "本机文件路径已省略" in displayed and not "secret" in displayed and not "/workspace/" in displayed,"ordinary card preserves real detail but removes absolute local diagnostic paths")
	var before=pending.duplicate(true)
	await motion(Vector2(260,90))
	var hover=slot_b._make_custom_tooltip(slot_b.tooltip_text);hover.free()
	ck(selected=="A" and pending==before and quotes.is_empty() and commits.is_empty(),"actual hover and card build neither changes selected A nor pending")
	var old_b=slot_b
	await click_event(Vector2(260,90),true)
	ck(quotes==["B"] and commits==["B"] and selected=="A","actual right event on B only operates B, not selected A")
	ck(not is_instance_valid(old_b) and slot_b.binding_snapshot().id=="C" and root.has_meta("kx_bound_slot_right_press"),"slot rebuilt during held right press and viewport gate remains")
	await click_event(Vector2(260,90),true)
	await click_event(Vector2(540,260),true)
	ck(quotes==["B"] and commits==["B"] and pane.unhandled.is_empty(),"repeat held right event cannot hit replacement C or underlying map")
	await click_event(Vector2(540,260),false)
	ck(not root.has_meta("kx_bound_slot_right_press") and pane.unhandled.is_empty(),"actual release away consumed and short gate retired")
	await click_pair(Vector2(260,90))
	ck(quotes==["B","C"] and commits==["B","C"] and not root.has_meta("kx_bound_slot_right_press"),"next distinct right press can operate C once")
	# A held press that loses window focus must not block future input.
	await click_event(Vector2(260,90),true)
	ck(root.has_meta("kx_bound_slot_right_press"),"focus test captured right press")
	root.focus_exited.emit();await process_frame
	ck(not root.has_meta("kx_bound_slot_right_press"),"window focus loss retires temporary gate")
	await click_pair(Vector2(260,90))
	ck(commits==["B","C","C","C"] and quotes==commits,"new actual press after focus loss accepted once")
	var blocked=build_slot("D",380,70,transaction);blocked.disabled=true
	var q0=quotes.size();var blocked_before=pane.unhandled.size();await click_pair(Vector2(420,90))
	ck(quotes.size()==q0 and commits.size()==q0 and not root.has_meta("kx_bound_slot_right_press"),"disabled bound slot no action")
	ck(pane.unhandled.size()==blocked_before,"disabled bound right click does not reach underlying map")
	var plain=Button.new();pane.add_child(plain);plain.position=Vector2(60,145);plain.size=Vector2(100,48);plain.text="legacy"
	var unbound=Slot.new();pane.add_child(unbound);unbound.position=Vector2(220,145);unbound.size=Vector2(100,48);unbound.text="unbound";unbound.tooltip_text="旧控件"
	var events_before=pane.unhandled.size();await click_pair(Vector2(100,165));var plain_delta=pane.unhandled.size()-events_before
	events_before=pane.unhandled.size();await click_pair(Vector2(260,165));var source_delta=pane.unhandled.size()-events_before
	ck(plain_delta==source_delta and quotes.size()==q0 and not root.has_meta("kx_bound_slot_right_press"),"unbound source button preserves ordinary legacy right behavior")
	await click_pair(Vector2(100,90),MOUSE_BUTTON_LEFT)
	ck(left_clicks==1 and quotes.size()==q0,"ordinary real left press/release remains Button.pressed")
	slot_a.grab_focus()
	for down in [true,false]:
		var key=InputEventKey.new();key.keycode=KEY_ENTER;key.physical_keycode=KEY_ENTER;key.pressed=down
		root.push_input(key,true);await process_frame
	ck(slot_a.has_focus() and left_clicks==2 and quotes.size()==q0,"keyboard ui_accept remains real Button path")
	pane.free()
	print("SHARED_UI_INTERACTION_GUARD "+JSON.stringify({"passed":passed,"errors":errors,"viewport_input":true,"authored_transaction_mock":true,"quoted":quotes,"committed":commits,"left_clicks":left_clicks,"card_min_width_height_alpha":card_measure}))
	quit(0 if errors.is_empty() else 1)
