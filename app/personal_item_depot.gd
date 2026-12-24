extends Window
## Read the client's original depot skin if present. No bundled screenshot, no VIP or shared pet inventory.
const Depot=preload("res://game/personal_item_depot.gd")
const Interaction=preload("res://app/interaction_policy.gd")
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
	reset_expand();system.cancel();herbs.cancel();food.cancel();ticket=0;selected="";picked={}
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
var picked:Dictionary={}
var ticket=0
var draw_generation=0
var bg_loaded=false
class BagButton extends "res://app/source_slot_button.gd":
	var item_id=""
	var context
	func _get_drag_data(_position):
		if disabled or context==null or not context.bag_current(binding_snapshot()):return null
		var preview=Label.new();preview.text=text;set_drag_preview(preview)
		return {"item":item_id,"window":context.get_instance_id(),"binding":binding_snapshot()}
class CellButton extends "res://app/source_slot_button.gd":
	var context
	var cell=0
	var down_binding={}
	func _can_drop_data(_position,data)->bool:
		return not disabled and context!=null and context.drop_allowed(cell,binding_snapshot(),data)
	func _drop_data(_position,data):
		if _can_drop_data(_position,data):context.drop_to(cell,binding_snapshot(),data)
	func record_down():down_binding=binding_snapshot()
	func invoke_left():
		# A delayed release from a prior page/slot must not move its replacement.
		var current=binding_snapshot();var previous=down_binding;down_binding={}
		if not disabled and context!=null and (previous.is_empty() or previous==current):context.cell_clicked_bound(cell,current)
func _exit_tree()->void:
	if is_instance_valid(visuals):visuals.free()
func close_panel()->void:
	reset_expand();system.cancel();herbs.cancel();food.cancel();ticket=0;hide();queue_free()
func setup(profile:Dictionary,root_:String,world,save_cb:Callable)->bool:
	if not is_instance_valid(world) or world.state().get("source")!=root_ or not save_cb.is_valid() or not Depot.onsite(world.state(),world.can_talk_source_quest(false)):return false
	p=profile;host_world=world;write=save_cb
	if not system.open(root_):return false
	system.ensure_native(p)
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
	var help=Button.new();help.text="?";place(help,13,10,28,23);help.pressed.connect(func():hint.text="默认40格；扩容须在此柜台按实际配置和已赚灵石确认。拖背包实物到空格，或先选物品再点格；右键背包物快捷存入一件，右键仓格直接取出一件。普通可逆存取一次，付费扩容仍确认。")
	var exit=Button.new();exit.text="×";place(exit,209,10,28,23);exit.pressed.connect(close_panel)
	var gold_=Label.new();gold_.text="随身银两  "+str(int(p.get("gold",0)));place(gold_,23,44,201,20)
	var prior=p.get("beginner_depot_3807",{});var bank_=Label.new();bank_.text="仓内银两  "+(str(int(prior.get("silver",0))) if prior is Dictionary and Depot.Add.number(prior.get("silver",0),0,2147483647) else "未核");place(bank_,23,68,201,20)
	for v in [["取钱",67,91,34],["存钱",147,91,34],["常规",23,114,55],["烹饪",80,114,55],["草药",136,115,55]]:
		var b=Button.new();b.text=v[0];b.disabled=true;b.add_theme_font_size_override("font_size",12);b.tooltip_text=("银库仍走既有新手走访窗口。" if v[0] in ["取钱","存钱"] else "常规物仓已开；专属分类未接。");place(b,v[1],v[2],v[3],21)
		if v[0] in ["常规","烹饪","草药"]:
			var mode={"常规":"regular","烹饪":"food","草药":"herb"}[v[0]];tab_buttons[mode]=b;b.disabled=false;b.tooltip_text={"regular":"寄存普通装备","food":"寄存烹饪材料物品","herb":"寄存草药"}[mode];b.pressed.connect(switch_tab.bind(mode))
	for i in 20:
		var b=CellButton.new();b.cell=i;b.context=self;b.expand_icon=true;b.add_theme_font_size_override("font_size",11);place(b,21+(i%5)*42,145+int(i/5)*43,38,36);b.button_down.connect(b.record_down);b.pressed.connect(b.invoke_left);shelf.append(b)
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
func site_context()->bool:
	return is_instance_valid(host_world) and not host_world.is_queued_for_deletion() and host_world.state().get("source")==system.root and terrain.phase=="ready" and Depot.onsite(host_world.state(),host_world.can_talk_source_quest(false))
func live()->bool:return site_context() and terrain.unchanged()
func flip(to:int)->void:
	page=clampi(to,0,last_page());clear_action()
func clear_action()->void:
	reset_expand();active().cancel();ticket=0;selected="";picked={};rebuild()
func rebuild()->void:
	if not is_instance_valid(group):return
	draw_generation+=1
	for child in item_list.get_children():item_list.remove_child(child);child.queue_free()
	var view=active();var st=view.state(p);var records=st.get("slots",{})
	catalog_title.text="人物背包　·　"+{"regular":"已核装备","food":"可作原菜谱投入的食材","herb":"原草药（按原ID逐份存取）"}[tab]
	for mode in tab_buttons:tab_buttons[mode].disabled=(mode==tab)
	var n_regular=Depot.state(p).get("slots",{}).size();var n_herb=Depot.Tabs.herbs(p).get("slots",{}).size()
	var n_food=Depot.Tabs.foods(p).get("slots",{}).size();var can=live() and not st.is_empty();group.text="%d/%d　%d/%d"%[n_regular+n_herb+n_food,Depot.Expand.cap(p),page+1,last_page()+1];more.disabled=not can;group.tooltip_text="本机保守合计：常规%d格，草药%d格，烹饪%d格；未推定每类各40格。"%[n_regular,n_herb,n_food];left_arrow.disabled=page==0;right_arrow.disabled=page>=last_page()
	for i in 20:
		var n=page*20+i+1;var row=records.get(str(n),{});var b=shelf[i];b.disabled=not can or n>Depot.Expand.cap(p);b.icon=null
		b.text=str(n)
		if n>Depot.Expand.cap(p):
			b.text="";b.bind_slot({"title":"未开启仓格","rows":[{"label":"格位","value":n}],"reason":"需实际付费扩容后才可存。"},cell_binding(i),right_take)
			continue
		if row.is_empty():
			b.bind_slot({"title":"空仓格","rows":[{"label":"格位","value":n}],"description":"选择背包实物后点格，或拖入；不改变其品质、不付费。"},cell_binding(i),right_take)
			continue
		var id=str(row.id);b.icon=visuals.icon(id);b.text=("" if b.icon!=null else str(n)+"·件")
		if tab!="regular":b.text=str(int(row.n))
		b.bind_slot(detail(id,n,row,false,b.icon),cell_binding(i),right_take)
	for id in view.options(p):
		var b=BagButton.new();b.context=self;b.item_id=id;b.text="%s　×%d　[%s]"%[view.names[id],int(p.inventory[id]),id];b.icon=visuals.icon(id);b.expand_icon=true;b.disabled=not can;b.custom_minimum_size.y=32;item_list.add_child(b)
		var binding=bag_binding(id);binding["draw"]=draw_generation
		b.bind_slot(detail(id,0,{},true,b.icon),binding,right_store)
		b.pressed.connect(choose_bound.bind(binding))
	approve.text="确认支付扩容" if expanding else "确认转移";approve.visible=ticket!=0;approve.disabled=ticket==0
	abort.visible=ticket!=0 or selected!="";abort.disabled=not abort.visible
	if not can:hint.text=terrain.why if terrain.phase=="failed" else ("原地表正在逐块核验…" if terrain.phase=="checking" else "实际NPC、图域、人物或仓位记录不符，不可存取。")
	elif tab=="food":hint.text="右键背包食材存入1份，右键仓格取出1份；优先同原ID可叠格。加工料一格一份；成菜不寄存。"
	elif tab=="herb":hint.text="右键背包草药存入1份；右键仓格取出1份。或选草药点空格／同原ID未满格；不混同名不同品级。"
	else:hint.text="右键背包快速存入一件，右键仓格取回；可选物点格或拖入。"+("" if bg_loaded else " 本机缺原仓库底图，按原GUI坐标显示。")+system.wear_notice
# Drag eligibility and already-cached display bindings do not re-scan the
# terrain every mouse motion. The actual stage/quote/commit still calls live.
func action_context()->bool:return visible and not is_queued_for_deletion() and write.is_valid() and site_context()
func action_live()->bool:return action_context() and terrain.unchanged()
func bag_binding(id:String)->Dictionary:
	var view=active();var st=view.state(p);var qty=p.get("inventory",{}).get(id,0)
	var mark=Depot.Add.record(p,id).duplicate(true) if tab=="regular" else {}
	return {"window":get_instance_id(),"tab":tab,"rev":st.get("rev",-1),"id":id,"qty":qty,"mark":mark,"owner":Depot.owner(p)}
func bag_current(raw:Dictionary,draw_check:bool=true)->bool:
	if not action_context() or raw.is_empty() or (draw_check and raw.get("draw",-1)!=draw_generation):return false
	var key=raw.duplicate(true);key.erase("draw")
	return key==bag_binding(str(key.get("id",""))) and str(key.get("id","")) in active().options(p)
func cell_binding(i:int)->Dictionary:
	var idx=page*20+i+1;var st=active().state(p)
	return {"window":get_instance_id(),"tab":tab,"page":page,"slot":idx,"rev":st.get("rev",-1),"row":st.get("slots",{}).get(str(idx),{}).duplicate(true),"draw":draw_generation,"owner":Depot.owner(p)}
func cell_current(i:int,b:Dictionary)->bool:return action_context() and i>=0 and i<20 and b==cell_binding(i) and int(b.slot)<=Depot.Expand.cap(p)
func detail(id:String,idx:int,row:Dictionary,bag:bool,icon)->Dictionary:
	var m=Depot.Add.record(p,id) if bag and tab=="regular" else row.get("mark",{})
	var fields=[{"label":"原物品ID","value":id},{"label":"位置","value":"人物背包" if bag else "第%d仓格"%idx},{"label":"当前数量","value":int(p.inventory.get(id,0)) if bag else (1 if tab=="regular" else int(row.get("n",0)))}]
	var why=""
	if tab=="regular":
		if m.is_empty():fields.append({"label":"个体编号","value":"普通未登记件，真实存入时分配UID","tone":"muted"})
		else:
			fields.append({"label":"个体UID","value":m.get("uid","未核")});fields.append({"label":"追加","value":"+%s"%m.get("rank",0)})
		fields.append({"label":"已记录磨损/原耐久","value":"%s / %s"%[m.get("wear",0),system.max_wear.get(id,"未核")]})
		if bag and Depot.is_worn(p,id):why="该ID正在佩戴／预留，先主动卸下。"
		elif not m.is_empty() and not Depot.plain_mark(m):
			if m.has("binding") or m.has("seal") or m.has("soul_offer"):why="绑定、封印或待选择附灵件不可转移。"
			elif system.native==null or not system.native.rows.has(id):why="增强原来源尚未核，保留原实体。"
		if system.native!=null and system.native.rows.has(id):
			var fact=system.native.rows[id]
			fields.append({"label":"需求等级/品质","value":"Lv.%s / %s"%[fact.get("usRequiredLevel",fact.get("level","")),fact.get("quality_rank","")]})
			fields.append({"label":"原属性","value":system.native.proof.statline(id)})
		if m.has("socket"):fields.append({"label":"已开孔/宝石","value":"%s / %s"%[m.socket.get("holes",0),"、".join(PackedStringArray(Depot.Add.socket_gems(m)))]})
		var special=PackedStringArray()
		for k in ["refine","soul","nimbus","dragon","advanced_add"]:
			if m.has(k):special.append({"refine":"精炼","soul":"附灵","nimbus":"灵气","dragon":"龙魂","advanced_add":"高级追加"}[k])
		if not special.is_empty():fields.append({"label":"保留独立原记录","value":"、".join(special)})
	else:fields.append({"label":"原单格上限","value":Depot.Tabs.limit(id)})
	if Depot.blocked(p):why="人物存在异常锁定／绑定记录，暂不移动。"
	return {"title":str(active().names.get(id,id)),"icon":icon,"subtitle":{"regular":"人物普通装备","food":"烹饪材料","herb":"原草药"}[tab],"rows":fields,"description":"真实存取保留物品身份，一次仅移动一件／一单位；无银两消耗。","reason":why,"right_hint":"右键快捷存入1件（同ID可叠格优先）" if bag else "右键取回1件（不改变个体UID）"}
func choose_bound(b:Dictionary):
	if not bag_current(b):hint.text="选择已变化，请重新选实际背包物。";return
	choose(str(b.id))
func choose(id:String)->void:
	if not action_live() or id not in active().options(p):return
	reset_expand();active().cancel();ticket=0;selected=id;picked=bag_binding(id);rebuild();hint.text="已选 "+active().names[id]+("，点空格或相同原ID的未满格直接存1份。" if tab!="regular" else "，点空格直接存1件。")
func cell_clicked_bound(i:int,b:Dictionary):
	if cell_current(i,b):cell_clicked(i)
func cell_clicked(i:int)->void:
	if not cell_current(i,cell_binding(i)):return
	var n=page*20+i+1;var row=active().state(p).get("slots",{}).get(str(n),{})
	if selected!="":
		if not bag_current(picked,false):clear_action();hint.text="所选背包实物已变化，请重新选。";return
		if row.is_empty() or (tab!="regular" and row.get("id")==selected and int(row.get("n",0))<Depot.Tabs.limit(selected)):stage("deposit",selected,n)
		else:hint.text="该格已占或不可叠；请点空格／同ID可叠格；右键该格取出。"
	elif not row.is_empty():stage("withdraw",row.id,n)
func drop_allowed(i:int,cell_snap:Dictionary,data)->bool:
	if not cell_current(i,cell_snap) or not data is Dictionary or data.get("window")!=get_instance_id() or not data.get("binding") is Dictionary or data.get("item")!=data.binding.get("id") or not bag_current(data.binding):return false
	var row=cell_snap.row
	return row.is_empty() or (tab!="regular" and row.id==data.item and int(row.n)<Depot.Tabs.limit(row.id))
func drop_to(i:int,cell_snap:Dictionary,data):
	if drop_allowed(i,cell_snap,data):stage("deposit",str(data.item),int(cell_snap.slot))
func right_store(b:Dictionary):
	if not bag_current(b):hint.text="旧背包槽已变化；不移动实物。";return
	var id=str(b.id);var slots=active().state(p).get("slots",{});var cap=Depot.Expand.cap(p);var dest=0
	# Same original material ID first, ascending original slot; no merged
	# names, no repeated quotes selecting a different item on errors.
	if tab!="regular":
		for i in range(1,cap+1):
			var row=slots.get(str(i),{})
			if row.get("id")==id and int(row.get("n",0))<Depot.Tabs.limit(id):dest=i;break
	if dest==0:
		for i in range(1,cap+1):
			if not slots.has(str(i)):dest=i;break
	if dest==0:hint.text="没有可用仓格；未移动。";return
	# Show the exact chosen page on success, but quote before moving the view.
	stage("deposit",id,dest,true)
func right_take(b:Dictionary):
	var idx=int(b.get("slot",0));var local=idx-page*20-1
	if not cell_current(local,b) or b.row.is_empty():return
	stage("withdraw",str(b.row.id),idx)
func stage(op:String,id:String,n:int,show_dest:bool=false)->void:
	if not action_live():return
	reset_expand();active().cancel();ticket=0
	var q=active().quote(p,op,id,n,live)
	if not q.ok:rebuild();hint.text=q.message;return
	ticket=int(q.get("token",0))
	var policy=Interaction.review("none",0,["ordinary_transfer"])
	if policy.confirm:
		if show_dest:page=int((n-1)/20)
		rebuild();hint.text=q.message+" "+policy.reason;return
	var r=active().commit(p,ticket,live,write);ticket=0;selected="";picked={}
	if r.ok and show_dest:page=clampi(int((n-1)/20),0,last_page())
	rebuild();hint.text=r.message
func confirm_action()->void:
	# Only paid expansion and an explicitly opted-in ordinary confirmation
	# remain staged. Hidden/obsolete clicks cannot execute another transfer.
	if ticket==0 or not action_live():return
	var res=expansion.commit(p,ticket,live,write) if expanding else active().commit(p,ticket,live,write)
	reset_expand();ticket=0;selected="";picked={};rebuild();hint.text=res.message

func request_expansion()->void:
	active().cancel();reset_expand();selected="";picked={};ticket=0
	var q=expansion.stage(p,live);expanding=q.ok;ticket=int(q.get("token",0));rebuild();hint.text=q.message
