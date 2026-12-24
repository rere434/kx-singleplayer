extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_nimbus_smith.gd")
const Source=preload("res://game/equipment_nimbus_source.gd")
const State=preload("res://game/addition_state.gd")
var onsite:=false
var art=Art.new()
var system=Smith.new()
var profile={}
var persist_profile:=Callable()
var main_id=""
var donor_id=""
var ids=[]
var token=0
var main_pick:OptionButton
var donor_pick:OptionButton
var quantity:SpinBox
var progress_bar:ProgressBar
var amount:Label
var detail:Label
var status:Label
var main_icon:TextureRect
var donor_icon:TextureRect
var main_label:Label
var donor_label:Label
var fuse:Button
var confirm:Button
var reject:Button
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y)*1.6;n.size=Vector2(w,h)*1.6
func label(host:Control,t:String,x,y,w,h,sz:=14)->Label:
	var l=art.txt(host,t,sz,Color("#562f21"));place(l,x,y,w,h);l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func icon(host:Control,x,y,w,h)->TextureRect:
	var pic=TextureRect.new();host.add_child(pic);place(pic,x,y,w,h);pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.mouse_filter=MOUSE_FILTER_IGNORE;return pic
func setup(p:Dictionary,source:String,book)->void:
	name="EquipmentNimbus";profile=p;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"灵宝仙 · 灵气融合",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"离开灵宝仙" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center)
	var stage=Control.new();stage.custom_minimum_size=Vector2(287,257)*1.6;center.add_child(stage)
	art.picture(stage,"Amalgamation_NimbusFuseBG",stage.custom_minimum_size,"灵气融合")
	main_icon=icon(stage,45,65,84,47);donor_icon=icon(stage,159,65,84,47)
	main_label=label(stage,"主装备",38,113,96,34);donor_label=label(stage,"辅助装备",150,113,96,34)
	progress_bar=ProgressBar.new();stage.add_child(progress_bar);place(progress_bar,55,155,172,14);progress_bar.show_percentage=false
	var bg=StyleBoxFlat.new();bg.bg_color=Color("#945b37");bg.set_corner_radius_all(5);var fill=StyleBoxFlat.new();fill.bg_color=Color("#f5d574");fill.set_corner_radius_all(5)
	progress_bar.add_theme_stylebox_override("background",bg);progress_bar.add_theme_stylebox_override("fill",fill)
	amount=label(stage,"",38,170,211,25,14)
	fuse=art.action(stage,"融合",ask);place(fuse,98,213,90,30)
	var cols=HBoxContainer.new();content.add_child(cols)
	main_pick=OptionButton.new();cols.add_child(main_pick);main_pick.size_flags_horizontal=SIZE_EXPAND_FILL;main_pick.item_selected.connect(select_main)
	donor_pick=OptionButton.new();cols.add_child(donor_pick);donor_pick.size_flags_horizontal=SIZE_EXPAND_FILL;donor_pick.item_selected.connect(select_donor)
	art.txt(cols,"副件数",15);quantity=SpinBox.new();cols.add_child(quantity);quantity.min_value=1;quantity.max_value=int(system.cfg.get("max_batch",100));quantity.value=1;quantity.value_changed.connect(func(_n):cancel_pending();refresh(false))
	detail=art.txt(content,"",16);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status=art.txt(content,"",16);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var buttons=HBoxContainer.new();content.add_child(buttons)
	confirm=art.action(buttons,"确认消耗副装备",accept)
	reject=art.action(buttons,"取消",func():cancel_pending();status.text="已取消，原副件保留。";refresh(false))
	art.txt(content,"原帮助：同类型非凡品副件良/上/精品/仙品分别+1/+5/+20/+200；累计6000首孔、18000第二孔。武器仍走血脂石旧路线。旧道具孔来源凭据不重算。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh(true)
func cancel_pending():
	system.cancel();token=0
func select_main(i:int):
	main_id=ids[i] if i>=0 and i<ids.size() else "";cancel_pending();refresh(false)
func select_donor(i:int):
	donor_id=ids[i] if i>=0 and i<ids.size() else "";cancel_pending();refresh(false)
func refresh(rebuild:bool):
	if rebuild:
		ids=[""]
		main_pick.clear();donor_pick.clear();main_pick.add_item("选择主装备（保留）");donor_pick.add_item("选择辅助装备（消耗）")
		for id in profile.get("inventory",{}):
			var row=system.item(id)
			if row.is_empty():continue
			ids.append(id)
			main_pick.add_item(str(row.name)+" ×"+str(profile.inventory[id])+" · "+str(id))
			donor_pick.add_item(str(row.name)+" ×"+str(profile.inventory[id])+" · "+str(id))
		main_pick.select(maxi(0,ids.find(main_id)));donor_pick.select(maxi(0,ids.find(donor_id)))
	var piece=State.record(profile,main_id)
	var n=Source.get_progress(piece);var points=int(n.points)
	main_icon.texture=art.icon(main_id) if main_id!="" else null;donor_icon.texture=art.icon(donor_id) if donor_id!="" else null
	main_label.text=("保留 "+main_id if main_icon.texture!=null else "主装备 "+main_id+" 原图缺件" if main_id!="" else "主装备")
	donor_label.text=("消耗 "+donor_id if donor_icon.texture!=null else "辅助 "+donor_id+" 原图缺件" if donor_id!="" else "辅助装备")
	progress_bar.max_value=6000 if points<6000 else 18000;progress_bar.value=points
	amount.text="累计 %d / %d　%d孔"%[points,int(progress_bar.max_value),Source.stage(points)]
	var q=system.preview(profile,main_id,donor_id,int(quantity.value));detail.text=q.message;fuse.disabled=not q.ok
	confirm.visible=token>0;reject.visible=token>0
func ask():
	var r=system.quote(profile,main_id,donor_id,int(quantity.value));token=int(r.get("token",0));status.text=r.message;refresh(false)
func accept():
	var r=system.commit(profile,token,persist_profile);token=0;status.text=r.message;refresh(true)
