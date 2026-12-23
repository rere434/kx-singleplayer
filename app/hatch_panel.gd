extends VBoxContainer
## Embedded in the real pet list. Original reference: two-column incubator, selected sea category.
signal claimed(id:String)
const Hatch=preload("res://game/egg_hatch.gd")
var service=Hatch.new()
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
func lbl(p:Node,s:String,n:int=14)->Label:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",Color("#f3d7a9"));p.add_child(l);return l
func styled(p:Node)->VBoxContainer:
	var c=PanelContainer.new();c.size_flags_horizontal=SIZE_EXPAND_FILL;var s=StyleBoxFlat.new();s.bg_color=Color("#633d2b");s.border_color=Color("#bd9363");s.set_border_width_all(1);s.set_corner_radius_all(6);s.content_margin_left=9;s.content_margin_right=9;s.content_margin_top=8;s.content_margin_bottom=8;c.add_theme_stylebox_override("panel",s);p.add_child(c);var v=VBoxContainer.new();v.add_theme_constant_override("separation",7);c.add_child(v);return v
func btn(p:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=33;b.pressed.connect(cb);p.add_child(b);return b
func build():
	if title!=null:return
	title=lbl(self,"幻兽批量孵化所 · 单机",22)
	counts=lbl(self,"正在核原物种和蛋物品",13)
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",7);add_child(h)
	var left=styled(h);left.custom_minimum_size.x=165;left.size_flags_horizontal=0
	lbl(left,"购蛋 · 培育",17)
	search=LineEdit.new();search.placeholder_text="搜名称/编号";left.add_child(search);search.text_changed.connect(func(_text):fill_species())
	species_picker=ItemList.new();species_picker.custom_minimum_size=Vector2(210,123);species_picker.add_theme_font_size_override("font_size",13);left.add_child(species_picker);species_picker.item_selected.connect(choose_index)
	scan_btn=btn(left,"重新检查资料",rescan)
	var preview=TextureRect.new();preview.custom_minimum_size=Vector2(102,102);preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;left.add_child(preview);face=preview
	lbl(left,"原幻兽头像（非蛋图标）",12)
	caption=lbl(left,"正在核对本机物种…")
	buy_btn=btn(left,"核对购蛋",preview_purchase);confirm_btn=btn(left,"确认购蛋",buy);cancel_btn=btn(left,"取消购蛋",cancel)
	var right=styled(h)
	var cats=HBoxContainer.new();right.add_child(cats)
	for name_ in ["人型系","野鬼系","海洋系","灵兽系"]:
		var lab=lbl(cats,name_,14);lab.size_flags_horizontal=SIZE_EXPAND_FILL
		lab.add_theme_color_override("font_color",Color("#b49b8c"));lab.tooltip_text="原版布局参考。本轮按已核物种编号查询，未猜测系别或复刻系别筛选。"
	source_label=lbl(right,"原表证据",13)
	var tile=styled(right);slot=lbl(tile,"空孵化位",18)
	timer_bar=ProgressBar.new();timer_bar.custom_minimum_size.y=24;timer_bar.show_percentage=true;tile.add_child(timer_bar)
	claim_btn=btn(tile,"领取幻兽",take)
	lbl(right,"单机孵化位1 · 物种以左侧同ID证据索引为准；原服赠送及轮回未开放。",13)
	feedback=lbl(self,"本机银两和等待时间可配置，不是原服售价或孵化速度。",14)
	lbl(self,"本机时钟按真实经过时间计算；关闭游戏继续，换版本缺资料保留原蛋。不联网、不扣灵石。",13)
func setup(p:Dictionary,root:String,births,writer:Callable,lookup:Callable,shared_index=null):
	build();quote_data={};face_lookup=lookup;face.texture=null;loaded=true;search.clear();choice_key="";chosen={}
	service.setup(root,p,births,writer,Callable(),shared_index,true)
	if service.index!=null and not service.panel_loading:
		service.index.verify_purchase_candidates();scan_seen=service.index.pool.checked.size()
		var current=service.index.detail(service.selected)
		if not current.is_empty():chosen=current;choice_key=current.egg
	fill_species();update_choice();refresh()
func fill_species():
	if species_picker==null:return
	species_picker.clear()
	if not loaded or service.index==null or service.panel_loading or service.error!="":return
	var selected_i=-1;var raw=search.text.strip_edges().to_lower()
	for r in service.index.list_rows():
		if not raw.is_empty() and not (r.name+" "+r.egg+" "+r.type_id).to_lower().contains(raw):continue
		var label_={"ready":"可购","not_allowed":"未授权","pending_model":"待核原模","mapped":"待核原模","unsupported_skill":"技能缺口","missing_model":"缺模型","missing_monster_link":"缺怪物键","unmapped":"无物种桥","conflict":"冲突","incomplete_model":"原动作不足"}.get(r.state,"未核")
		var i=species_picker.add_item(str(r.name)+" · "+label_)
		species_picker.set_item_metadata(i,r);species_picker.set_item_tooltip(i,r.egg+" / "+str(r.type_id)+" · "+str(r.reason))
		if r.egg==choice_key:selected_i=i
	if selected_i>=0:species_picker.select(selected_i)
	var sum=service.index.summary();var a=sum.states
	counts.text="名录%d · 同ID桥%d · 无桥%d · 缺原模%d / 无怪物键%d · 待动作%d · 已核可购%d · 技能缺口%d · 未授权%d
%s"%[sum.unique_egg_ids,sum.mapped,int(a.get("unmapped",0)),int(a.get("missing_model",0)),int(a.get("missing_monster_link",0)),int(a.get("pending_model",0)),int(a.get("ready",0)),int(a.get("unsupported_skill",0)),int(a.get("not_allowed",0)),"自动核实准入（本机）" if service.index.auto_verified else "名单限制（本机）"]
func choose_index(i:int):
	if service.panel_loading or i<0 or i>=species_picker.item_count:return
	if not service.job().is_empty():feedback.text="当前蛋未领取，先完成这一枚。";fill_species();return
	var r:Dictionary=species_picker.get_item_metadata(i);choice_key=r.egg;quote_data={};service.panel_default=false
	if r.bridge:service.select_species(str(r.type_id),true);chosen=service.index.detail(r.type_id)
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
		chosen=service.index.detail(service.selected);choice_key=str(chosen.get("egg",""))
	else:
		chosen={};choice_key=""
	fill_species();update_choice();refresh()
func update_choice():
	face.texture=null
	if chosen.is_empty():source_label.text="没有可靠候选。";return
	if chosen.bridge and face_lookup.is_valid():face.texture=face_lookup.call({"type_id":chosen.type_id})
	source_label.text="%s · 物品%s / 物种%s
%s"%[chosen.name,chosen.egg,chosen.type_id if chosen.type_id!="" else "未知",chosen.reason]
	if chosen.bridge:source_label.text+="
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
		var current=service.index.detail(service.selected)
		selected_passed=chosen.get("state","")=="pending_model" and current.get("state","")!="pending_model"
	if elapsed>=1.0 or selected_passed:
		elapsed=0.0
		if service.index!=null and scan_seen!=now_checked:
			scan_seen=now_checked
			# Unmapped rows selected by the player deliberately remain selected.
			if chosen.get("bridge",false) or service.panel_default:
				service.refresh_panel_selection()
				chosen=service.index.detail(service.selected)
				choice_key=str(chosen.get("egg",""))
			fill_species();update_choice()
		refresh()

func refresh():
	if not loaded:return
	var j=service.job();var q=service.quote()
	scan_btn.disabled=service.panel_loading
	if service.panel_loading:
		counts.text="正在后台核对本机原物种、蛋表及选中动作；可离开页面。"
		source_label.text="等待本机证据；没有购买或领取。"
		species_picker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	else:
		species_picker.mouse_filter=Control.MOUSE_FILTER_STOP
		if service.error!="":counts.text="资料未能核对；可重试。"+service.error
	if not quote_data.is_empty() and not q.ok:quote_data={}
	var config=service.cfg
	caption.text="本机价：%s 银两\n等待：%s 秒"%[config.price_silver,config.seconds] if not config.is_empty() else "本机购蛋规则不可用。"
	if not quote_data.is_empty():caption.text+="\n核对扣 %d 银、等待 %d 秒。"%[quote_data.price,quote_data.seconds]
	buy_btn.disabled=not q.ok or not quote_data.is_empty();confirm_btn.visible=not quote_data.is_empty();cancel_btn.visible=not quote_data.is_empty()
	if j.is_empty():
		slot.text="孵化槽为空";timer_bar.value=0;claim_btn.text="领取幻兽" if chosen.is_empty() else "领取"+str(chosen.name);claim_btn.disabled=true
		if not q.ok:slot.text+=" · "+q.message
	else:
		var remain=service.remaining();var c=service.can_claim()
		timer_bar.value=100.0*clampf(1.0-float(remain)/float(int(j.due)-int(j.started)),0.0,1.0) if remain>=0 else 0
		slot.text=str(j.pet.name)+"蛋 · %s"%("剩余 %d:%02d"%[int(remain/60),remain%60] if remain>0 else ("已孵化" if remain==0 else "时钟异常"))
		claim_btn.text="领取"+str(j.pet.name);claim_btn.disabled=not c.ok
		if not c.ok and c.code not in ["wait","empty"]:feedback.text=c.message
func preview_purchase():
	var q=service.quote();if not q.ok:feedback.text=q.message;refresh();return
	quote_data=q;feedback.text="购买会直接把原物品编号的蛋放进单机孵化槽。";refresh()
func cancel():
	quote_data={};feedback.text="已取消，未扣银。";refresh()
func buy():
	if quote_data.is_empty():return
	var r=service.buy(quote_data.price,quote_data.seconds,quote_data.species,quote_data.binding);feedback.text=r.message
	quote_data={}
	if service.panel_loading:chosen={}
	elif chosen.get("bridge",false):chosen=service.index.detail(str(chosen.type_id))
	fill_species();update_choice()
	refresh()
func take():
	var r=service.claim();feedback.text=r.message;refresh()
	if r.ok:claimed.emit(r.pet_id)
