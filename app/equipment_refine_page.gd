extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const Smith=preload("res://game/equipment_refine_smith.gd")
const Source=preload("res://game/equipment_refine_source.gd")
const State=preload("res://game/addition_state.gd")
var art=Art.new()
var system=Smith.new()
var profile={}
var persist_profile:=Callable()
var chosen=""
var token=0
var ids=[]
var item_pick:OptionButton
var gear_pic:TextureRect
var stone_pic:TextureRect
var title_pic:TextureRect
var item_note:Label
var detail:Label
var title:Label
var wallet:Label
var status:Label
var buy:Button
var refine:Button
var confirm:Button
var cancel:Button
var diagnostics={}
var onsite:=false
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y);n.size=Vector2(w,h)
func label(host:Control,s:String,x,y,w,h,sz:=16)->Label:
	var l=art.txt(host,s,sz,Color("#7c3b26"));place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func icon(host:Control,x,y,w,h)->TextureRect:
	var t=TextureRect.new();host.add_child(t);place(t,x,y,w,h);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE;return t
func setup(p:Dictionary,source:String,book)->void:
	name="EquipmentRefine";profile=p;system.onsite=onsite;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"千锤百炼大师 · 装备精炼",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"返回原地" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	wallet=art.txt(self,"",16)
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center)
	var pane=Control.new();pane.custom_minimum_size=Vector2(600,390);center.add_child(pane)
	var native_path=art._frame0(art.art_text,"KiloSmelt_BigBG1","data/interface/")
	var native=art._tex(native_path,true)
	if native!=null:
		art.picture(pane,"KiloSmelt_BigBG1",pane.custom_minimum_size,"千锤百炼")
		diagnostics.skin="KiloSmelt_BigBG1"
	else:
		# This sample lacks the entire KiloSmelt skin group. Recreate the
		# observed official 2015 warm-peach left material/right star layout;
		# no historical screenshot is passed off as a runtime asset.
		var panel=Panel.new();pane.add_child(panel);panel.size=pane.custom_minimum_size
		var skin=StyleBoxFlat.new();skin.bg_color=Color("#e3a178");skin.border_color=Color("#a54d36");skin.set_border_width_all(8);skin.set_corner_radius_all(13);panel.add_theme_stylebox_override("panel",skin);diagnostics.skin="2015_official_layout_reconstruction"
		label(pane,"千锤百炼   ·   精炼",207,8,360,34,23)
		var divider=ColorRect.new();pane.add_child(divider);place(divider,180,50,3,325);divider.color=Color("#c28664")
	gear_pic=icon(pane,45,61,93,93);stone_pic=icon(pane,45,202,93,93)
	label(pane,"主装备",44,152,117,26,16);label(pane,"↑",90,179,40,30,22)
	label(pane,"精炼石",45,294,105,24,16)
	item_note=label(pane,"",31,322,137,46,13)
	title=label(pane,"",200,55,380,40,19);title_pic=icon(pane,205,103,42,42)
	detail=label(pane,"",199,145,380,98,17)
	refine=art.action(pane,"精炼（65%）",request.bind("refine"));place(refine,326,258,158,44)
	label(pane,"• 使用真实精炼石增加装备类型属性\n• 成功原65%，当前未核失败规则为本机可调",202,313,373,64,15)
	item_pick=OptionButton.new();content.add_child(item_pick);item_pick.item_selected.connect(pick)
	var row=HBoxContainer.new();content.add_child(row);buy=art.action(row,"本机采购精炼石",request.bind("buy"));row.visible=not onsite
	status=art.txt(content,"",15);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bar=HBoxContainer.new();content.add_child(bar);confirm=art.action(bar,"确认",accept);cancel=art.action(bar,"取消",func():system.cancel();token=0;status.text="未消费；原装备和材料保留。";refresh())
	art.txt(content,"原石商城54灵石，本机银两补给为独立设定。攻击第3列被官网实图双重核证；其余四列的生命/法力/防御/敏捷映射明确是本机可配假设，不重算已得记录。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func pick(i:int):
	chosen=ids[i] if i>=0 and i<ids.size() else "";system.cancel();token=0;refresh()
func refresh():
	item_pick.clear();ids=[""];item_pick.add_item("选实际可核精炼装备")
	for id in profile.get("inventory",{}):
		var r=system.item(id)
		if r.is_empty():continue
		ids.append(id);var piece=State.record(profile,id)
		item_pick.add_item(str(r.name)+" · 精炼"+str(piece.get("refine",{}).get("rank",0))+"星")
	item_pick.select(maxi(0,ids.find(chosen)))
	var a=State.inspect(profile);wallet.text="银两 %d　 原精炼石 %d/99"%[profile.get("gold",0),a.get(State.REFINE_SUPPLY,0)]
	var row=system.item(chosen);var p=State.record(profile,chosen);var r=p.get("refine",{});var rank=int(r.get("rank",0));var stat=system.source.stat_for(chosen)
	gear_pic.texture=art.icon(chosen) if chosen!="" else null;stone_pic.texture=art.icon(Source.STONE)
	item_note.text=("装备原图缺件" if chosen!="" and gear_pic.texture==null else "")+("\n石原图缺件 · 8003070" if stone_pic.texture==null else "")
	title.text=("%s · %d星"%[row.name,rank]) if not row.is_empty() else "请选择主装备"
	var tier=int(ceili(float(rank)/10.)*10);var key=system.source.titles.get(tier,"")
	title_pic.texture=art._tex(art._frame0(art.art_text,key,"data/interface/"),true) if key!="" else null
	var q=system.preview(profile,"refine",chosen)
	detail.text=("%s：+%d → +%d\n原成功率：65%%\n%s"%[Smith.NAMES[stat],int(r.get("value",0)),q.next.value,"攻击原图已核" if stat=="atk" else "其他列暂为本机可配映射"] if q.ok else q.message)
	refine.disabled=not q.ok or token!=0;buy.disabled=not system.preview(profile,"buy").ok or token!=0;confirm.visible=token>0;cancel.visible=token>0
func request(op:String):
	if token!=0:return
	if onsite and op=="buy":system.cancel();token=0;status.text="这里不卖材料，请从独立供给渠道获取。";refresh();return
	var q=system.quote(profile,op,chosen if op=="refine" else "")
	status.text=q.message;token=int(q.get("token",0))
	if WorkshopAction.direct("refine",q):accept();return
	refresh()
func accept():
	if token==0:return
	var q=system.commit(profile,token,persist_profile);token=0;status.text=q.message;refresh()
