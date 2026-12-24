extends Window
## Read the client's original depot skin if present. No bundled screenshot, no VIP or shared pet inventory.
const Depot=preload("res://game/personal_item_depot.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
var system=Depot.new()
var herbs=preload("res://game/personal_herb_depot.gd").new()
var food=preload("res://game/personal_herb_depot.gd").new()
var tab="regular"
var expansion=Depot.Expand.new()
var expanding=false
var more:Button
func reset_expand():expansion.cancel();expanding=false
func last_page()->int:return maxi(1,ceili(Depot.Expand.cap(p)/20.0)-1)
var catalog_title:Label
var tab_buttons={}
func active():return food if tab=="food" else (herbs if tab=="herb" else system)
func switch_tab(to:String):
	reset_expand();system.cancel();herbs.cancel();food.cancel();ticket=0;selected=""
	if to=="herb" and not herbs.open(system):
		rebuild();hint.text="草药仓不可用："+herbs.info;return
	if to=="food":
		food.mode="food"
		if not food.open(system):rebuild();hint.text="烹饪仓不可用："+food.info;return
	if to not in ["regular","herb","food"]:return
	tab=to;page=0;rebuild()
var terrain=Terrain.new()
var visuals=preload("res://app/jewelry_shop_page.gd").new()
var host_world
var p:Dictionary
var write:Callable
var content:HBoxContainer
var left:Control
var shelf=[]
var item_list:VBoxContainer
var left_arrow:Button
var right_arrow:Button
var group:Label
var hint:Label
var approve:Button
var abort:Button
var page=0
var selected=""
var ticket=0
var bg_loaded=false
class BagButton extends Button:
	var item_id=""
	var context
	func _get_drag_data(_position):
		if disabled or context==null or not context.live():return null
		var preview=Label.new();preview.text=text;set_drag_preview(preview)
		return {"item":item_id,"window":context.get_instance_id()}
class CellButton extends Button:
	var context
	var cell=0
	func _can_drop_data(_position,data)->bool:
		if disabled or context==null or not data is Dictionary or data.get("window")!=context.get_instance_id() or not context.live():return false
		var row=context.active().state(context.p).get("slots",{}).get(str(context.page*20+cell+1),{})
		return context.active().names.has(data.get("item")) and (row.is_empty() or (context.tab!="regular" and row.id==data.item and int(row.n)<Depot.Tabs.limit(row.id)))
	func _drop_data(_position,data):
		context.stage("deposit",data.item,context.page*20+cell+1)
func _exit_tree()->void:
	if is_instance_valid(visuals):visuals.free()
func close_panel()->void:
	reset_expand();system.cancel();herbs.cancel();food.cancel();ticket=0;hide();queue_free()
func setup(profile:Dictionary,root_:String,world,save_cb:Callable)->bool:
	if not is_instance_valid(world) or world.state().get("source")!=root_ or not save_cb.is_valid() or not Depot.onsite(world.state(),world.can_talk_source_quest(false)):return false
	p=profile;host_world=world;write=save_cb
	if not system.open(root_):return false
	expansion.d=system
	name="PersonalItemDepot";title="秦老板 · 个人物品仓库";transient=true;exclusive=true;size=Vector2i(710,408);min_size=Vector2i(690,402)
	content=HBoxContainer.new();add_child(content);content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);content.add_theme_constant_override("separation",10)
	left=Control.new();left.custom_minimum_size=Vector2(250,371);content.add_child(left)
	var texture
	if system.art.get("bg_present",false):texture=system.source.texture(system.source.locate(system.art.bg_path))
	if texture!=null:
		var pic=TextureRect.new();pic.texture=texture;pic.mouse_filter=Control.MOUSE_FILTER_IGNORE;pic.size=texture.get_size();left.add_child(pic);left.clip_contents=true;bg_loaded=true
	else:
		var base=ColorRect.new();base.color=Color("#604936");base.size=Vector2(250,371);base.mouse_filter=Control.MOUSE_FILTER_IGNORE;left.add_child(base)
	var title_=Label.new();title_.text="个人物仓";place(title_,74,10,115,24)
	var help=Button.new();help.text="?";place(help,13,10,28,23);help.pressed.connect(func():hint.text="默认40格；扩容须在此柜台按实际配置和已赚灵石确认。拖背包实物到空格，或先选物品再点空格。点已占仓位可取回。存取需确认。")
	var exit=Button.new();exit.text="×";place(exit,209,10,28,23);exit.pressed.connect(close_panel)
	var gold_=Label.new();gold_.text="随身银两  "+str(int(p.get("gold",0)));place(gold_,23,44,201,20)
	var prior=p.get("beginner_depot_3807",{});var bank_=Label.new();bank_.text="仓内银两  "+(str(int(prior.get("silver",0))) if prior is Dictionary and Depot.Add.number(prior.get("silver",0),0,2147483647) else "未核");place(bank_,23,68,201,20)
	for v in [["取钱",67,91,34],["存钱",147,91,34],["常规",23,114,55],["烹饪",80,114,55],["草药",136,115,55]]:
		var b=Button.new();b.text=v[0];b.disabled=true;b.add_theme_font_size_override("font_size",12);b.tooltip_text=("银库仍走既有新手走访窗口。" if v[0] in ["取钱","存钱"] else "常规物仓已开；专属分类未接。");place(b,v[1],v[2],v[3],21)
		if v[0] in ["常规","烹饪","草药"]:
			var mode={"常规":"regular","烹饪":"food","草药":"herb"}[v[0]];tab_buttons[mode]=b;b.disabled=false;b.tooltip_text={"regular":"寄存普通装备","food":"寄存烹饪材料物品","herb":"寄存草药"}[mode];b.pressed.connect(switch_tab.bind(mode))
	for i in 20:
		var b=CellButton.new();b.cell=i;b.context=self;b.expand_icon=true;b.add_theme_font_size_override("font_size",11);place(b,21+(i%5)*42,145+int(i/5)*43,38,36);b.pressed.connect(cell_clicked.bind(i));shelf.append(b)
	group=Label.new();place(group,23,320,77,26);more=Button.new();more.text="+";more.name="DepotExpand";more.tooltip_text="原扩容：每次10格，最多90；默认只查看。";place(more,100,323,25,23);more.pressed.connect(request_expansion);left_arrow=Button.new();left_arrow.text="‹";right_arrow=Button.new();right_arrow.text="›";place(left_arrow,147,320,28,24);place(right_arrow,201,320,28,24)
	left_arrow.pressed.connect(func():flip(page-1));right_arrow.pressed.connect(func():flip(page+1))
	var right=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_child(right)
	catalog_title=Label.new();right.add_child(catalog_title)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;right.add_child(scroll);item_list=VBoxContainer.new();scroll.add_child(item_list);item_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hint=Label.new();hint.custom_minimum_size=Vector2(395,72);hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(hint)
	var actions=HBoxContainer.new();right.add_child(actions);approve=Button.new();approve.text="确认转移";actions.add_child(approve);approve.pressed.connect(confirm_action);abort=Button.new();abort.text="取消";actions.add_child(abort);abort.pressed.connect(clear_action)
	visuals.resolver.root_path=root_;visuals.item_text=visuals._file(["ani","ItemMinIcon.Ani"],8388608,true)
	close_requested.connect(close_panel);terrain.begin(world._s,"centercity03");rebuild();popup_centered();set_process(true)
	return true
func place(c:Control,x:int,y:int,w:int,h:int)->void:
	left.add_child(c);c.position=Vector2(x,y);c.size=Vector2(w,h)
func _process(_delta:float)->void:
	if terrain.phase=="checking":terrain.step(6,3000);if terrain.phase!="checking":rebuild()
func live()->bool:
	return is_instance_valid(host_world) and not host_world.is_queued_for_deletion() and host_world.state().get("source")==system.root and terrain.phase=="ready" and terrain.unchanged() and Depot.onsite(host_world.state(),host_world.can_talk_source_quest(false))
func flip(to:int)->void:
	page=clampi(to,0,last_page());clear_action()
func clear_action()->void:
	reset_expand();active().cancel();ticket=0;selected="";rebuild()
func rebuild()->void:
	if not is_instance_valid(group):return
	for child in item_list.get_children():item_list.remove_child(child);child.queue_free()
	var view=active();var st=view.state(p);var records=st.get("slots",{})
	catalog_title.text="人物背包　·　"+{"regular":"已核普通装备","food":"可作原菜谱投入的食材","herb":"原草药（按原ID逐份存取）"}[tab]
	for mode in tab_buttons:tab_buttons[mode].disabled=(mode==tab)
	var n_regular=Depot.state(p).get("slots",{}).size();var n_herb=Depot.Tabs.herbs(p).get("slots",{}).size()
	var n_food=Depot.Tabs.foods(p).get("slots",{}).size();var can=live() and not st.is_empty();group.text="%d/%d　%d/%d"%[n_regular+n_herb+n_food,Depot.Expand.cap(p),page+1,last_page()+1];more.disabled=not can;group.tooltip_text="本机保守合计：常规%d格，草药%d格，烹饪%d格；未推定每类各40格。"%[n_regular,n_herb,n_food];left_arrow.disabled=page==0;right_arrow.disabled=page>=last_page()
	for i in 20:
		var n=page*20+i+1;var row=records.get(str(n),{});var b=shelf[i];b.disabled=not can or n>Depot.Expand.cap(p);b.icon=null
		b.text=str(n);b.tooltip_text="第%d格 · 空"%n
		if n>Depot.Expand.cap(p):b.text="";b.tooltip_text="未开启";continue
		if not row.is_empty():
			var id=str(row.id);b.icon=visuals.icon(id);b.text=("" if b.icon!=null else str(n)+"·件")
			if tab!="regular":b.text=str(int(row.n));b.tooltip_text="%s · 原ID %s ×%d/%d"%[view.names.get(id,id),id,int(row.n),Depot.Tabs.limit(id)]
			else:b.tooltip_text="%s · UID %d · 磨损 %d"%[view.names.get(id,id),int(row.mark.uid),int(row.mark.wear)]
	for id in view.options(p):
		var b=BagButton.new();b.context=self;b.item_id=id;b.text="%s　×%d　[%s]"%[view.names[id],int(p.inventory[id]),id];b.icon=visuals.icon(id);b.expand_icon=true;b.disabled=not can;b.custom_minimum_size.y=32;item_list.add_child(b);b.pressed.connect(choose.bind(id))
	approve.text="确认支付扩容" if expanding else "确认转移";approve.disabled=ticket==0;abort.disabled=ticket==0 and selected==""
	if not can:hint.text=terrain.why if terrain.phase=="failed" else ("原地表正在逐块核验…" if terrain.phase=="checking" else "实际NPC、图域、人物或仓位记录不符，不可存取。")
	elif tab=="food":hint.text="只收原菜谱用到的食材。面粉等加工料一格一份；开火先取背包、再取烹饪仓，只补购缺口。成菜不寄存在此。"
	elif tab=="herb":hint.text="选择原草药后点仓格，每次存一份；不选时点击已存格取一份。同原ID最多99份，不混同名不同品级。原扩容价未核；默认只读。"
	else:hint.text="请选择实物再点空格，或拖进仓位；取回点仓内物。原扩容价未核；默认只读。"+("" if bg_loaded else " 本机缺原仓库底图；按原GUI坐标显示。")+system.wear_notice
func choose(id:String)->void:
	reset_expand();active().cancel();ticket=0;selected=id;rebuild();hint.text="已选 "+active().names[id]+("，请点空格或相同原ID的未满仓格。" if tab!="regular" else "，请点一个空格。")
func cell_clicked(i:int)->void:
	var n=page*20+i+1;var row=active().state(p).get("slots",{}).get(str(n),{})
	if tab!="regular" and selected!="":stage("deposit",selected,n)
	elif not row.is_empty():stage("withdraw",row.id,n)
	elif selected!="":stage("deposit",selected,n)
func stage(op:String,id:String,n:int)->void:
	reset_expand();var q=active().quote(p,op,id,n,live);ticket=int(q.get("token",0));rebuild();hint.text=q.message+(" 点击确认才会写存档。" if q.ok else "")
func confirm_action()->void:
	var res=expansion.commit(p,ticket,live,write) if expanding else active().commit(p,ticket,live,write);reset_expand();ticket=0;selected="";rebuild();hint.text=res.message

func request_expansion()->void:
	active().cancel();reset_expand();selected="";ticket=0
	var q=expansion.stage(p,live);expanding=q.ok;ticket=int(q.get("token",0));rebuild();hint.text=q.message
