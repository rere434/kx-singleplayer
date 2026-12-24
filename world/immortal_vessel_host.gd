extends Control
const Model=preload("res://game/immortal_vessel.gd")
const Role=preload("res://game/role_creation.gd")
const WH=Vector2(625,420)
var app;var w;var h;var clock;var model
var shade:ColorRect
var panel:Control
var sect:Control
var opened=false
var source=""
var slot=""
var who=""
var mode="activity"
var wallet:Label
var timer_note:Label
var info:Label
var timer_btn:Button
var buy_btn:Button
var pot_btn:Button
var use_btn:Button
var settle_btn:Button
var target:OptionButton
var catalogue:ItemList
var catalog_selected=""
var next_refresh=0
func setup(hud,world,a):
	name="ImmortalVesselHost";h=hud;w=world;app=a;clock=app.immortal_clock;source=app.source;slot=app.SLOT;who=Model.Rest.owner(app.profile)
	mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT);z_index=116;resized.connect(_layout)
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not app.training and not app.block_save and app.source==source and app.SLOT==slot and Model.Rest.owner(app.profile)==who and who!="" and clock.allowed(app) and w.state().steps_left==0 and not w.state().engaged and not w.is_jumping() and app._wild_slot_current()
func txt(p:Control,s:String,x:int,y:int,ww:int,hh:int,px:int=14)->Label:
	var n=Label.new();n.text=s;n.mouse_filter=MOUSE_FILTER_IGNORE;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#713724"));n.add_theme_font_size_override("font_size",px);p.add_child(n);h._bounds(n,x,y,ww,hh);return n
func box(p:Control,x:int,y:int,ww:int,hh:int,col:String,border:String)->Panel:
	var n=Panel.new();n.mouse_filter=MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",h._style(Color(col),Color(border),5));p.add_child(n);h._bounds(n,x,y,ww,hh);return n
func btn(p:Control,s:String,x:int,y:int,ww:int,hh:int,cb:Callable,id:String)->Button:
	var b=h._button(s,cb);b.name=id;p.add_child(b);h._bounds(b,x,y,ww,hh)
	b.add_theme_stylebox_override("normal",h._style(Color("#f9d699"),Color("#b57652"),5));b.add_theme_stylebox_override("hover",h._style(Color("#fff0b8"),Color("#b57652"),5));b.add_theme_stylebox_override("disabled",h._style(Color("#d1ab8b"),Color("#bc987a"),5))
	for k in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(k,Color("#713724"))
	b.add_theme_color_override("font_disabled_color",Color("#856b54"));return b
func icon(p:Control,rel:String,x:int,y:int,side:int):
	var im=w._s.decode_image(w._s.locate(rel))
	if im==null or im.is_empty():return
	var r=im.get_used_rect()
	if r.size.x<1 or r.size.y<1:return
	var n=TextureRect.new();n.texture=ImageTexture.create_from_image(im.get_region(r));n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=MOUSE_FILTER_IGNORE;p.add_child(n);h._bounds(n,x,y,side,side)
func open(from_bag:bool=false):
	if opened:close()
	if not context() or not clock.ensure(source):return
	model=clock.model
	if not model.eligible(app.profile):app.tell("仙元正式活动需达到本机等级门槛。");return
	if is_instance_valid(app.local_auto_patrol) and app.local_auto_patrol.active:app.local_auto_patrol.stop("查看仙元")
	shade=ColorRect.new();shade.color=Color(.16,.08,.06,.45);shade.mouse_filter=MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT);opened=true
	panel=Control.new();panel.name="ImmortalVesselPanel";panel.size=WH;panel.mouse_filter=MOUSE_FILTER_STOP;shade.add_child(panel)
	box(panel,0,0,625,420,"#ca8e69","#9a593c");box(panel,7,7,611,406,"#f4d7b0","#db9f83")
	var t=txt(panel,"瑶池仙班  ·  仙元大作战 / 仙缘奇瓶",21,7,570,31,20);t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	btn(panel,"×",586,8,30,27,close,"CloseImmortalVessel")
	# Original 2013 dialogs had pale peach panel and separate activity/treasurer choices.
	# No fake NPC portrait as the actual city and actors are absent.
	icon(panel,Model.CURRENCY_ICON,21,38,24)
	wallet=txt(panel,"",53,40,542,28,17)
	btn(panel,"仙元与炼妖瓶",16,72,286,30,_tab.bind("activity"),"ImmortalMainTab")
	btn(panel,"原仙元价格目录",315,72,286,30,_tab.bind("catalog"),"ImmortalCatalogTab")
	sect=Control.new();sect.mouse_filter=MOUSE_FILTER_STOP;panel.add_child(sect);h._bounds(sect,9,106,607,304)
	_tab("activity");_layout()
func _layout():
	if not opened or not is_instance_valid(panel):return
	panel.scale=Vector2.ONE*maxf(.1,minf(1.,minf((size.x-12)/WH.x,(size.y-12)/WH.y)));panel.position=(size-WH*panel.scale)*.5
func _tab(value:String):
	mode=value
	for c in sect.get_children():sect.remove_child(c);c.queue_free()
	timer_note=null;timer_btn=null;buy_btn=null;pot_btn=null;use_btn=null;settle_btn=null;target=null;catalogue=null;info=null;catalog_selected=""
	if value=="catalog":
		catalogue=ItemList.new();sect.add_child(catalogue);h._bounds(catalogue,8,4,392,274)
		catalogue.add_theme_font_size_override("font_size",14);catalogue.add_theme_color_override("font_color",Color("#713724"));catalogue.add_theme_stylebox_override("panel",h._style(Color("#fce1bb"),Color("#bd8865")))
		for id in model.catalog:
			var r=model.catalog[id];catalogue.add_item("%s · %d仙元%s"%[r.name,r.price," · 可换" if id==Model.LARGE else (" · 原包／需核验" if Model.is_pack(id) and (model.office_pack_sig!="" if id==Model.OFFICE_PACK else model.pack_sig!="") else (" · 菜系／需核验" if id==Model.COOK_BUN and model.cook_sig!="" else (" · 原草／需核验" if id==Model.GRASS and model.grass_sig!="" else " · 待接")))]);catalogue.set_item_metadata(catalogue.item_count-1,id)
		info=txt(sect,"原表非零仙元价%d行。未接实际消费者不出售。\n点击查看原商品。"%model.catalog.size(),412,6,187,190,14)
		pot_btn=btn(sect,"换1件原道具",409,212,187,33,_buy_catalog,"BuyImmortalPotion");pot_btn.hide()
		catalogue.item_selected.connect(_catalogue_select)
	else:
		box(sect,4,3,297,150,"#f9dfb8","#bf8960");txt(sect,"游灵仙气（本机实际运行）",14,6,276,26,16)
		timer_note=txt(sect,"",14,36,275,66,14)
		timer_btn=btn(sect,"兑换当前仙元",24,111,254,32,_exchange,"ExchangeImmortal")
		box(sect,307,3,296,150,"#f9dfb8","#bf8960");txt(sect,"仙缘奇瓶 · Lv130",317,6,276,23,16);icon(sect,Model.ICONS[Model.BOTTLE],315,31,36)
		info=txt(sect,"",356,33,234,66,13)
		buy_btn=btn(sect,"3仙元换炼妖瓶",323,111,260,32,_buy.bind(Model.BOTTLE),"BuyVessel")
		box(sect,4,160,599,99,"#f9dfb8","#bf8960");icon(sect,Model.ICONS[Model.CRYSTAL],10,168,35)
		use_btn=btn(sect,"开启一只瓶",49,172,164,32,_start,"OpenVessel")
		target=OptionButton.new();sect.add_child(target);h._bounds(target,225,172,154,32);target.add_item("人物经验");target.set_item_metadata(0,"hero")
		var y=Model.Yuan.status(app.profile)
		if y.ok and y.get("exists",false) and (model.settings.allow_yuan_local or int(app.profile.inventory.get("2013395",0))>0):
			target.add_item("元婴经验");target.set_item_metadata(1,"yuan")
		target.select(0)
		settle_btn=btn(sect,"炼化妖晶领经验",393,172,199,32,_refine,"RefineVessel")
		txt(sect,"本机真实普通胜场掉妖晶。需求量、掉率及经验额是独立可配近似；未证宝石不发。元婴选择为本机补足，不赠原玉佩。",16,207,577,47,12)
		pot_btn=btn(sect,"12仙元换大双倍，背包确认使用",14,267,339,30,_buy.bind(Model.LARGE),"BuyImmortalPotion")
		txt(sect,"未兑换仙气退出清空。",369,270,231,26,13)
	refresh()
func _catalogue_select(i:int):
	if i<0 or i>=catalogue.item_count:return
	var id=str(catalogue.get_item_metadata(i));var r=model.catalog[id];catalog_selected=id
	var is_pack=Model.is_pack(id);var is_cook=id==Model.COOK_BUN;var is_grass=id==Model.GRASS
	var note="实际已接原1小时药水。确认后扣仙元。" if id==Model.LARGE else ("原礼包含%d个同种原蛋。购买仅入背包，另右键选种及逐枚真实孵化；无实际消费者不出售。"%Model.pack_qty(id) if is_pack else ("原厨神包点：选择一菜系增加10000厨师经验，购买先进入背包。独立于人物和菜谱经验。" if is_cook else ("原幻化幸运草真实实物。仅当幻化达到额外消耗门槛时，由实际幻化事务自动消费，不提前换成虚拟免费次数。" if is_grass else "未接独立真实消费者／当前物资证据，不出售、不模拟奖励。")))
	info.text="%s\n原ID %s\n原价格 %d仙元\n\n%s"%[r.name,id,r.price,note]
	pot_btn.text="换1瓶大双倍" if id==Model.LARGE else ("换1棵幻化幸运草" if is_grass else ("换1个厨神包点" if is_cook else "换1个原蛋宠包"))
	pot_btn.visible=id==Model.LARGE or is_pack or is_cook or is_grass;refresh()
func _buy_catalog():
	if opened and context() and (catalog_selected==Model.LARGE or Model.is_pack(catalog_selected) or catalog_selected==Model.COOK_BUN or catalog_selected==Model.GRASS):_write(model.buy(app.profile,Model.Rest.now(),catalog_selected,app.growth))
func refresh():
	if not opened or model==null:return
	var t=Model.Rest.now();var d=model.ledger(app.profile,t)
	wallet.text="仙元余额 %s   ·   已兑领 %s   ·   已消费 %s"%[d.get("balance","—"),d.get("earned","—"),d.get("spent","—")]
	if is_instance_valid(pot_btn):
		var id=catalog_selected if mode=="catalog" else Model.LARGE
		var q=model.can_buy(app.profile,t,id,app.growth);pot_btn.disabled=not q.ok;pot_btn.tooltip_text=q.message
	if mode=="catalog":return
	var p=clock.pending();var ready=not d.is_empty()
	timer_note.text="已积可兑 %d 点；下一点 %d/%d秒。\n原每10分钟1仙元；本机计时可配。只在实际运行累计。"%[p,clock.remainder(),int(model.settings.seconds_per_point)]
	timer_btn.disabled=not ready or p<1
	var q=model.can_buy(app.profile,t,Model.BOTTLE);buy_btn.disabled=not q.ok;buy_btn.tooltip_text=q.message
	var a=d.get("active",{})
	info.text="已持原瓶 %d · 今日兑 %d/5\n%s"%[int(app.profile.inventory.get(Model.BOTTLE,0)),int(d.get("buy_count",0)) if d.get("buy_day",-1)==Model.day(t) else 0,"已开启：妖晶 %d/%d"%[a.crystals,a.required] if not a.is_empty() else "尚未开启，消耗前先核实物"]
	use_btn.disabled=not ready or not a.is_empty() or int(app.profile.inventory.get(Model.BOTTLE,0))<1 or int(app.profile.level)<Model.VESSEL_LEVEL or not model.settings.vessel_enabled
	settle_btn.disabled=not ready or a.is_empty() or int(a.get("crystals",0))!=int(a.get("required",-1)) or not model.settings.vessel_enabled
func _write(r:Dictionary):
	if not r.ok:app.tell(r.message);refresh();return
	app.capture_world();var done=app._commit_mode_candidate(r.profile,"world",source)
	if not done.get("ok",false):app.tell("实际保存失败，仙元／实物／经验均未改。");refresh();return
	app.profile.clear();app.profile.merge(r.profile,true);app.tell(r.message);refresh()
func _exchange():
	if not opened or not context():return
	var r=clock.claim(app);app.tell(r.message);refresh()
func _buy(id:String):
	if opened and context():_write(model.buy(app.profile,Model.Rest.now(),id))
func _start():
	if opened and context():_write(model.open_bottle(app.profile,Model.Rest.now()))
func _refine():
	if opened and context() and target.selected>=0:_write(model.refine(app.profile,Model.Rest.now(),str(target.get_item_metadata(target.selected)),app.growth))
func close():
	opened=false
	if is_instance_valid(shade):shade.hide();shade.queue_free()
	shade=null;panel=null
func _input(e:InputEvent):
	if opened and e is InputEventKey:
		if e.pressed and not e.echo and e.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
func _process(_dt):
	if not opened:return
	if not is_instance_valid(w) or app.screen!="world" or app.world_view!=w or app.source!=source or app.SLOT!=slot or Model.Rest.owner(app.profile)!=who:close();return
	if Time.get_ticks_msec()<next_refresh:return
	next_refresh=Time.get_ticks_msec()+500
	if not model.fresh():close();return
	refresh()
