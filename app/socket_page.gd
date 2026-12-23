extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Service=preload("res://game/socket_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var art=Art.new()
var system=Service.new()
var profile:Dictionary
var persist_profile:=Callable()
var chosen=""
var page:=0
var ids:Array=[]
var cells:Array=[]
var badges:Array=[]
var gear_slot:Button
var socket_slot:Button
var second_slot:Button
var drill_button:Button
var gem_button:Button
var open_button:Button
var inlay_button:Button
var confirm:Button
var cancel:Button
var status:Label
var detail:Label
var inset:Label
var stock_note:Label
var wallet:Label
var page_text:Label
var prev:Button
var next:Button
var token:=0
const SCALE=1.20
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y)*SCALE;n.size=Vector2(w,h)*SCALE
func words(n:Control,s:String,x,y,w,h,sz:=14,color:=Color("#5e351d"))->Label:
	var l=art.txt(n,s,sz,color);place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func button(n:Control,s:String,cb:Callable,x,y,w,h)->Button:
	var b=art.action(n,s,cb);place(b,x,y,w,h);return b
func solid(n:Control,x,y,w,h,bg:Color,edge:Color,stroke:=2)->void:
	var p=Panel.new();n.add_child(p);place(p,x,y,w,h);p.mouse_filter=MOUSE_FILTER_IGNORE
	var skin=StyleBoxFlat.new();skin.bg_color=bg;skin.border_color=edge;skin.set_border_width_all(stroke);skin.set_corner_radius_all(6);p.add_theme_stylebox_override("panel",skin)
func setup(p:Dictionary,source:String)->void:
	name="SocketSmith";profile=p;system.setup(source)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var header=HBoxContainer.new();add_child(header);art.txt(header,"宝石开孔与镶嵌",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(header,"返回人物背包",close)
	var scroll=ScrollContainer.new();add_child(scroll);scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var col=VBoxContainer.new();scroll.add_child(col);col.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();col.add_child(center);var row=HBoxContainer.new();center.add_child(row);row.add_theme_constant_override("separation",16)
	var left=Control.new();left.custom_minimum_size=Vector2(284,344)*SCALE;row.add_child(left)
	var skin=art._tex(art._frame0(art.art_text,"Gem_GemEnchaseBG","data/interface/"),true)
	art.diagnostics.Gem_GemEnchaseBG={"loaded":skin!=null,"path":art._frame0(art.art_text,"Gem_GemEnchaseBG","data/interface/")}
	if skin!=null:
		var pic=TextureRect.new();left.add_child(pic);pic.texture=skin;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.mouse_filter=MOUSE_FILTER_IGNORE;pic.size=left.custom_minimum_size
	else:
		# The actual sample lacks the native Gem DDS. Use the original screenshot's warm frame, not the unrelated Equip_OpenBit (bag-slot) art.
		solid(left,0,0,284,344,Color("#ab5d37"),Color("#754426"),3)
		solid(left,7,7,270,33,Color("#b8794b"),Color("#e5bb77"))
		words(left,"宝石镶嵌与替换",35,8,214,29,20,Color("#ffe2a6"))
		solid(left,10,45,264,205,Color("#c99b67"),Color("#f1d49b"))
		solid(left,10,254,264,51,Color("#d6ac78"),Color("#efcd91"))

	gear_slot=button(left,"放入装备",clear,24,57,116,100)
	socket_slot=button(left,"未开启",func():pass,25,167,57,53);socket_slot.disabled=true
	second_slot=button(left,"未开放",func():pass,93,167,57,53);second_slot.disabled=true
	var locked=art._tex(art._frame0(art.art_text,"Gem_GemNoplace1BG","data/interface/"),true)
	if locked!=null:second_slot.icon=locked;second_slot.expand_icon=true
	inset=words(left,"",152,54,115,173,14)
	stock_note=words(left,"",17,253,248,51)
	# Local open-tool transaction has separate confirmation, not an assumed socket on the item.
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,312)*SCALE;row.add_child(bag);art.picture(bag,"Pack_BG",bag.custom_minimum_size,"背包")
	for i in 40:
		var b=button(bag,"",pick.bind(i),32+(i%8)*35,43+(i/8)*35,33,33);cells.append(b)
		var l=words(b,"",0,17,30,13,11,Color.WHITE);l.add_theme_color_override("font_outline_color",Color.BLACK);l.add_theme_constant_override("outline_size",4);badges.append(l)
	wallet=words(bag,"",52,225,95,22,12)
	var nav=HBoxContainer.new();bag.add_child(nav);place(nav,164,264,172,29)
	prev=art.action(nav,"‹",turn.bind(-1));page_text=art.txt(nav,"",13,Color("#5e351d"));next=art.action(nav,"›",turn.bind(1))
	var ops=HFlowContainer.new();col.add_child(ops)
	drill_button=art.action(ops,"采购开天宝锥",request.bind("buy_drill"));gem_button=art.action(ops,"采购初级法力宝石",request.bind("buy_gem"))
	open_button=art.action(ops,"开启第一个孔",request.bind("open"));inlay_button=button(left,"镶嵌",request.bind("inlay"),15,310,72,28)
	var replace=button(left,"替换",func():pass,105,310,72,28);replace.disabled=true;replace.tooltip_text="原攻略说明替换会销毁旧宝石，本机暂不开。"
	button(left,"取消",clear,196,310,72,28)
	var native=art._tex(art._frame0(art.art_text,"Gem_EnchaseBtn","data/interface/"),true)
	if native!=null:inlay_button.icon=native;inlay_button.text="";inlay_button.expand_icon=true;inlay_button.accessibility_name="镶嵌"
	confirm=art.action(ops,"确认",accept);cancel=art.action(ops,"取消确认",discard)
	detail=art.txt(col,"",15);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(col,"",14,Color("#c6eccd"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.text="仅第一孔与初级法力宝石。缺原底板时按原图布局重排，不借锦囊或其他系统贴图。";refresh()
func close():system.cancel();back_requested.emit()
func clear():chosen="";discard()
func discard():
	token=0;system.cancel();status.text="已取消，未消耗材料。";refresh()
func turn(n:int):page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i>=ids.size():return
	system.cancel();token=0;chosen=ids[page*40+i];status.text="";refresh()
func icon(b:Button,id:String,txt:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=txt if b.icon==null else "";b.tooltip_text=txt;art.slotstyle(b,false)
func refresh():
	var f=system.facts;var state=State.inspect(profile);var supply=State.socket_supply(state)
	ids=profile.get("inventory",{}).keys().filter(func(k):return k is String and Gear.owned(profile,k));ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i];var nm=str(f.items.get(id,{}).get("name",f.materials.get(id,{}).get("name",id)))
		icon(b,id,nm.left(2));b.disabled=id=="" or not f.has(id);art.slotstyle(b,id!="" and id==chosen);b.tooltip_text=nm+State.display(profile,id);badges[i].text=str(profile.inventory[id]) if id!="" else ""
	wallet.text=str(profile.get("gold",0));prev.disabled=page==0;next.disabled=(page+1)*40>=ids.size();page_text.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var info=State.record(profile,chosen);var socket=info.get("socket",{});var name_=str(f.items.get(chosen,{}).get("name","放入装备"))
	icon(gear_slot,chosen,name_);gear_slot.disabled=chosen==""
	var embedded=socket.get("gem","")==State.MANA_GEM
	icon(socket_slot,State.MANA_GEM if embedded else "","法力宝石" if embedded else ("空孔" if socket.has("holes") else "未开启"))
	inset.text=("第1孔已开启\n灵气凭据6000\n"+("已镶嵌\n法力上限 +250" if embedded else "等待镶嵌") if not socket.is_empty() else ("原物品为零孔\n需开天宝锥开启第1孔\n不能直接镶嵌" if f.has(chosen) else "请选择已核饰品"))
	stock_note.text="开天宝锥 ×%d　初级法力宝石 ×%d\n第2孔/替换/拆取均未开放"%[int(supply.get("drills",0)),int(supply.get("gems",0))]
	for b in [[drill_button,"buy_drill"],[gem_button,"buy_gem"],[open_button,"open"],[inlay_button,"inlay"]]:
		var ready=system.preview(profile,b[1],chosen);b[0].disabled=token!=0 or not ready.ok;b[0].tooltip_text=ready.message
	drill_button.text="采购宝锥 · %s银"%str(system.policy.get("drill_silver","—"));gem_button.text="采购法力宝石 · %s银"%str(system.policy.get("gem_silver","—"))
	confirm.visible=token!=0;cancel.visible=token!=0
	if token!=0:confirm.text={"buy_drill":"确认采购宝锥","buy_gem":"确认采购宝石","open":"确认开启首孔","inlay":"确认镶嵌"}[system.pending.quote.op]
	detail.text=name_+State.display(profile,chosen)+"\n"+(system.pending.quote.message if token!=0 else (system.preview(profile,"inlay",chosen).message if not socket.is_empty() else system.preview(profile,"open",chosen).message))+"\n卸下装备时停止宝石加成；宝石仍保存在同一标记件。"
func request(op:String):
	if token!=0:return
	var q=system.quote(profile,op,chosen)
	if q.ok:token=q.token
	status.text="" if q.ok else q.message;refresh()
func accept():
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message;refresh()
