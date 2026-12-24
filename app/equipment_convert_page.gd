extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_convert_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const SRC=preload("res://game/equipment_convert_source.gd")
const SCALE=1.30
var art=Art.new()
var system=Smith.new()
var profile:Dictionary
var persist_profile:=Callable()
var chosen=""
var ids=[]
var token=0
var page=0
var cells=[]
var badges=[]
var main_btn:Button
var preview_btn:Button
var material_btn:Button
var convert_btn:Button
var buy_btn:Button
var confirm:Button
var cancel:Button
var prev_btn:Button
var next_btn:Button
var details:Label
var status:Label
var panel_info:Label
var page_note:Label
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,rect:Array):
	n.position=Vector2(rect[0],rect[1])*SCALE;n.size=Vector2(rect[2],rect[3])*SCALE
func button(host:Control,s:String,cb:Callable,rect:Array)->Button:
	var b=art.action(host,s,cb);place(b,rect);return b
func words(host:Control,s:String,rect:Array,n:=13)->Label:
	var l=art.txt(host,s,n,Color("#5b321b"));place(l,rect);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func item(b:Button,id:String,s:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=s if b.icon==null else "";b.tooltip_text=s;art.slotstyle(b,false)
func setup(p:Dictionary,path:String,book):
	profile=p;name="EquipmentConvert";system.setup(path,book)
	art.resolver.root_path=path;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"装备兑换 · 鲁小班",22).size_flags_horizontal=SIZE_EXPAND_FILL;art.action(top,"返回人物背包",func():system.cancel();back_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center);var row=HBoxContainer.new();center.add_child(row);row.add_theme_constant_override("separation",18)
	# Original exchange frame/buttons; hitboxes fitted locally. GUI 0-1844 is the downgrade window.
	var original=Control.new();original.custom_minimum_size=Vector2(295,326)*SCALE;row.add_child(original);art.picture(original,"Equip_ExchangeBG",original.custom_minimum_size,"装备兑换")
	main_btn=button(original,"物品放置",clear,[34,58,98,99]);preview_btn=button(original,"兑换预览",func():pass,[156,89,98,98]);preview_btn.disabled=true
	material_btn=button(original,"材料",func():pass,[57,216,45,46]);material_btn.disabled=true
	panel_info=words(original,"原要求%s／+9以上／至少一孔"%system.source.grade_label(),[112,199,156,64],12)
	convert_btn=button(original,"兑换",request.bind("convert"),[48,288,66,27]);var icon=art._tex(art._frame0(art.art_text,"Equip_ExchangeBtn","data/interface/"),true)
	if icon!=null:convert_btn.icon=icon;convert_btn.text="";convert_btn.expand_icon=true;convert_btn.accessibility_name="兑换"
	button(original,"关闭",clear,[175,288,65,27])
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,312)*SCALE;row.add_child(bag);art.picture(bag,"Pack_BG",bag.custom_minimum_size,"人物背包")
	for i in 40:
		var b=button(bag,"",pick.bind(i),[32+i%8*35,43+(i/8)*35,33,33]);cells.append(b)
		var l=words(b,"",[0,17,29,13],11);l.add_theme_color_override("font_color",Color.WHITE);l.add_theme_color_override("font_outline_color",Color.BLACK);l.add_theme_constant_override("outline_size",4);badges.append(l)
	var nav=HBoxContainer.new();bag.add_child(nav);place(nav,[164,264,172,29]);prev_btn=art.action(nav,"‹",turn.bind(-1));page_note=art.txt(nav,"",13,Color("#5b321b"));next_btn=art.action(nav,"›",turn.bind(1))
	var buttons=HBoxContainer.new();content.add_child(buttons);buttons.alignment=BoxContainer.ALIGNMENT_CENTER;buy_btn=art.action(buttons,"采购易元石",request.bind("buy"));confirm=art.action(buttons,"确认兑换",accept);cancel=art.action(buttons,"取消确认",discard)
	details=art.txt(content,"",15);details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;details.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(content,"原始180双向兑换边；仅开放两端均有本机真实来源的同槽装备。",14,Color("#c2e8ce"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	refresh()
func clear():chosen="";discard()
func discard():system.cancel();token=0;status.text="取消确认，装备/费用未改。";refresh()
func turn(n):page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i>=ids.size():return
	system.cancel();token=0;chosen=ids[page*40+i];status.text="";refresh()
func refresh():
	if system.book==null:return
	ids=profile.inventory.keys().filter(func(k):return k is String and Gear.owned(profile,k));ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i];var nm=system.display_name(id,id)
		item(b,id,nm.left(2));b.disabled=id=="" or not system.source.rows.has(id);b.tooltip_text=nm+State.display(profile,id);art.slotstyle(b,id!="" and id==chosen);badges[i].text=str(profile.inventory[id]) if id!="" else ""
	prev_btn.disabled=page==0;next_btn.disabled=(page+1)*40>=ids.size();page_note.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var dest=system.source.rows.get(chosen,"");var m=State.record(profile,chosen)
	item(main_btn,chosen,system.display_name(chosen,"物品放置")+State.display(profile,chosen))
	item(preview_btn,dest,system.display_name(dest,"兑换预览（原目标尚缺完整资料）"))
	var n=int(profile.inventory.get(SRC.MATERIAL,0));item(material_btn,SRC.MATERIAL if n>0 else "","易元石 ×%d"%n)
	panel_info.text="%s · +9以上 · ≥一孔\n易元石 %d · %d银"%[system.source.grade_label(),n,int(profile.gold)]
	var q=system.preview(profile,"convert",chosen);var buy=system.preview(profile,"buy")
	buy_btn.text="采购易元石 · %d银"%int(system.cfg.get("stone_silver",0));buy_btn.disabled=token!=0 or not buy.ok
	convert_btn.disabled=token!=0 or not q.ok;confirm.visible=token!=0;cancel.visible=token!=0
	if token!=0:confirm.text="确认采购" if system.pending.q.op=="buy" else "确认兑换"
	details.text=system.source.error if not system.source.error.is_empty() else (str(system.pending.q.message) if token!=0 else q.message)
func request(op:String):
	if token!=0:return
	var q=system.quote(profile,op,chosen)
	if q.ok:token=q.token
	status.text="" if q.ok else q.message;refresh()
func accept():
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message
	if r.ok and r.get("dest","")!="":chosen=r.dest
	refresh()
