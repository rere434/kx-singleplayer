extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const Smith=preload("res://game/equipment_attach_smith.gd")
const Source=preload("res://game/equipment_attach_source.gd")
const State=preload("res://game/addition_state.gd")
var art=Art.new()
var system=Smith.new()
var profile={}
var persist_profile:=Callable()
var ids=[]
var material_ids=[]
var chosen=""
var chosen_material=State.SOUL_BASIC
var token=0
var gear_pick:OptionButton
var material_pick:OptionButton
var gear_pic:TextureRect
var material_pic:TextureRect
var title:Label
var old_label:Label
var new_label:Label
var notes:Label
var status:Label
var wallet:Label
var roll_btn:Button
var keep_btn:Button
var new_btn:Button
var buy_btn:Button
var confirm:Button
var cancel:Button
var diagnostics={}
var onsite:=false
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):n.position=Vector2(x,y);n.size=Vector2(w,h)
func native_pos(n:Control,k:String):
	var r=system.source.layout.get(k,Source.LAYOUT[k]);place(n,r[0],r[1],r[2],r[3])
func label(host:Control,s:String,x,y,w,h,sz:=14)->Label:
	var l=art.txt(host,s,sz,Color("#8d0000"));place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func icon(host:Control,k:String)->TextureRect:
	var t=TextureRect.new();host.add_child(t);native_pos(t,k);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE;return t
func box_label(host:Control,name_:String,k:String)->Label:
	var panel=Panel.new();host.add_child(panel);native_pos(panel,k)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#f5c18e");skin.set_border_width_all(2);skin.border_color=Color("#bd7b53");skin.set_corner_radius_all(9);panel.add_theme_stylebox_override("panel",skin)
	label(panel,name_,15,2,115,20,15)
	var t=label(panel,"",8,28,130,45,14);t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return t
func setup(p:Dictionary,source:String,book):
	name="EquipmentAttach";profile=p;system.onsite=onsite;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var row=HBoxContainer.new();add_child(row);art.txt(row,"千锤百炼 · 附灵",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(row,"返回原地" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	var scroll=ScrollContainer.new();add_child(scroll);scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();scroll.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center)
	var frame=Control.new();frame.custom_minimum_size=Vector2(532,369);center.add_child(frame)
	var key="KiloSmelt_BigBG1";var tex=art._tex(art._frame0(art.art_text,key,"data/interface/"),true)
	if tex!=null:art.picture(frame,key,frame.custom_minimum_size,"千锤百炼");diagnostics.skin=key
	else:
		var b=Panel.new();frame.add_child(b);b.size=frame.custom_minimum_size
		var skin=StyleBoxFlat.new();skin.bg_color=Color("#e1a07b");skin.border_color=Color("#a34b37");skin.set_border_width_all(7);skin.set_corner_radius_all(13);b.add_theme_stylebox_override("panel",skin);diagnostics.skin="2015_actual_attach_reference_native_geometry"
	label(frame,"千锤百炼",217,6,140,32,23);label(frame,"精炼",49,42,111,24);label(frame,"附 灵",168,42,111,24,18);label(frame,"传承",287,42,111,24)
	var pane=Control.new();frame.add_child(pane);native_pos(pane,"0-2349")
	gear_pic=icon(pane,"2349-5610");material_pic=icon(pane,"2349-5618")
	label(pane,"主装备",32,5,105,22);label(pane,"↑",64,125,44,36,22);label(pane,"附灵材料",32,244,115,27)
	title=label(pane,"",165,10,310,33,16)
	old_label=box_label(pane,"当前属性","2349-5612");new_label=box_label(pane,"新属性","2349-5615")
	roll_btn=art.action(pane,"附灵",request.bind("roll"));native_pos(roll_btn,"2349-5620")
	keep_btn=art.action(pane,"保留旧",request.bind("keep"));native_pos(keep_btn,"2349-5621")
	new_btn=art.action(pane,"选择新",request.bind("apply"));native_pos(new_btn,"2349-5623")
	notes=label(pane,"斑斓/强化有概率双属性；血脂概率较高；白碧、开天、辟地必定双属性。未证数值与概率为本机参数。",154,211,317,72,13)
	art.txt(content,"选择本人实际装备",16)
	gear_pick=OptionButton.new();content.add_child(gear_pick);gear_pick.item_selected.connect(pick_gear)
	art.txt(content,"选择当前真实共享库存材料",16)
	material_pick=OptionButton.new();content.add_child(material_pick);material_pick.item_selected.connect(pick_material)
	wallet=art.txt(content,"",15)
	buy_btn=art.action(content,"本机采购原普通斑斓石",request.bind("buy"));buy_btn.visible=not onsite
	status=art.txt(content,"",15);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var buttons=HBoxContainer.new();content.add_child(buttons)
	confirm=art.action(buttons,"确认",accept);cancel=art.action(buttons,"取消确认",func():token=0;system.cancel();status.text="未确认；已保存的付费候选仍在。";refresh())
	art.txt(content,"其他材料请从原等级锻造（强化斑斓石）、品质改良（白碧石）、宝石镶嵌（血脂石/开天/辟地）实际采购。共享库存确实扣料，不建立重复道具。首次直接生效；以后付费候选保存，切换界面/重启不重抽。值域、具体双属性几率为本机可调假设。",13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func pick_gear(i:int):
	chosen=ids[i] if i>=0 and i<ids.size() else "";token=0;system.cancel();refresh()
func pick_material(i:int):
	chosen_material=material_ids[i] if i>=0 and i<material_ids.size() else State.SOUL_BASIC;token=0;system.cancel();refresh()
func refresh():
	gear_pick.clear();ids=[""];gear_pick.add_item("选实际装备")
	for id in profile.get("inventory",{}):
		var r=system.item(id)
		if r.is_empty():continue
		var p=State.record(profile,id)
		ids.append(id);gear_pick.add_item("%s · %s%s"%[r.name,Smith.describe(p.get("soul",{}))," · 已付候选待选择" if p.has("soul_offer") else ""])
	gear_pick.select(maxi(0,ids.find(chosen)))
	var a=State.inspect(profile);material_pick.clear();material_ids=[]
	for id in Source.MATERIALS:
		var qty=Smith.material_qty(profile,a,id)
		material_ids.append(id);material_pick.add_item("%s · 真实库存%s"%[Source.MATERIALS[id][0],str(qty) if qty>=0 else "未核"])
	material_pick.select(maxi(0,material_ids.find(chosen_material)))
	var p=State.record(profile,chosen)
	var existing=p.get("soul",{});var offer=p.get("soul_offer",{})
	old_label.text=Smith.describe(existing).replace(" / ","\n");new_label.text=Smith.describe(offer).replace(" / ","\n") if not offer.is_empty() else "未付费生成"
	gear_pic.texture=art.icon(chosen) if chosen!="" else null;material_pic.texture=art.icon(chosen_material)
	title.text="请选择已付费附灵" if not offer.is_empty() else ("第一次直接生效" if existing.is_empty() else "付费生成新候选")
	var qty=Smith.material_qty(profile,a,chosen_material);wallet.text="银两 %d · %s 库存%s%s%s"%[profile.get("gold",0),Source.MATERIALS[chosen_material][0],str(qty) if qty>=0 else "未核"," · 装备图缺件" if chosen!="" and gear_pic.texture==null else ""," · 材料原图缺件" if material_pic.texture==null else ""]
	var rr=system.preview(profile,"roll",chosen,chosen_material);roll_btn.visible=offer.is_empty();roll_btn.disabled=not rr.ok or token!=0;keep_btn.visible=not offer.is_empty();new_btn.visible=not offer.is_empty()
	keep_btn.disabled=not system.preview(profile,"keep",chosen).ok or token!=0;new_btn.disabled=not system.preview(profile,"apply",chosen).ok or token!=0
	buy_btn.disabled=not system.preview(profile,"buy").ok or token!=0;confirm.visible=token>0;cancel.visible=token>0
	notes.text=("当前："+rr.message) if rr.ok else ("已支付候选，选旧或新均不再扣料。" if not offer.is_empty() else ("当前："+rr.message))
func request(op:String):
	if token!=0:return
	if onsite and op=="buy":system.cancel();token=0;status.text="这里不卖材料，请从独立供给渠道获取。";refresh();return
	var q=system.quote(profile,op,chosen if op!="buy" else "",chosen_material if op=="roll" else "");token=int(q.get("token",0));status.text=q.message
	if WorkshopAction.direct("attach",q):accept();return
	refresh()
func accept():
	if token==0:return
	var q=system.commit(profile,token,persist_profile);token=0;status.text=q.message;refresh()
