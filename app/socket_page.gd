extends VBoxContainer
signal back_requested
signal fusion_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const WorkshopDetail=preload("res://app/workshop_slot_detail.gd")
const Service=preload("res://game/socket_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var onsite:=false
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
var drill2_button:Button
var open2_button:Button
var replace_button:Button
var remove_button:Button
var blood_box:VBoxContainer
var blood_frame:PanelContainer
var buy3:Button
var buy10:Button
var unpack3:Button
var unpack10:Button
var weapon1:Button
var weapon2:Button
var blood_note:Label
var gem_picker:OptionButton
var catalog_note:Label
var chosen_gem=State.MANA_GEM
var selected_hole=1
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
	var b=WorkshopDetail.button(n,s,cb);place(b,x,y,w,h);return b
func solid(n:Control,x,y,w,h,bg:Color,edge:Color,stroke:=2)->void:
	var p=Panel.new();n.add_child(p);place(p,x,y,w,h);p.mouse_filter=MOUSE_FILTER_IGNORE
	var skin=StyleBoxFlat.new();skin.bg_color=bg;skin.border_color=edge;skin.set_border_width_all(stroke);skin.set_corner_radius_all(6);p.add_theme_stylebox_override("panel",skin)
func setup(p:Dictionary,source:String,proof=null)->void:
	name="SocketSmith";profile=p;system.setup(source,proof)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var header=HBoxContainer.new();add_child(header);art.txt(header,"宝石工匠 · 镶嵌与替换" if onsite else "宝石开孔与镶嵌",23).size_flags_horizontal=SIZE_EXPAND_FILL
	var switcher=art.action(header,"宝石融合",func():system.cancel();fusion_requested.emit());switcher.visible=not onsite
	art.action(header,"返回鲁广智" if onsite else "返回人物背包",close)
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
	socket_slot=button(left,"未开启",select_hole.bind(1),25,167,57,53);socket_slot.disabled=true
	second_slot=button(left,"未开启",select_hole.bind(2),93,167,57,53);second_slot.disabled=true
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
	blood_frame=PanelContainer.new();col.add_child(blood_frame)
	var npc=preload("res://app/npc_dialog_art.gd").new();npc.setup(source)
	var native_dialog=npc.tex("bg",1);var native_choice=npc.tex("choice")
	art.diagnostics.WeaponDialog={"loaded":native_dialog!=null,"source":"NPCDialogBox_BG"}
	var skin_:StyleBox
	if native_dialog!=null:
		var frame=StyleBoxTexture.new();frame.texture=native_dialog
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:frame.set_texture_margin(side,18);frame.set_content_margin(side,19)
		skin_=frame
	else:
		var frame=StyleBoxFlat.new();frame.bg_color=Color("#f3e1c2");frame.border_color=Color("#cd9077");frame.set_border_width_all(2);frame.set_corner_radius_all(9);frame.set_content_margin_all(18);skin_=frame
	blood_frame.add_theme_stylebox_override("panel",skin_)
	blood_box=VBoxContainer.new();blood_frame.add_child(blood_box)
	var native_title=art.txt(blood_box,"玲珑巧手仙齐大师 · 主手武器开洞",18,Color("#993b30"))
	native_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	blood_note=art.txt(blood_box,"",14,Color("#773f29"));blood_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;blood_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var blood_actions=HFlowContainer.new();blood_box.add_child(blood_actions)
	buy3=art.action(blood_actions,"采购三宝血脂石礼包",request.bind("buy_blood3"))
	unpack3=art.action(blood_actions,"打开三宝礼包（3石）",request.bind("open_blood3"))
	buy10=art.action(blood_actions,"采购至尊血脂石包",request.bind("buy_blood10"))
	unpack10=art.action(blood_actions,"打开至尊包（10石）",request.bind("open_blood10"))
	weapon1=art.action(blood_actions,"主手开第一个洞（3石）",request.bind("open_weapon"))
	weapon2=art.action(blood_actions,"主手开第二个洞（10石）",request.bind("open_weapon2"))
	for choice in [buy3,unpack3,buy10,unpack10,weapon1,weapon2]:
		choice.flat=true;choice.icon=native_choice;choice.add_theme_color_override("font_color",Color("#833e32"));choice.add_theme_color_override("font_hover_color",Color("#b64436"));choice.add_theme_color_override("font_disabled_color",Color("#88735f"));choice.add_theme_constant_override("icon_max_width",19)
	var left_note=art.txt(blood_box,"原版另有副手开洞；本机尚未接独立副手武器，不冒充主手。每洞原+1战斗力（记录）。",13,Color("#805846"));left_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var ops=HFlowContainer.new();col.add_child(ops)
	drill_button=art.action(ops,"采购开天宝锥",request.bind("buy_drill"));drill2_button=art.action(ops,"采购辟地宝钻",request.bind("buy_drill2"))
	gem_picker=OptionButton.new();ops.add_child(gem_picker)
	var gem_ids=system.facts.gem_catalog.keys();gem_ids.sort()
	for id in gem_ids:
		var spec=system.facts.gem_catalog[id]
		gem_picker.add_item(spec.name+("（未接实战）" if not spec.live else ""));gem_picker.set_item_metadata(gem_picker.item_count-1,id)
		if id==chosen_gem:gem_picker.select(gem_picker.item_count-1)
	gem_picker.item_selected.connect(func(i):chosen_gem=str(gem_picker.get_item_metadata(i));system.cancel();token=0;refresh())
	gem_button=art.action(ops,"采购选中宝石",request.bind("buy_gem"))
	open_button=art.action(ops,"开启第一个孔",request.bind("open"));open2_button=art.action(ops,"开启第二个孔",request.bind("open2"));inlay_button=button(left,"镶嵌",request.bind("inlay"),15,310,72,28)
	replace_button=button(left,"替换",request.bind("replace"),105,310,72,28)
	remove_button=button(left,"拆毁",request.bind("remove_gem"),196,310,72,28)
	var backout=art._tex(art._frame0(art.art_text,"Gem_BackoutBtn","data/interface/"),true)
	if backout!=null:remove_button.icon=backout;remove_button.text="";remove_button.expand_icon=true;remove_button.accessibility_name="拆毁已选孔的宝石"
	var reset=art.action(ops,"清除选择",clear);reset.tooltip_text="取消选择，不影响装备。"
	var native=art._tex(art._frame0(art.art_text,"Gem_EnchaseBtn","data/interface/"),true)
	if native!=null:inlay_button.icon=native;inlay_button.text="";inlay_button.expand_icon=true;inlay_button.accessibility_name="镶嵌"
	confirm=art.action(ops,"确认",accept);cancel=art.action(ops,"取消确认",discard)
	detail=art.txt(col,"",15);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(col,"",14,Color("#c6eccd"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	catalog_note=art.txt(col,"",13,Color("#f4d69b"));catalog_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;catalog_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.text="点击装备，再选孔与宝石。同等级或更高宝石可替换；旧石销毁、不返还。";refresh()
func close():system.cancel();back_requested.emit()
func clear():chosen="";selected_hole=1;discard()
func select_hole(n:int):
	selected_hole=n;system.cancel();token=0;refresh()
func discard():
	token=0;system.cancel();status.text="已取消，未消耗材料。";refresh()
func turn(n:int):page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i>=ids.size():return
	system.cancel();token=0;chosen=ids[page*40+i];selected_hole=1;status.text="";refresh()
func icon(b:Button,id:String,txt:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=txt if b.icon==null else "";b.tooltip_text=txt;art.slotstyle(b,false)
func refresh():
	var f=system.facts;var state=State.inspect(profile);var supply=State.socket_supply(state)
	ids=profile.get("inventory",{}).keys().filter(func(k):return k is String and Gear.owned(profile,k));ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i];var nm=str(f.row(id).get("name",f.materials.get(id,{}).get("name",id)))
		icon(b,id,nm.left(2));b.disabled=id=="" or not f.has(id);art.slotstyle(b,id!="" and id==chosen);b.tooltip_text=nm+State.display(profile,id);badges[i].text=str(profile.inventory[id]) if id!="" else "";WorkshopDetail.paint(b,profile,id,nm,f.row(id),f.quality,f.gem_catalog)
	wallet.text=str(profile.get("gold",0));prev.disabled=page==0;next.disabled=(page+1)*40>=ids.size();page_text.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var info=State.record(profile,chosen);var socket=info.get("socket",{});var name_=str(f.row(chosen).get("name","放入装备"))
	icon(gear_slot,chosen,name_);gear_slot.disabled=chosen==""
	var holes=int(socket.get("holes",0));var is_weapon=f.weapon_id(chosen)
	blood_frame.visible=is_weapon and not onsite;blood_box.visible=blood_frame.visible
	for control in [drill_button,drill2_button,open_button,open2_button]:control.visible=not is_weapon and not onsite
	if selected_hole>maxi(1,holes):selected_hole=1
	var first=str(socket.get("gem",""));var second=str(socket.get("gem2",""))
	icon(socket_slot,first,State.gem_name(first) if first!="" else ("空孔" if holes>=1 else "未开启"))
	icon(second_slot,second,State.gem_name(second) if second!="" else ("空孔" if holes==2 else "未开启"))
	socket_slot.disabled=holes<1;second_slot.disabled=holes<2
	art.slotstyle(socket_slot,holes>=1 and selected_hole==1);art.slotstyle(second_slot,holes==2 and selected_hole==2)
	var desc=[]
	for n in range(1,holes+1):
		var id=first if n==1 else second
		desc.append("第%d孔：%s%s"%[n,State.gem_name(id) if id!="" else "空孔",("\n"+Service.effect_text(f.gem_catalog.get(id,{}))) if f.gem_catalog.has(id) else ""])
	inset.text=("\n".join(desc)+"\n旧孔来源凭据%d\n已选第%d孔"%[int(socket.spirit),selected_hole] if holes>0 else ("原物品为零孔\n开天宝锥或灵气融合6000开启第1孔\n不能直接镶嵌" if f.has(chosen) else "请选择已核饰品、防具或主手武器"))
	stock_note.text="开天宝锥×%d  辟地宝钻×%d\n%s×%d"%[State.socket_quantity(supply,State.DRILL),State.socket_quantity(supply,State.DRILL2),State.gem_name(chosen_gem),State.socket_quantity(supply,chosen_gem)]
	if is_weapon:
		inset.text=("\n".join(desc)+"\n血脂石开孔 · 已选%d孔"%selected_hole) if holes>0 else "原武器零孔\n首孔3枚血脂石\n二孔10枚血脂石"
		stock_note.text="血脂石×%d\n%s×%d"%[State.socket_quantity(supply,State.BLOOD),State.gem_name(chosen_gem),State.socket_quantity(supply,chosen_gem)]
		blood_note.text="原血脂石×%d；三宝礼包×%d；至尊包×%d。需确实持有血脂石方可开孔。"%[State.socket_quantity(supply,State.BLOOD),State.socket_quantity(supply,State.BLOOD3),State.socket_quantity(supply,State.BLOOD10)]
	for q in [[buy3,"buy_blood3"],[unpack3,"open_blood3"],[buy10,"buy_blood10"],[unpack10,"open_blood10"],[weapon1,"open_weapon"],[weapon2,"open_weapon2"]]:
		if onsite:continue
		var ready=system.preview(profile,q[1],chosen,chosen_gem,selected_hole);q[0].disabled=token!=0 or not ready.ok;q[0].tooltip_text=ready.message
	buy3.text="采购三宝礼包 · %d银"%system.material_price(State.BLOOD3);buy10.text="采购至尊包 · %d银"%system.material_price(State.BLOOD10)
	for b in [[drill_button,"buy_drill"],[drill2_button,"buy_drill2"],[gem_button,"buy_gem"],[open_button,"open"],[open2_button,"open2"],[inlay_button,"inlay"],[replace_button,"replace"],[remove_button,"remove_gem"]]:
		if onsite and b[1] not in ["inlay","replace","remove_gem"]:b[0].hide();continue
		var ready=system.preview(profile,b[1],chosen,chosen_gem,selected_hole);b[0].disabled=token!=0 or not ready.ok;b[0].tooltip_text=ready.message
	drill_button.text="采购宝锥 · %d银"%system.material_price(State.DRILL)
	drill2_button.text="采购宝钻 · %d银"%system.material_price(State.DRILL2)
	gem_button.text="采购%s · %d银"%[State.gem_name(chosen_gem),system.material_price(chosen_gem)]
	confirm.visible=token!=0;cancel.visible=token!=0;gem_picker.disabled=token!=0
	if token!=0:confirm.text={"buy_drill":"确认采购宝锥","buy_drill2":"确认采购宝钻","buy_gem":"确认采购宝石","open":"确认开启首孔","open2":"确认开启二孔","inlay":"确认镶嵌","replace":"确认销毁旧石并替换","remove_gem":"确认永久拆毁此孔宝石（不返还）","buy_blood3":"确认采购三宝礼包","buy_blood10":"确认采购至尊包","open_blood3":"确认打开三宝礼包","open_blood10":"确认打开至尊包","open_weapon":"确认消耗3石开主手首孔","open_weapon2":"确认消耗10石开主手二孔"}[system.pending.quote.op]
	detail.text=name_+State.display(profile,chosen)+"\n"+(system.pending.quote.message if token!=0 else (system.preview(profile,"inlay",chosen,chosen_gem,selected_hole).message+"\n"+system.preview(profile,"replace",chosen,chosen_gem,selected_hole).message if holes>0 else system.preview(profile,"open_weapon" if is_weapon else "open",chosen).message))+"\n不用装备时停止加成，原孔及宝石不移动。"
	if token==0 and holes>0 and system.fee_source.good:
		detail.text+="\n原普通镶嵌：每颗1万金币；本机当前实收%d银。换石和拆石分别计费。"%[system.fee_source.FEE if system.policy.get("inlay_fee_mode")=="original" else int(system.policy.get("inlay_silver",0))]
	var spec=f.gem_catalog.get(chosen_gem,{})
	catalog_note.text=("原表已核 %d/21 种；本机当前 %d 种可采购镶嵌。%s · 适用：%s"%[f.gem_catalog.size(),f.gem_catalog.values().filter(func(v):return v.live).size(),Service.effect_text(spec),spec.get("where","未核")])
	if onsite:
		stock_note.text="%s ×%d"%[State.gem_name(chosen_gem),State.socket_quantity(supply,chosen_gem)]
		if holes==0 and f.has(chosen):inset.text="此实物尚未开孔；请先找对应工匠。";detail.text=inset.text
		catalog_note.text="本柜仅处理已有孔和已持有、适用的原宝石。不同种类的部位要求不同。"
func request(op:String):
	if token!=0 or (onsite and op not in ["inlay","replace","remove_gem"]):return
	var q=system.quote(profile,op,chosen,chosen_gem,selected_hole)
	if q.ok:token=q.token
	if WorkshopAction.direct("socket",q):accept();return
	status.text="" if q.ok else q.message;refresh()
func accept():
	if token==0:return
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message;refresh()
