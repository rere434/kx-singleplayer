extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const DialogArt=preload("res://app/npc_dialog_art.gd")
const Service=preload("res://game/socket_smith.gd")
const State=preload("res://game/addition_state.gd")
# Actual official gen05.jpg choice order, two columns. Unimplemented uses remain visible.
const ORDER=[["8001001","战斗力"],["8001004","加伤害"],["8001007","减伤害"],["8001010","经验"],["8001013","生命"],["8001016","敏捷"],["8001019","法力"]]
var onsite:=false
var art=Art.new()
var chrome=DialogArt.new()
var system=Service.new()
var profile:Dictionary
var persist_profile:=Callable()
var family_buttons={}
var tier_buttons=[]
var chosen_family=""
var chosen_tier=1
var input_slot:TextureRect
var output_slot:TextureRect
var stock:Label
var status:Label
var detail:Label
var economy:Label
var wallet:Label
var selected_label:Label
var fuse_button:Button
var buy_button:Button
var confirm:Button
var cancel:Button
var token=0
func _exit_tree():
	if is_instance_valid(art):art.free()
func label(host:Node,text_:String,size:=15,c:=Color("#773f29"))->Label:
	var n=art.txt(host,text_,size,c);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return n
func box_style()->StyleBox:
	var t=chrome.tex("bg",1);art.diagnostics.OriginalFusionDialog={"loaded":t!=null,"source":"NPCDialogBox_BG"}
	if t!=null:
		var frame=StyleBoxTexture.new();frame.texture=t
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:frame.set_texture_margin(side,18);frame.set_content_margin(side,20)
		return frame
	var fallback=StyleBoxFlat.new();fallback.bg_color=Color("#f3e1c2");fallback.border_color=Color("#cb8b74");fallback.set_border_width_all(2);fallback.set_corner_radius_all(9);fallback.set_content_margin_all(18)
	return fallback
func actual_npc()->String:
	var db=art.resolver
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not cp is String or cp.length()!=23940:return "宝石工匠 · 本机锻造"
	db._cp=cp
	var tables=[]
	for path in [["ini","NpcID.dat"],["ini","MapFlagNPC.ini"],["ini","MapDestination.ini"]]:
		var bytes=art._file(path,2097152,false)
		if not bytes is PackedByteArray:return "宝石工匠 · 本机锻造"
		tables.append(db._decode(bytes,false).replace("\r",""))
	var flag=section(tables[1],"8298");var name_=section(tables[0],"8298");var nav=section(tables[2],"宝石镶嵌")
	if flag.contains("mapid=1000\n") and flag.contains("pos=211,270\n") and flag.contains("Tips=宝石工匠") and name_.contains("Nickname=鲁广智") and nav.contains("mapid=1000\n") and nav.contains("npcid=8298"):
		return "宝石工匠 · 鲁广智（本机原导航）"
	return "宝石工匠 · 本机锻造"
func section(s:String,key:String)->String:
	var start="["+key+"]\n"
	if s.count(start)!=1:return ""
	var offset=s.find(start)+start.length();var end=s.find("\n[",offset)
	return s.substr(offset) if end<0 else s.substr(offset,end-offset)
func setup(p:Dictionary,source:String,proof=null):
	name="GemFusion";profile=p;system.setup(source,proof);chrome.setup(source)
	art.resolver.root_path=source;art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);var title=art.txt(top,"宝石融合",23);title.size_flags_horizontal=SIZE_EXPAND_FILL
	wallet=art.txt(top,"",15);art.action(top,"返回鲁广智" if onsite else "返回人物背包",close)
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var root=VBoxContainer.new();sc.add_child(root);root.size_flags_horizontal=SIZE_EXPAND_FILL;root.add_theme_constant_override("separation",12)
	var center=CenterContainer.new();root.add_child(center)
	var panel=PanelContainer.new();center.add_child(panel);panel.custom_minimum_size=Vector2(710,320);panel.add_theme_stylebox_override("panel",box_style())
	var col=VBoxContainer.new();panel.add_child(col);col.add_theme_constant_override("separation",6)
	var nm=label(col,"宝石工匠 · 鲁广智" if onsite else actual_npc(),20,Color("#943a2f"));nm.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	# Native NPC portrait is not independently tied to 8298 in the sample; no substitute face.
	label(col,"原工匠立绘未核；本机菜单按原宝石七种选项。",12,Color("#8f6f56"))
	label(col,"同一种宝石，10枚初级可融合1枚中级；30枚中级可融合1枚高级。请选择宝石类别。",18)
	var grid=GridContainer.new();grid.columns=2;col.add_child(grid);grid.add_theme_constant_override("h_separation",20);grid.add_theme_constant_override("v_separation",4)
	var native_choice=chrome.tex("choice")
	art.diagnostics.OriginalFusionChoice={"loaded":native_choice!=null,"source":"DialogBox_FunctionIco"}
	for record in ORDER:
		var id:String=record[0];var b=art.action(grid,record[1]+"宝石",pick_family.bind(id));b.custom_minimum_size=Vector2(295,34);b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.flat=true;b.icon=native_choice;b.add_theme_constant_override("icon_max_width",22);b.add_theme_color_override("font_color",Color("#81382d"));b.add_theme_color_override("font_hover_color",Color("#b23a31"));b.add_theme_color_override("font_disabled_color",Color("#9c8877"))
		family_buttons[id]=b
	var exit=art.action(grid,"我先看看",close);exit.flat=true;exit.icon=native_choice;exit.add_theme_color_override("font_color",Color("#81382d"))
	var selection=PanelContainer.new();root.add_child(selection);selection.add_theme_stylebox_override("panel",box_style())
	var inner=VBoxContainer.new();selection.add_child(inner);inner.add_theme_constant_override("separation",6)
	selected_label=label(inner,"请选择宝石",20);selected_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var tiers=HBoxContainer.new();inner.add_child(tiers);tiers.alignment=BoxContainer.ALIGNMENT_CENTER
	for k in [1,2]:
		var t=art.action(tiers,"10初 → 1中" if k==1 else "30中 → 1高",pick_tier.bind(k));tier_buttons.append(t)
	var row=HBoxContainer.new();inner.add_child(row);row.alignment=BoxContainer.ALIGNMENT_CENTER
	input_slot=TextureRect.new();row.add_child(input_slot);input_slot.custom_minimum_size=Vector2(60,60);input_slot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;input_slot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stock=label(row,"",17);stock.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	output_slot=TextureRect.new();row.add_child(output_slot);output_slot.custom_minimum_size=Vector2(60,60);output_slot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;output_slot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	economy=label(inner,"",14);economy.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var actions=HBoxContainer.new();inner.add_child(actions);actions.alignment=BoxContainer.ALIGNMENT_CENTER
	buy_button=art.action(actions,"本机补购缺少的石",request.bind("buy_fusion_input"));fuse_button=art.action(actions,"融合一枚",request.bind("fuse"))
	confirm=art.action(actions,"确认",accept);cancel=art.action(actions,"取消",discard)
	detail=label(inner,"",15);detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=label(inner,"",15);status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	refresh()
func input_id()->String:return str(int(chosen_family)+chosen_tier-1) if chosen_family!="" else ""
func close():system.cancel();back_requested.emit()
func pick_family(id:String):
	system.cancel();token=0;chosen_family=id;chosen_tier=1;status.text="";refresh()
func pick_tier(n:int):
	system.cancel();token=0;chosen_tier=n;status.text="";refresh()
func discard():
	system.cancel();token=0;status.text="已取消，未消费任何宝石或银两。";refresh()
func refresh():
	var f=system.facts;var a=State.inspect(profile);var supply=State.socket_supply(a);var id=input_id();var recipe=f.fusion_recipe(id)
	wallet.text="银两：%d"%int(profile.get("gold",0))
	for base in family_buttons:
		var btn=family_buttons[base];var ok=not f.fusion_recipe(base).is_empty() or not f.fusion_recipe(str(int(base)+1)).is_empty()
		var rec=f.gem_catalog.get(base,{});var label_=State.gem_name(base).trim_prefix("初级")
		btn.text=("◆ " if chosen_family==base else "")+label_+("（未接实战）" if not ok else "")
		btn.disabled=token!=0 or not ok
		btn.tooltip_text=rec.get("where","原作用尚未核实")
	for i in 2:tier_buttons[i].disabled=token!=0 or chosen_family=="" or f.fusion_recipe(str(int(chosen_family)+i)).is_empty()
	tier_buttons[0].text=("◆ " if chosen_tier==1 else "")+"10初 → 1中"
	tier_buttons[1].text=("◆ " if chosen_tier==2 else "")+"30中 → 1高"
	var fuse=system.preview(profile,"fuse","",id);var buy=system.preview(profile,"buy_fusion_input","",id) if not onsite else {"ok":false,"message":""};buy_button.visible=not onsite
	fuse_button.disabled=token!=0 or not fuse.ok;buy_button.disabled=token!=0 or not buy.ok
	confirm.visible=token!=0;cancel.visible=token!=0
	if recipe.is_empty():
		selected_label.text="先选择已核实战宝石类别";stock.text="本机只开放已经实际实现效果的宝石；未开放战斗力。";economy.text="不使用装备孔内的石、白碧石或血脂石作为融合材料。"
		input_slot.texture=null;output_slot.texture=null
	else:
		var output=str(recipe.output);var owned=State.socket_quantity(supply,id);var need=int(recipe.quantity);var has_output=State.socket_quantity(supply,output)
		selected_label.text=State.gem_name(id)+" → "+State.gem_name(output)
		input_slot.texture=art.icon(id);output_slot.texture=art.icon(output)
		stock.text="%s %d / %d　→　%s +1（现有%d）"%[State.gem_name(id),owned,need,State.gem_name(output),has_output]
		var fee=int(system.policy.get("fusion_silver",0));var cost=need*system.material_price(id)+fee;var direct=system.material_price(output)
		economy.text="每次融合工费 %d 本机银。"%fee
		if onsite:economy.text+="本柜不售宝石，数量以手中同种同阶实物为准。"
		elif system.policy.get("allow_direct_high_tiers",true):economy.text+="本机直购%s%d银，全部采购融合需%d银（不是原服经济）。"%[State.gem_name(output),direct,cost]
		else:economy.text+="本机中高级直购已关闭；已有石及真实融合不受影响。"
		buy_button.text="本机补购缺少%d枚"%maxi(0,need-owned)
		fuse_button.text="消耗%d枚，融合1枚"%need
		detail.text=fuse.message+"\n"+buy.message
	if token!=0:
		confirm.text="确认融合" if system.pending.quote.op=="fuse" else "确认补购"
		detail.text=system.pending.quote.message
	elif recipe.is_empty():detail.text="明确选定同种类、同品质后才可核对材料。"
func request(op:String):
	if token!=0 or (onsite and op!="fuse"):return
	var q=system.quote(profile,op,"",input_id())
	if q.ok:token=q.token
	if WorkshopAction.direct("gem_fusion",q):accept();return
	status.text="" if q.ok else q.message;refresh()
func accept():
	if token==0:return
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message;refresh()
