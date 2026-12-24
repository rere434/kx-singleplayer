extends VBoxContainer
## Compact ordinary-player entry, inspired by original two-column incubator.
## Original BatchHatch backgrounds are absent from the sample; these panels are local, not original art.
signal claimed(id:String)
const Hatch=preload("res://game/egg_hatch.gd")
var service=Hatch.new()
var fusion_values:Dictionary={} # actual effective host rules; no fallback guess for guests
var loaded=false
var quote_data={}
var buy_btn:Button
var confirm_btn:Button
var cancel_btn:Button
var claim_btn:Button
var caption:Label
var feedback:Label
var slot:Label
var timer_bar:ProgressBar
var face:TextureRect
var sea:Label
var title:Label
var elapsed=0.0
var species_picker:ItemList
var search:LineEdit
var counts:Label
var source_label:Label
var scan_btn:Button
var face_lookup:Callable
var chosen={}
var choice_key=""
var scan_seen=-1
var summary_hint:Label
var body_view:HBoxContainer
var details_view:VBoxContainer
var details_btn:Button
var pet_name:Label
var pet_status:Label
var purchase_hint:Label
var balance:Label
var spirit_btn:Button
var family_popup:Window
var direct_popup:Window
const INK=Color("#593a29")
const DIM=Color("#7f5840")
const LIGHT=Color("#f6e2bd")
const GOLD=Color("#eecb91")
const EDGE=Color("#ad7950")
const DARK=Color("#7e4b35")
static func box(bg:Color,edge:Color,r:int=5,pad:int=7)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(r)
	s.content_margin_left=pad;s.content_margin_right=pad;s.content_margin_top=pad;s.content_margin_bottom=pad
	return s
func lbl(p:Node,s:String,n:int=14,tint:Color=INK,wrap:bool=true)->Label:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",tint)
	if not wrap:l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	p.add_child(l);return l
func styled(p:Node,c:Color=LIGHT)->VBoxContainer:
	var ctn=PanelContainer.new();ctn.size_flags_horizontal=SIZE_EXPAND_FILL;ctn.add_theme_stylebox_override("panel",box(c,EDGE))
	p.add_child(ctn);var v=VBoxContainer.new();v.add_theme_constant_override("separation",5);ctn.add_child(v);return v
func row(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",6);p.add_child(h);return h
func btn(p:Node,s:String,cb:Callable,primary:bool=false)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=33;b.pressed.connect(cb);p.add_child(b)
	b.add_theme_font_size_override("font_size",14);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var fg=Color("#fff2d5") if primary else INK
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(state,fg)
	b.add_theme_color_override("font_disabled_color",Color("#92745c"))
	b.add_theme_stylebox_override("normal",box(DARK if primary else Color("#edd3a7"),EDGE,4,4))
	b.add_theme_stylebox_override("hover",box(Color("#a65e3d") if primary else Color("#ffe7b7"),Color("#9e643f"),4,4))
	b.add_theme_stylebox_override("pressed",box(Color("#633923") if primary else Color("#d7af78"),EDGE,4,4))
	b.add_theme_stylebox_override("disabled",box(Color("#d8c1a1"),Color("#c4ac8e"),4,4))
	var focus=box(Color(0,0,0,0),Color("#f4b35c"),4,4);focus.set_border_width_all(2);b.add_theme_stylebox_override("focus",focus)
	return b
func build():
	if title!=null:return
	add_theme_constant_override("separation",5)
	var header=row(self);title=lbl(header,"幻兽孵化所 · 单机",21,GOLD,false);title.size_flags_horizontal=SIZE_EXPAND_FILL
	summary_hint=lbl(header,"核对中",13,GOLD,false);summary_hint.custom_minimum_size.x=138;summary_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var family_btn=btn(header,"四系批量孵化所",open_family,true);family_btn.name="FamilyHatchOpen"
	spirit_btn=btn(header,"原灵石购蛋",open_direct);spirit_btn.name="HatchSpiritShop"
	details_btn=btn(header,"资料详情",toggle_details);details_btn.name="HatchDetails"
	body_view=row(self)
	var left=styled(body_view);left.custom_minimum_size.x=274
	lbl(left,"选择幻兽",17,DIM,false)
	search=LineEdit.new();search.name="HatchSearch";search.placeholder_text="搜名称 / 编号";search.custom_minimum_size.y=29
	search.add_theme_color_override("font_color",INK);search.add_theme_color_override("font_placeholder_color",DIM)
	search.add_theme_color_override("caret_color",INK);search.add_theme_stylebox_override("normal",box(Color("#fff2d8"),EDGE,3,3))
	search.add_theme_stylebox_override("focus",box(Color("#fff5de"),Color("#b47b45"),3,3))
	left.add_child(search);search.text_changed.connect(func(_text):fill_species());search.text_submitted.connect(_submit_search)
	species_picker=ItemList.new();species_picker.name="HatchSpecies";species_picker.custom_minimum_size=Vector2(242,112)
	species_picker.add_theme_font_size_override("font_size",14);species_picker.add_theme_stylebox_override("panel",box(Color("#fff1d4"),EDGE,3,3))
	species_picker.add_theme_stylebox_override("selected",box(Color("#ac6b48"),EDGE,2,2));species_picker.add_theme_stylebox_override("selected_focus",box(Color("#ac6b48"),Color("#79442c"),2,2))
	species_picker.add_theme_color_override("font_color",INK);species_picker.add_theme_color_override("font_selected_color",Color("#fff6df"))
	left.add_child(species_picker);species_picker.item_selected.connect(choose_index)
	var preview=row(left)
	var fbox=PanelContainer.new();fbox.add_theme_stylebox_override("panel",box(Color("#f0d3a6"),EDGE,3,3));preview.add_child(fbox)
	face=TextureRect.new();face.custom_minimum_size=Vector2(112,112);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;fbox.add_child(face)
	var info=VBoxContainer.new();info.size_flags_horizontal=SIZE_EXPAND_FILL;info.begin_bulk_theme_override();info.add_theme_constant_override("separation",5);info.end_bulk_theme_override();preview.add_child(info)
	pet_name=lbl(info,"请选择物种",18,INK);pet_name.max_lines_visible=2
	pet_status=lbl(info,"等待本机原件",14,DIM);pet_status.max_lines_visible=3
	lbl(info,"原幻兽头像
非蛋图标",11,DIM)
	var right=styled(body_view);right.custom_minimum_size.x=285
	lbl(right,"当前孵化位",17,DIM,false)
	var tile=styled(right,Color("#f1d6aa"))
	slot=lbl(tile,"孵化槽为空",18,INK,false)
	timer_bar=ProgressBar.new();timer_bar.custom_minimum_size.y=18;timer_bar.show_percentage=true
	timer_bar.add_theme_stylebox_override("background",box(Color("#d8bf99"),EDGE,2,0));timer_bar.add_theme_stylebox_override("fill",box(Color("#a8a466"),Color("#88824b"),2,0))
	timer_bar.add_theme_color_override("font_color",INK);tile.add_child(timer_bar)
	claim_btn=btn(tile,"领取幻兽",take);claim_btn.name="HatchClaim"
	var trade=styled(right,Color("#f8e9ca"));balance=lbl(trade,"持有银两",13,DIM,false)
	caption=lbl(trade,"核对本机价格中…",18,INK);caption.max_lines_visible=2
	purchase_hint=lbl(trade,"单机价格和时长",12,DIM);purchase_hint.max_lines_visible=2
	var actions=row(trade);buy_btn=btn(actions,"核对购蛋",preview_purchase,true);buy_btn.size_flags_horizontal=SIZE_EXPAND_FILL;buy_btn.name="HatchQuote"
	confirm_btn=btn(actions,"确认购蛋",buy,true);confirm_btn.size_flags_horizontal=SIZE_EXPAND_FILL;confirm_btn.name="HatchConfirm"
	cancel_btn=btn(actions,"取消购蛋",cancel);cancel_btn.size_flags_horizontal=SIZE_EXPAND_FILL;cancel_btn.name="HatchCancel"
	feedback=lbl(self,"本机价格、时钟；关闭游戏继续孵化。不联网。",13,GOLD)
	feedback.max_lines_visible=2;feedback.mouse_filter=MOUSE_FILTER_STOP
	# Separate detail view, not an expanding block which pushes paid actions off screen.
	details_view=VBoxContainer.new();details_view.name="HatchEvidence";add_child(details_view)
	var details=styled(details_view)
	lbl(details,"本机原资料与开放边界",17,DIM,false)
	var sc=ScrollContainer.new();sc.custom_minimum_size=Vector2(0,205);sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;details.add_child(sc)
	var content=VBoxContainer.new();content.size_flags_horizontal=SIZE_EXPAND_FILL;sc.add_child(content)
	counts=lbl(content,"正在核原物种和蛋物品",13)
	source_label=lbl(content,"原表证据",13)
	lbl(content,"此页是旧单枚位，保留原有的在孵宠物和已付记录。上方「四系批量孵化所」可按系入格、兑换、鉴定及比较；四系默认3小时离线计时。赠送、轮回未开放。缺原件会保留已购蛋。原灵石购蛋只用本机已赚灵石，不联网。",13,DIM)
	scan_btn=btn(details,"重新检查资料",rescan);scan_btn.name="HatchRescan"
	details_view.hide()
func open_family()->void:
	if is_instance_valid(family_popup) or service.ledger==null or not service.writer.is_valid():return
	var w=preload("res://app/family_hatch_window.gd").new();family_popup=w;add_child(w)
	w.changed.connect(func(message):
		service.native=Hatch.Packs.source(service.panel_root,service.ledger)
		quote_data={};refresh();feedback.text=message)
	w.fusion_values=fusion_values
	w.open(service.profile,service.panel_root,service.ledger,service.writer)
func open_direct()->void:
	if not loaded or service.panel_loading or not service.writer.is_valid() or service.ledger==null or is_instance_valid(direct_popup):return
	var w=preload("res://app/egg_direct_window.gd").new();direct_popup=w;add_child(w)
	w.purchased.connect(func(message,egg):
		service.native=preload("res://game/egg_package.gd").source(service.panel_root,service.ledger)
		if service.index!=null and service.index.phase=="error":service._fallback_held()
		var r=service.native.facts.get(egg,{})
		if not r.is_empty():
			service.panel_default=false;service.select_species(str(r.type_id),true);quote_data={};chosen=service.choice_detail(service.selected);choice_key=egg;fill_species();update_choice();refresh()
		feedback.text=message
	)
	w.open(service.profile,service.panel_root,service.ledger,service.writer)
func toggle_details():
	var show=not details_view.visible
	details_view.visible=show;body_view.visible=not show
	details_btn.text="返回购蛋" if show else "资料详情"
func _submit_search(_text:String):
	# Enter in the search merely selects the single result; buying always has its own two buttons.
	if species_picker.item_count==1 and not service.panel_loading:
		species_picker.select(0);choose_index(0);species_picker.grab_focus()
func _input(event):
	if not loaded or not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo or not event.is_action_pressed("ui_cancel"):return
	if details_view.visible:toggle_details();get_viewport().set_input_as_handled()
	elif not quote_data.is_empty():cancel();get_viewport().set_input_as_handled()
func status_text(r:Dictionary)->String:
	return {"held_native":"持蛋孵化","ready":"可购","not_allowed":"未授权","pending_model":"待核原模","mapped":"待核原模","unsupported_skill":"技能缺口","missing_model":"缺模型","missing_monster_link":"缺怪物键","unmapped":"无物种桥","conflict":"冲突","incomplete_model":"原动作不足"}.get(r.get("state",""),"未核")
func setup(p:Dictionary,root:String,births,writer:Callable,lookup:Callable,shared_index=null):
	build();quote_data={};face_lookup=lookup;face.texture=null;loaded=true;search.clear();choice_key="";chosen={}
	details_view.hide();body_view.show();details_btn.text="资料详情"
	service.setup(root,p,births,writer,Callable(),shared_index,true)
	if service.index!=null and not service.panel_loading:
		service.index.verify_purchase_candidates();scan_seen=service.index.pool.checked.size()
		var current=service.choice_detail(service.selected)
		if not current.is_empty():chosen=current;choice_key=current.egg
	fill_species();update_choice();refresh()
func fill_species():
	if species_picker==null:return
	species_picker.clear()
	if not loaded or service.index==null or service.panel_loading or service.error!="":return
	var selected_i=-1;var raw=search.text.strip_edges().to_lower()
	var held_rows=service.owned_rows();var held_ids=held_rows.map(func(r):return str(r.egg))
	var pending=service.job()
	if pending.has("held") and not pending.pet.birth6.acquired.egg_item_id in held_ids:held_ids.append(pending.pet.birth6.acquired.egg_item_id)
	var all_rows=[] if service.native_only else service.index.list_rows().filter(func(r):return not str(r.egg) in held_ids)
	# Display only reorders the actual catalog: three ready candidates are immediately reachable,
	# every other entry remains searchable and no synthetic category is introduced.
	var rows=held_rows+all_rows.filter(func(r):return r.state=="ready")+all_rows.filter(func(r):return r.state!="ready")
	var j=service.job()
	if j.has("held"):
		var hold=service.choice_detail(str(j.pet.type_id))
		if not hold.is_empty() and not rows.any(func(r):return r.egg==hold.egg):rows.push_front(hold)
	for r in rows:
		if not raw.is_empty() and not (r.name+" "+r.egg+" "+r.type_id).to_lower().contains(raw):continue
		var label_=status_text(r)
		var i=species_picker.add_item(str(r.name)+" · "+label_)
		species_picker.set_item_metadata(i,r);species_picker.set_item_tooltip(i,r.egg+" / "+str(r.type_id)+" · "+str(r.reason))
		if r.egg==choice_key:selected_i=i
	if selected_i>=0:species_picker.select(selected_i)
	var sum=service.index.summary();var a=sum.states
	summary_hint.text="独立持蛋 · 普通源不足" if service.native_only else "%d种可购 / %d名录"%[int(a.get("ready",0)),int(sum.unique_egg_ids)]
	counts.text=("独立持蛋可孵化；普通银两购蛋源表未齐。\n" if service.native_only else "")+"名录%d · 同ID桥%d · 无桥%d · 缺原模%d / 无怪物键%d · 待动作%d · 已核可购%d · 技能缺口%d · 未授权%d
%s"%[sum.unique_egg_ids,sum.mapped,int(a.get("unmapped",0)),int(a.get("missing_model",0)),int(a.get("missing_monster_link",0)),int(a.get("pending_model",0)),int(a.get("ready",0)),int(a.get("unsupported_skill",0)),int(a.get("not_allowed",0)),"自动核实准入（本机）" if service.index.auto_verified else "名单限制（本机）"]
func choose_index(i:int):
	if service.panel_loading or i<0 or i>=species_picker.item_count:return
	if not service.job().is_empty():feedback.text="当前蛋未领取，先完成这一枚。";fill_species();return
	var r:Dictionary=species_picker.get_item_metadata(i);choice_key=r.egg;quote_data={};service.panel_default=false
	if r.bridge:service.select_species(str(r.type_id),true);chosen=service.choice_detail(r.type_id)
	else:
		service.evidence={};service.selected="";service.selection_reason=r.reason;chosen=r.duplicate(true)
	fill_species();update_choice();refresh()
func rescan():
	quote_data={}
	if service.index==null:return
	if not service.rescan_panel():return
	chosen={};fill_species();update_choice()
	feedback.text="只读后台重查本机源文件；没有购买、没有改变蛋或个体。";refresh()
func scan_finished():
	if service.index!=null and service.error=="":
		service.index.verify_purchase_candidates();scan_seen=service.index.pool.checked.size()
		chosen=service.choice_detail(service.selected);choice_key=str(chosen.get("egg",""))
	else:
		chosen={};choice_key=""
	fill_species();update_choice();refresh()
func update_choice():
	face.texture=null
	if chosen.is_empty():
		pet_name.text="请选择物种";pet_status.text="等待本机原件";source_label.text="没有可靠候选。";return
	pet_name.text=str(chosen.name)
	pet_status.text=status_text(chosen)+" · "+("神技须另行研习" if chosen.get("skill_mode")=="lesson" else ("原件已核" if chosen.get("state")=="ready" else "查看资料详情"))
	if chosen.get("held_native",false):pet_status.text="持蛋孵化 · 原身未齐时仅储备"
	pet_status.tooltip_text=str(chosen.get("reason",""))
	pet_status.add_theme_color_override("font_color",Color("#52652c") if chosen.get("state")=="ready" else DIM)
	if chosen.bridge and face_lookup.is_valid():face.texture=face_lookup.call({"type_id":chosen.type_id})
	source_label.text="%s · 物品%s / 物种%s
%s"%[chosen.name,chosen.egg,chosen.type_id if chosen.type_id!="" else "未知",chosen.reason]
	if chosen.bridge and not chosen.get("held_native",false):source_label.text+="
原工坊等级%d；每分钟贡献%d。关联技能%s"%[chosen.workshop_level,chosen.contribution_per_min,chosen.skill]
	if chosen.raw_silver!="" and chosen.raw_emoney!="":source_label.text+="\n原物品价字段 uPrice / uEmoneyPrice：%s / %s（不作为单机定价）"%[chosen.raw_silver,chosen.raw_emoney]
	if chosen.get("skill_mode")=="lesson":source_label.text+="（出生不赠，须单独研习）"
func _process(dt:float):
	if not loaded or not is_visible_in_tree():return
	if service.panel_loading:
		if service.poll_panel():scan_finished()
		return
	if service.index!=null and service.index.pool.phase=="verify":service.index.step(4)
	elapsed+=dt
	var now_checked=service.index.pool.checked.size() if service.index!=null else -1
	var selected_passed=false
	if service.index!=null and scan_seen!=now_checked:
		# If the user is waiting for the highlighted pet, react on its first completed
		# slice, not on the timer. Background list repaints remain throttled.
		var current=service.choice_detail(service.selected)
		selected_passed=chosen.get("state","")=="pending_model" and current.get("state","")!="pending_model"
	if elapsed>=1.0 or selected_passed:
		elapsed=0.0
		if service.index!=null and scan_seen!=now_checked:
			scan_seen=now_checked
			# Unmapped rows selected by the player deliberately remain selected.
			if chosen.get("bridge",false) or service.panel_default:
				service.refresh_panel_selection()
				chosen=service.choice_detail(service.selected)
				choice_key=str(chosen.get("egg",""))
			fill_species();update_choice()
		refresh()

func refresh():
	if not loaded:return
	var j=service.job();var q=service.quote()
	scan_btn.disabled=service.panel_loading;spirit_btn.disabled=service.panel_loading or not service.writer.is_valid()
	if service.panel_loading:
		summary_hint.text="核对本机原件中"
		counts.text="正在后台核对本机原物种、蛋表及选中动作；可离开页面。"
		source_label.text="等待本机证据；没有购买或领取。"
		species_picker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	else:
		species_picker.mouse_filter=Control.MOUSE_FILTER_STOP
		if service.error!="":
			summary_hint.text="需重新核对"
			counts.text="资料未能核对；可重试。"+service.error
	if not quote_data.is_empty() and not q.ok:quote_data={}
	var config=service.cfg
	balance.text="持有  %d 银两"%int(service.profile.get("gold",0))
	var display_quote=quote_data if not quote_data.is_empty() else q
	var held=chosen.get("held_native",false) or display_quote.get("payment","")=="held_egg"
	var display_price=int(display_quote.get("price",config.get("price_silver",0)))
	var display_seconds=int(display_quote.get("seconds",config.get("seconds",0)))
	caption.text="%d 银两  ·  %d 秒"%[display_price,display_seconds] if not config.is_empty() else "本机购蛋规则不可用"
	if not quote_data.is_empty():
		purchase_hint.text="将扣 %d 银两，等待 %d 秒。"%[int(quote_data.price),int(quote_data.seconds)]
	elif q.ok:purchase_hint.text="本机价与时长 · 购蛋后开始计时"
	else:purchase_hint.text="基准 · "+{"loading":"资料核对中","source":"本机物种或存档未核实","clock":"本机时钟异常","busy":"先领取当前蛋","config":"购蛋规则已关闭","allow":"当前物种不可购","gold":"银两不足"}.get(q.get("code",""),"当前不可购买")
	if held:
		caption.text="1 枚持蛋  ·  %d 秒"%display_seconds
		purchase_hint.text="已持 %d 枚 · 不再扣银"%int(service.profile.get("inventory",{}).get(chosen.get("egg",""),0))
		if not quote_data.is_empty():purchase_hint.text="确认消耗一枚；原身未齐时仅储备。"
		buy_btn.text="核对孵化";confirm_btn.text="确认孵化";cancel_btn.text="取消孵化"
	else:
		buy_btn.text="核对购蛋";confirm_btn.text="确认购蛋";cancel_btn.text="取消购蛋"
	purchase_hint.tooltip_text=str(q.message)
	buy_btn.disabled=not q.ok or not quote_data.is_empty()
	buy_btn.visible=quote_data.is_empty();confirm_btn.visible=not quote_data.is_empty();cancel_btn.visible=not quote_data.is_empty()
	if j.is_empty():
		slot.text="孵化槽为空";timer_bar.value=0;claim_btn.text="领取幻兽";claim_btn.disabled=true
	else:
		var remain=service.remaining();var c=service.can_claim()
		timer_bar.value=100.0*clampf(1.0-float(remain)/float(int(j.due)-int(j.started)),0.0,1.0) if remain>=0 else 0
		slot.text=str(j.pet.name)+"蛋 · %s"%("剩余 %d:%02d"%[int(remain/60),remain%60] if remain>0 else ("已孵化" if remain==0 else "时钟异常"))
		claim_btn.text="领取"+str(j.pet.name);claim_btn.disabled=not c.ok
		if not c.ok and c.code not in ["wait","empty"]:feedback.text=c.message
	feedback.tooltip_text=feedback.text
func preview_purchase():
	var q=service.quote();if not q.ok:feedback.text=q.message;refresh();return
	quote_data=q;feedback.text="确认后开始孵化；取消不消耗银两或实物蛋。";refresh()
	# Focus cancel first, never make a repeated Enter on the price button confirm a purchase.
	cancel_btn.grab_focus()
func cancel():
	quote_data={};feedback.text="已取消，未扣银或消耗实物蛋。";refresh()
	if not buy_btn.disabled:buy_btn.grab_focus()
func buy():
	if quote_data.is_empty():return
	var r=service.buy(quote_data.price,quote_data.seconds,quote_data.species,quote_data.binding,str(quote_data.get("payment","")),int(quote_data.get("count",-1)),int(quote_data.get("serial",-1)));feedback.text=r.message
	quote_data={}
	if service.panel_loading:chosen={}
	elif chosen.get("bridge",false):chosen=service.choice_detail(str(chosen.type_id))
	fill_species();update_choice()
	refresh()
func take():
	var r=service.claim();feedback.text=r.message;refresh()
	if r.ok:
		if chosen.get("held_native",false):
			service.panel_default=true;service.refresh_panel_selection();chosen=service.choice_detail(service.selected);choice_key=str(chosen.get("egg",""));fill_species();update_choice();refresh()
		claimed.emit(r.pet_id)
