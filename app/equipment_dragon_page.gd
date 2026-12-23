extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_dragon_smith.gd")
const Source=preload("res://game/equipment_dragon_source.gd")
const State=preload("res://game/addition_state.gd")
var art=Art.new()
var system=Smith.new()
var profile={}
var persist_profile:=Callable()
var ids=[]
var chosen=""
var rank=1
var token=0
var tabs:TabContainer
var gear_pick:OptionButton
var rank_pick:OptionButton
var gear_pic:TextureRect
var soul_pic:TextureRect
var first_pic:TextureRect
var second_pic:TextureRect
var result_pic:TextureRect
var inlay:Button
var extract:Button
var fuse:Button
var buy:Button
var confirm:Button
var cancel:Button
var gear_info:Label
var soul_info:Label
var fusion_info:Label
var wallet:Label
var status:Label
var diagnostics={}
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):n.position=Vector2(x,y);n.size=Vector2(w,h)
func native_pos(n:Control,key:String):
	var g=system.source.layout.get(key,Source.GEOMETRY[key]);place(n,g[0],g[1],g[2],g[3])
func label(host:Control,s:String,x,y,w,h,sz:=14)->Label:
	var l=art.txt(host,s,sz,Color("#8d0000"));place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func icon(host:Control,key:String)->TextureRect:
	var t=TextureRect.new();host.add_child(t);native_pos(t,key);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE;return t
func pane(title:String,skin:String)->Control:
	var cc=CenterContainer.new();tabs.add_child(cc);cc.name=title
	var root=Control.new();root.custom_minimum_size=Vector2(346,315);cc.add_child(root)
	var tex=art._tex(art._frame0(art.art_text,skin,"data/interface/"),true)
	if tex!=null:art.picture(root,skin,root.custom_minimum_size,title);diagnostics[title]=skin
	else:
		var panel=Panel.new();root.add_child(panel);panel.size=root.custom_minimum_size
		var style=StyleBoxFlat.new();style.bg_color=Color("#e8ad86");style.border_color=Color("#be6c42");style.set_border_width_all(5);style.set_corner_radius_all(12);panel.add_theme_stylebox_override("panel",style)
		diagnostics[title]="native_geometry_reconstruction"
	return root
func setup(p:Dictionary,source:String,book):
	name="EquipmentDragon";profile=p;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"装备龙魂 · 镶嵌／融合",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"返回人物背包",func():system.cancel();back_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	wallet=art.txt(content,"",16)
	art.txt(content,"选择真实装备／散龙魂等级",16)
	gear_pick=OptionButton.new();content.add_child(gear_pick);gear_pick.item_selected.connect(pick_gear)
	rank_pick=OptionButton.new();content.add_child(rank_pick);rank_pick.item_selected.connect(pick_rank)
	var row=HBoxContainer.new();content.add_child(row);buy=art.action(row,"本机采购此阶龙魂",request.bind("buy"));art.action(row,"刷新保护时间",refresh)
	tabs=TabContainer.new();content.add_child(tabs);tabs.custom_minimum_size=Vector2(475,350);tabs.size_flags_horizontal=SIZE_EXPAND_FILL
	var board=pane("镶嵌","DragonAnima_DragonAnimaBG2")
	gear_pic=icon(board,"1930-5630");soul_pic=icon(board,"1930-5629")
	label(board,"装备",52,3,85,26);label(board,"龙魂",205,3,85,26);label(board,"+",152,45,40,34,24)
	gear_info=label(board,"",8,105,330,85);soul_info=label(board,"",8,190,326,72,13)
	inlay=art.action(board,"镶嵌",request.bind("inlay"));native_pos(inlay,"1930-5631")
	extract=art.action(board,"摘除",request.bind("extract"));native_pos(extract,"1930-5632")
	var fusion=pane("融合升级","DragonAnima_DragonUpdateBG")
	first_pic=icon(fusion,"1931-5633");second_pic=icon(fusion,"1931-5634");result_pic=icon(fusion,"1931-5636")
	label(fusion,"→",143,65,45,37,26);label(fusion,"原候选",193,129,110,25)
	fusion_info=label(fusion,"",8,185,326,78,13)
	fuse=art.action(fusion,"升级",request.bind("fuse"));native_pos(fuse,"1931-5637")
	var clear=art.action(fusion,"取消",func():system.cancel();token=0;status.text="取消；散龙魂及银两未变化。";refresh());native_pos(clear,"1931-5638")
	status=art.txt(content,"",15);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var buttons=HBoxContainer.new();content.add_child(buttons);confirm=art.action(buttons,"确认",accept);cancel=art.action(buttons,"取消确认",func():system.cancel();token=0;status.text="取消；原装备及道具未变。";refresh())
	art.txt(content,"原一龙魂位，普通孔另立。12+镶嵌原自动绑定，摘除后单颗原3/5/7日保护（新摘除可调），其间可再镶嵌、不可融合/交易/丢弃；到期可刷新。13阶及以上融合原100%至下一阶。五维原值生效，战力只记录；原图缺件显示文字。",13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func pick_gear(i:int):
	chosen=ids[i] if i>=0 and i<ids.size() else "";token=0;system.cancel();refresh()
func pick_rank(i:int):
	rank=int(rank_pick.get_item_metadata(i)) if i>=0 and i<rank_pick.item_count else 1;token=0;system.cancel();refresh()
func refresh():
	gear_pick.clear();ids=[""];gear_pick.add_item("选实际装备")
	for id in profile.get("inventory",{}):
		var r=system.item(id)
		if r.is_empty():continue
		var mark=State.record(profile,id)
		ids.append(id);gear_pick.add_item(str(r.name)+" · "+("%d阶龙魂"%mark.dragon.rank if mark.has("dragon") else "无龙魂"))
	gear_pick.select(maxi(0,ids.find(chosen)))
	rank_pick.clear();var a=State.inspect(profile)
	for n in range(1,19):
		var x=system.source.rows.get(n,{})
		var locked=Smith.protected_count(a,n,Smith.now())
		rank_pick.add_item("%d阶原龙魂 · 散物%d件%s"%[n,Smith.count(a,n)," · 保护"+str(locked)+"件" if locked>0 else ""]);rank_pick.set_item_metadata(n-1,n)
	rank_pick.select(clampi(rank-1,0,17))
	wallet.text="本机银两余额：%d　散%d阶龙魂实际数量 %d｜%s"%[profile.get("gold",0),rank,Smith.count(a,rank),Smith.protection_text(a,rank,Smith.now())]
	var src=system.source.record(rank);var d=State.record(profile,chosen).get("dragon",{})
	var icon_id=Source.id(rank)
	gear_pic.texture=art.icon(chosen) if chosen!="" else null;soul_pic.texture=art.icon(icon_id);first_pic.texture=soul_pic.texture;second_pic.texture=soul_pic.texture
	result_pic.texture=null
	var gi=system.preview(profile,"inlay",rank,chosen);var ex=system.preview(profile,"extract",rank,chosen);var fu=system.preview(profile,"fuse",rank);var bu=system.preview(profile,"buy",rank)
	gear_info.text=("现镶嵌%d阶｜%s"%( [d.rank,Smith.stat_text(d)] ) if not d.is_empty() else "当前无独立龙魂。")+("\n原装备图缺件" if chosen!="" and gear_pic.texture==null else "")
	soul_info.text=Smith.stat_text(src)+("\n原石图缺件 · "+icon_id if soul_pic.texture==null else "")+"\n"+("可镶嵌；高阶将自动绑定。" if gi.ok and rank>=12 else ("可镶嵌；其余属性不变。" if gi.ok else gi.message))
	fusion_info.text=fu.message
	buy.disabled=not bu.ok or token!=0;inlay.disabled=not gi.ok or token!=0;extract.disabled=not ex.ok or token!=0;fuse.disabled=not fu.ok or token!=0;confirm.visible=token>0;cancel.visible=token>0
func request(op:String):
	var q=system.quote(profile,op,rank,chosen if op in ["inlay","extract"] else "");token=int(q.get("token",0));status.text=q.message;refresh()
func accept():
	var q=system.commit(profile,token,persist_profile);token=0;status.text=q.message;refresh()
	if q.get("outcome",{}).get("success",false):result_pic.texture=art.icon(Source.id(int(q.outcome.rank)))
