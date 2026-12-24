extends Control
## 5670 GUI group 512: native mall DDS, 3×5 card rack, categories and paging.
signal back_requested
signal bought(id:String)
const Model=preload("res://game/local_spirit_shop.gd")
const Art=preload("res://app/breeder_art.gd")
const Slot=preload("res://app/source_slot_button.gd")
const Interaction=preload("res://app/interaction_policy.gd")
var rack_revision=0
var model=Model.new()
var p:Dictionary
var writer:Callable
var source=""
var sheet=Control.new()
var tabs=Control.new()
var cards=Control.new()
var modal:PanelContainer
var balance_label:Label
var status_label:Label
var page_label:Label
var previous:Button
var next:Button
var group="live"
var sub=""
var page=0
var token=0
var last_bought=""
var listed=[]
var icon_map={}
var native_background=false
func bounds(n:Control,x:float,y:float,w:float,h:float)->void:
	n.position=Vector2(x,y);n.size=Vector2(w,h)
func text_to(parent:Control,txt:String,x:int,y:int,w:int,h:int,fs:int=13,col:Color=Color("#713724"))->Label:
	var n=Label.new();n.text=txt;n.add_theme_font_size_override("font_size",fs);n.add_theme_color_override("font_color",col);n.mouse_filter=MOUSE_FILTER_IGNORE;n.clip_text=true;parent.add_child(n);bounds(n,x,y,w,h);return n
func button_to(parent:Control,txt:String,x:int,y:int,w:int,h:int,cb:Callable)->Button:
	var n=Button.new();n.text=txt;n.focus_mode=FOCUS_NONE;n.add_theme_font_size_override("font_size",12);n.pressed.connect(cb);parent.add_child(n);bounds(n,x,y,w,h);return n
func pic(parent:Control,tex:Texture2D,x:int,y:int,w:int,h:int)->TextureRect:
	var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=MOUSE_FILTER_IGNORE;parent.add_child(n);bounds(n,x,y,w,h);return n
func layout()->void:
	var k=minf(1.,minf((size.x-12)/711.,(size.y-12)/580.))
	sheet.scale=Vector2.ONE*maxf(.45,k);sheet.position=(size-Vector2(711,580)*sheet.scale)*.5
func original_control(parent:Control,section:String,caption:String,x:int,y:int,w:int,h:int,cb:Callable)->BaseButton:
	var paths=Art.declared(source,section)
	var first=str(paths.get(0,""))
	var b=Art.control(source,section,first.trim_suffix("normal.dds"),caption) if first.begins_with("data/interface/") and first.ends_with("normal.dds") else Button.new()
	if b is Button:b.text=caption;b.add_theme_font_size_override("font_size",12)
	b.focus_mode=FOCUS_NONE;b.pressed.connect(cb);parent.add_child(b);bounds(b,x,y,w,h);return b
func setup(profile:Dictionary,root:String,book,commit:Callable,births=null)->void:
	model.crystal_births=births
	p=profile;source=root;writer=commit;name="SpiritShop";size_flags_vertical=SIZE_EXPAND_FILL;size_flags_horizontal=SIZE_EXPAND_FILL;add_child(sheet);sheet.size=Vector2(711,580)
	model.prepare(root,true,book)
	icon_map=model.reader._ani("ani/ItemMinIcon.Ani")
	var img=model.reader.decode_image(model.reader.locate("data/interface/shop/emoneyshopbg.dds"))
	var skin=model.reader._ani("ani/Control.Ani").get("shop_emoneyshopbg","")
	if img!=null and skin=="data/interface/shop/emoneyshopbg.dds":
		var area=img.get_used_rect()
		if area.size.x>=690 and area.size.y>=560:
			pic(sheet,ImageTexture.create_from_image(img.get_region(area)),3,0,704,578);native_background=true
	if not native_background:
		var bg=ColorRect.new();bg.color=Color("#efbd93");sheet.add_child(bg);bounds(bg,5,5,701,570);bg.mouse_filter=MOUSE_FILTER_IGNORE
		text_to(sheet,"灵石商店（原皮缺失）",255,15,270,32,20)
	var close=original_control(sheet,"Public_Close1Btn","关闭",656,22,33,33,func():model.cancel();back_requested.emit());close.name="CloseSpiritMall"
	text_to(sheet,"本机游戏所得 · 不充值、不购买真实货币",57,547,335,22,13)
	balance_label=text_to(sheet,"",402,543,127,26,14,Color("#7a1e30"))
	text_to(sheet,"赠  不启用",548,543,110,25,12,Color("#815c48"))
	status_label=text_to(sheet,"",62,522,585,18,12)
	page_label=text_to(sheet,"",340,497,42,20,13);page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	previous=button_to(sheet,"‹",318,495,23,22,func():turn(-1))
	next=button_to(sheet,"›",382,495,23,22,func():turn(1))
	for j in [["100","推荐"],["300","幻兽"],["400","道具"],["500","装备"],["200","时装"]].size():
		var q=[["100","推荐"],["300","幻兽"],["400","道具"],["500","装备"],["200","时装"]][j]
		var sec=str(model.categories.get(q[0],{}).get("control",""))
		var b=original_control(sheet,sec,q[1],50+79*j,47,84,25,choose_group.bind(q[0]));b.name="SpiritCategory"+q[0]
	button_to(sheet,"本机可购",445,47,84,25,choose_group.bind("live")).name="SpiritLive"
	button_to(sheet,"全部原货目",528,47,125,25,choose_group.bind("all")).name="SpiritAll"
	sheet.add_child(tabs);sheet.add_child(cards)
	resized.connect(layout);choose_group("live");layout()
func choose_group(id:String)->void:
	model.cancel();dismiss();group=id;sub="";page=0
	for c in tabs.get_children():tabs.remove_child(c);c.queue_free()
	if group not in ["all","live"]:
		var j=1
		button_to(tabs,"全部",59,78,76,25,choose_sub.bind(""))
		for k in model.categories:
			if k.length()!=3 or k==group or int(k)/100!=int(group)/100:continue
			var r=model.categories[k];var name_:String=str(r.name).get_slice("_",1)
			if name_.is_empty():name_=str(r.name)
			if j>=8:break
			original_control(tabs,r.control,name_,59+80*j,78,80,25,choose_sub.bind(k));j+=1
	else:text_to(tabs,"已接实物用途可购；其他原货目供查阅。" if group=="live" else "原表分类与灵石价；缺实际用途不出售。",59,79,585,22,14)
	refresh()
func choose_sub(id:String)->void:dismiss();sub=id;page=0;refresh()
func turn(direction:int)->void:dismiss();page=maxi(0,page+direction);refresh()
func item_ids()->Array:
	var a=[]
	if group=="live":
		for id in model.goods:
			if model.goods[id].get("route","")!="":a.append(id)
	elif group=="all":a=model.goods.keys()
	else:
		for k in model.entries:
			if k.length()!=3 or (sub!="" and k!=sub) or (sub=="" and int(k)/100!=int(group)/100):continue
			for id in model.entries[k]:
				if not id in a:a.append(id)
	return a
func refresh()->void:
	rack_revision+=1
	for c in cards.get_children():cards.remove_child(c);c.queue_free()
	var a=Model.ledger(p);balance_label.text="灵石 %s"%str(a.get("balance","待核"))
	var all=item_ids();var pages=maxi(1,ceili(all.size()/15.))
	page=clampi(page,0,pages-1);page_label.text="%d/%d"%[page+1,pages];previous.disabled=page==0;next.disabled=page+1>=pages
	status_label.text=model.why if model.goods.is_empty() else "原商品 %d 种 · 本机可购 %d 种 · 当前%d种"%( [model.goods.size(),count_live(),all.size()] )
	listed=all.slice(page*15,page*15+15)
	if model.goods.is_empty() and not model.why.is_empty():
		var explanation=text_to(cards,"当前目录没有开放：\n"+model.why+"\n请核对资源台或本机参数 local_spirit_shop.local.json；修正后重新进入商城。\n既有余额和存档不会因无效配置自动修改。",78,150,550,220,18,Color("#7a1e30"))
		explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;explanation.clip_text=false
		explanation.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		return
	for i in listed.size():
		var id=str(listed[i]);var r=model.goods[id];var x=60+200*(i%3);var y=114+77*(i/3)
		var img=model.reader.texture(model.reader.locate(str(icon_map.get("item"+id,""))))
		var b=Slot.new();b.name="SpiritItem"+id;b.focus_mode=FOCUS_ALL
		var box=StyleBoxFlat.new();box.bg_color=Color(0,0,0,0);b.add_theme_stylebox_override("normal",box)
		var hover=box.duplicate();hover.bg_color=Color("#fff0cc40");hover.border_color=Color("#ffefb7");hover.set_border_width_all(1);b.add_theme_stylebox_override("hover",hover)
		b.pressed.connect(inspect.bind(id));cards.add_child(b);bounds(b,x-3,y-4,194,70)
		b.bind_slot(shelf_facts(id,img),{"id":id,"revision":rack_revision,"group":group,"sub":sub,"page":page,"index":i},quick_buy)
		if img!=null:pic(b,img,8,3,52,55)
		else:text_to(b,"原图缺",8,12,52,25,12)
		text_to(b,str(r.szName),70,3,118,21,13)
		text_to(b,str(r.price)+" 灵石",70,26,118,18,12,Color("#962e3c"))
		text_to(b,("选择核验" if r.route=="crystal_review" else "可购买") if r.route!="" else "仅查看",70,47,118,18,12,Color("#456631") if r.route!="" else Color("#815c48"))
func count_live()->int:
	var k=0
	for id in model.goods:
		if model.goods[id].get("route","")!="":k+=1
	return k
func dismiss()->void:
	model.cancel();token=0
	if is_instance_valid(modal):modal.hide();modal.queue_free()
	modal=null
func fact(label_:String,value,tone:="normal")->Dictionary:return {"label":label_,"value":str(value),"tone":tone}
func shelf_facts(id:String,img)->Dictionary:
	var r=model.goods[id];var live=str(r.route)!="";var w=Model.ledger(p)
	var hints=str(r.strDesc).left(700)
	var reason=str(r.reason)
	if live and not w.is_empty() and int(w.balance)<int(r.price):reason="普通灵石余额不足。"
	var rows=[fact("原货号",id,"muted"),fact("叠加","不可叠加" if int(r.stack)<=1 else r.stack),fact("原购买价",str(r.price)+" 灵石","good"),fact("当前持有",p.get("inventory",{}).get(id,0))]
	if r.get("route")=="premium_gear":
		var f=r.gear_facts;rows.append(fact("原等级","Lv."+str(f.req)));rows.append(fact("原满耐久",float(f.wear)/10.0))
		var labels={"charm":"佩符","wrist":"护腕","ring":"戒指","ear":"耳坠","robe":"衣服","belt":"腰带","boots":"鞋","right_hand":"主手"}
		rows.append(fact("装备位",labels.get(str(f.slot),str(f.slot))))
		if int(f.school)>0:rows.append(fact("原门派要求",str(f.school)))
		# Quality.statline is a read-only accessor of the already admitted
		# quality rows. It also handles the native ring speed-column variant,
		# armor and later main-hand sources; never query/pay/load on hover.
		var q=model.equipment_book.quality_source if model.equipment_book!=null else null
		var stat=q.statline(id) if q!=null else ""
		if stat!="":rows.append(fact("原属性",stat,"good"))
	if id==Model.State.pack_id(8) and r.get("route")=="addition":hints+="\n打开此包得一枚等级8材料；在装备追加选择它，实际预览后消耗，不直接把装备定级。"
	return {"title":str(r.szName),"icon":img,"rows":rows,"description":hints,"reason":reason,"right_hint":"左键核对 · 右键购买此件（高价、稀有需确认）" if live else "原货目仅查看"}
func alive()->bool:return is_inside_tree() and is_visible_in_tree() and not is_queued_for_deletion() and writer.is_valid()
func purchase_risks(id:String)->Array:
	var r=model.goods.get(id,{});var route=str(r.get("route",""))
	if id==Model.State.pack_id(8) or route in ["crystal_review","heaven_token","purse"]:
		return ["rare_item"]
	return ["ordinary_buy"] if route in ["premium_gear","addition","quality","socket","refine","potion","blessing"] else ["需核原用途"]
func quick_buy(binding:Dictionary)->void:
	if not alive() or binding.get("revision")!=rack_revision or binding.get("group")!=group or binding.get("sub")!=sub or binding.get("page")!=page:return
	var i=int(binding.get("index",-1));var id=str(binding.get("id",""))
	if i<0 or i>=listed.size() or listed[i]!=id:return
	var cell=cards.get_node_or_null("SpiritItem"+id)
	if cell==null or cell.binding_snapshot()!=binding:return
	if token!=0 or (is_instance_valid(modal) and modal.visible):
		status_label.text="请先完成或关闭当前确认；未扣款。";return
	var q=model.quote(p,id)
	if not q.ok:
		status_label.text=q.message;return
	var decision=Interaction.review("spirit",q.price,purchase_risks(id))
	if not decision.get("valid",false):model.cancel();status_label.text=decision.reason;return
	if decision.confirm:
		show_quote(id,q,decision.reason);return
	token=int(q.token);do_buy(id,token)
func inspect(id:String)->void:
	if not alive():return
	if token!=0:
		status_label.text="请先完成或关闭当前确认；未扣款。";return
	dismiss()
	if not model.goods.has(id):return
	show_quote(id,model.quote(p,id))
func show_quote(id:String,q:Dictionary,why:="")->void:
	var r=model.goods.get(id,{})
	if r.is_empty():return
	token=int(q.get("token",0))
	modal=PanelContainer.new();modal.name="SpiritBuyDialog";modal.z_index=20;sheet.add_child(modal)
	var bg=StyleBoxFlat.new();bg.bg_color=Color("#e5b188");bg.border_color=Color("#9b5037");bg.set_border_width_all(3);bg.set_corner_radius_all(8);bg.set_content_margin_all(13);modal.add_theme_stylebox_override("panel",bg)
	var rows=VBoxContainer.new();modal.add_child(rows)
	var title=Label.new();title.text="%s · 原价%d灵石"%[r.szName,r.price];title.add_theme_font_size_override("font_size",19);title.add_theme_color_override("font_color",Color("#713724"));rows.add_child(title)
	var desc=Label.new();desc.custom_minimum_size.x=360;desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.text=str(r.strDesc).left(500)+"\n"+("仅消耗游戏内本机灵石 ×%d；交付一件实际原物。"%r.price if q.ok else str(q.message));desc.add_theme_color_override("font_color",Color("#713724"));rows.add_child(desc)
	if why!="":desc.text+="\n"+why
	if id==Model.State.pack_id(8) and r.get("route")=="addition":desc.text+="\n在背包→装备追加，选+8材料：打开一包得一枚+8石。每枚本机 %d 进度；不是装备等级直接加8，预览后才消耗。"%Model.Add.points_for(Model.Add.config(),model.addition,8)
	if id==Model.Crystal.BOX:desc.text+="\n仅普通水晶儿包；灵石只付一次。原包指向物种，精确蛋号用单项多表复核，非高修礼包。"
	if r.get("route")=="premium_gear":
		var f=r.gear_facts;desc.text+="\n原精品 · 需Lv.%d · 满耐久%.1f · 无孔/追加，不自动穿戴。"%[int(f.req),float(f.wear)/10.0]
	if id==Model.Purse.ID:desc.text+="\n"+Model.Purse.note(Model.Purse.config())
	var bar=HBoxContainer.new();rows.add_child(bar)
	var accept=Button.new();accept.text="确认购买";accept.name="ConfirmSpiritBuy";accept.disabled=not q.ok;accept.pressed.connect(do_buy.bind(id,token));bar.add_child(accept)
	var close=Button.new();close.text="关闭";close.pressed.connect(dismiss);bar.add_child(close)
	modal.size=Vector2(400,220);modal.position=(Vector2(711,580)-modal.size)*.5
func do_buy(id:String,receipt:int)->void:
	if not alive() or token!=receipt or token<=0 or model.pending.get("id")!=id:return
	var q=model.commit(p,receipt,writer)
	dismiss();refresh();status_label.text=q.message
	if q.ok:last_bought=id;bought.emit(id)
