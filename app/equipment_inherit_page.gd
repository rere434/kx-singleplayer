extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_inherit_smith.gd")
const Source=preload("res://game/equipment_inherit_source.gd")
const State=preload("res://game/addition_state.gd")
const Attach=preload("res://game/equipment_attach_smith.gd")
var art=Art.new()
var system=Smith.new()
var profile={}
var persist_profile:=Callable()
var main_id=""
var donor_id=""
var ids=[]
var donor_ids=[]
var token=0
var main_pick:OptionButton
var donor_pick:OptionButton
var main_pic:TextureRect
var donor_pic:TextureRect
var main_note:Label
var donor_note:Label
var now_label:Label
var soul_label:Label
var star_choice:CheckBox
var soul_choice:CheckBox
var price:Label
var status:Label
var apply:Button
var confirm:Button
var cancel:Button
var diagnostics={}
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):n.position=Vector2(x,y);n.size=Vector2(w,h)
func native_pos(n:Control,key:String):
	var g=system.source.layout.get(key,Source.CONTROLS[key]);place(n,g[0],g[1],g[2],g[3])
func label(host:Control,s:String,x,y,w,h,sz:=15)->Label:
	var l=art.txt(host,s,sz,Color("#8d0000"));place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func icon(host:Control,key:String)->TextureRect:
	var t=TextureRect.new();host.add_child(t);native_pos(t,key);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE;return t
func setup(p:Dictionary,source:String,book):
	name="EquipmentInherit";profile=p;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"千锤百炼 · 属性传承",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"返回人物背包",func():system.cancel();back_requested.emit())
	var scroll=ScrollContainer.new();add_child(scroll);scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();scroll.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center)
	var outer=Control.new();outer.custom_minimum_size=Vector2(532,369);center.add_child(outer)
	# Same native 5670 geometry; the specific inheritance screenshot is
	# unavailable. Borrow only the verified official family color layout,
	# not a fabricated screenshot or unrelated original skin.
	var k="KiloSmelt_BigBG1";var tex=art._tex(art._frame0(art.art_text,k,"data/interface/"),true)
	if tex!=null:art.picture(outer,k,outer.custom_minimum_size,"千锤百炼");diagnostics.skin=k
	else:
		var panel=Panel.new();outer.add_child(panel);panel.size=outer.custom_minimum_size
		var style=StyleBoxFlat.new();style.bg_color=Color("#e3a178");style.border_color=Color("#a54d36");style.set_border_width_all(7);style.set_corner_radius_all(13);panel.add_theme_stylebox_override("panel",style)
		diagnostics.skin="same_family_reconstruction_native_coordinates"
	label(outer,"千锤百炼",211,6,144,34,23)
	label(outer,"精炼",49,42,111,24);label(outer,"附灵",168,42,111,24);label(outer,"传承",287,42,111,24)
	var pane=Control.new();outer.add_child(pane);native_pos(pane,"0-2404")
	main_pic=icon(pane,"2404-5621");donor_pic=icon(pane,"2404-5622")
	label(pane,"主装备（保留）",8,5,145,23)
	main_note=label(pane,"",4,111,155,48,13)
	label(pane,"副装备（保留）",8,151,145,22)
	donor_note=label(pane,"",4,244,158,35,12)
	label(pane,"请选择需要传承的属性",222,10,230,24,16)
	label(pane,"精炼",281,40,40,19,14)
	star_choice=CheckBox.new();pane.add_child(star_choice);native_pos(star_choice,"2404-5625");star_choice.button_pressed=true;star_choice.toggled.connect(toggle)
	now_label=label(pane,"",167,70,307,67,15)
	label(pane,"附灵",281,134,40,19,14)
	soul_choice=CheckBox.new();pane.add_child(soul_choice);native_pos(soul_choice,"2404-5638");soul_choice.toggled.connect(toggle)
	soul_label=label(pane,"",167,156,307,42,13)
	label(pane,"所选副属性清空并覆盖主件，两个实物保留。",167,204,307,21,12)
	price=label(pane,"",167,226,307,21,14)
	apply=art.action(pane,"传承",request);native_pos(apply,"2404-5642")
	art.txt(content,"主件：同部位接收（星级须同类别）",16)
	main_pick=OptionButton.new();content.add_child(main_pick);main_pick.item_selected.connect(pick.bind(false))
	art.txt(content,"副件：持有所选增强（不可绑定、待解绑）",16)
	donor_pick=OptionButton.new();content.add_child(donor_pick);donor_pick.item_selected.connect(pick.bind(true))
	status=art.txt(content,"",14);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var buttons=HBoxContainer.new();content.add_child(buttons)
	confirm=art.action(buttons,"确认传承",accept);cancel=art.action(buttons,"取消",func():system.cancel();token=0;status.text="取消：双装备与银两均原样。";refresh())
	art.txt(content,"精炼原每阶登记136、附灵原登记29；本机费用可调，双选合计，原币种/组合算法未完全核实。同部位转移附灵原记录；精炼跨类型转换缺证，继续同类限定。",13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func toggle(_v:bool):
	system.cancel();token=0;refresh()
func pick(index:int,donor:bool):
	if donor:donor_id=donor_ids[index] if index>=0 and index<donor_ids.size() else ""
	else:main_id=ids[index] if index>=0 and index<ids.size() else ""
	system.cancel();token=0;refresh()
func refresh():
	main_pick.clear();donor_pick.clear();ids=[""];donor_ids=[""];main_pick.add_item("请选择接收主装备");donor_pick.add_item("请选择原精炼副装备")
	for id in profile.get("inventory",{}):
		var row=system.item(id)
		if row.is_empty():continue
		var piece=State.record(profile,id);var rank=int(piece.get("refine",{}).get("rank",0))
		var desc="%s · %d星 · %s · %s"%[row.name,rank,Attach.describe(piece.get("soul",{})),"#"+str(piece.uid) if not piece.is_empty() else "普通件"]
		ids.append(id);main_pick.add_item(desc)
		if rank>0 or piece.has("soul"):donor_ids.append(id);donor_pick.add_item(desc)
	main_pick.select(maxi(0,ids.find(main_id)));donor_pick.select(maxi(0,donor_ids.find(donor_id)))
	main_pic.texture=art.icon(main_id) if main_id!="" else null;donor_pic.texture=art.icon(donor_id) if donor_id!="" else null
	var a=State.record(profile,main_id);var b=State.record(profile,donor_id)
	main_note.text=("%d星%s"%[a.get("refine",{}).get("rank",0)," · 原图缺件" if main_pic.texture==null else ""]) if main_id!="" else "请选择"
	donor_note.text=("%d星%s"%[b.get("refine",{}).get("rank",0)," · 原图缺件" if donor_pic.texture==null else ""]) if donor_id!="" else "请选择"
	var q=system.preview(profile,main_id,donor_id,star_choice.button_pressed,soul_choice.button_pressed)
	now_label.text=("%d → %d星\n副装备清零（原属性 +%d）"%[q.before,q.after,q.new_refine.value] if q.do_star else "不选择精炼；两件原星级不变") if q.ok else q.message
	soul_label.text=("主[%s] → [%s]"%[Attach.describe(q.old_soul),Attach.describe(q.new_soul)] if q.do_soul else "未选附灵；各自原结果不变") if q.ok else "请选择传承类别、实际主副装备。"
	price.text=("本机银两：%d　 余额%d"%[q.fee,profile.gold]) if q.ok else ("本机银两余额：%d"%profile.get("gold",0))
	apply.disabled=not q.ok or token!=0;confirm.visible=token>0;cancel.visible=token>0
func request():
	var q=system.quote(profile,main_id,donor_id,star_choice.button_pressed,soul_choice.button_pressed);token=int(q.get("token",0));status.text=q.message;refresh()
func accept():
	var v=system.commit(profile,token,persist_profile);token=0;status.text=v.message;refresh()
