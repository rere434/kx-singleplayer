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
func lbl(p:Node,s:String,n:int=14)->Label:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",Color("#f3d7a9"));p.add_child(l);return l
func styled(p:Node)->VBoxContainer:
	var c=PanelContainer.new();c.size_flags_horizontal=SIZE_EXPAND_FILL;var s=StyleBoxFlat.new();s.bg_color=Color("#633d2b");s.border_color=Color("#bd9363");s.set_border_width_all(1);s.set_corner_radius_all(6);s.content_margin_left=9;s.content_margin_right=9;s.content_margin_top=8;s.content_margin_bottom=8;c.add_theme_stylebox_override("panel",s);p.add_child(c);var v=VBoxContainer.new();v.add_theme_constant_override("separation",7);c.add_child(v);return v
func btn(p:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=33;b.pressed.connect(cb);p.add_child(b);return b
func build():
	if title!=null:return
	title=lbl(self,"幻兽批量孵化所 · 单机",22)
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",7);add_child(h)
	var left=styled(h);left.custom_minimum_size.x=165;left.size_flags_horizontal=0
	lbl(left,"购蛋 · 培育",17)
	lbl(left,"海狮蛋 · 10100110")
	var preview=TextureRect.new();preview.custom_minimum_size=Vector2(102,102);preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;left.add_child(preview);face=preview
	lbl(left,"海狮原头像（不是蛋图标）",12)
	caption=lbl(left,"正在核对本机物种…")
	buy_btn=btn(left,"核对购蛋",preview_purchase);confirm_btn=btn(left,"确认购蛋",buy);cancel_btn=btn(left,"取消购蛋",cancel)
	var right=styled(h)
	var cats=HBoxContainer.new();right.add_child(cats)
	for name_ in ["人型系","野鬼系","海洋系","灵兽系"]:
		var lab=lbl(cats,name_,14);lab.size_flags_horizontal=SIZE_EXPAND_FILL
		if name_=="海洋系":lab.add_theme_color_override("font_color",Color("#a9dfff"));sea=lab
		else:lab.add_theme_color_override("font_color",Color("#b49b8c"));lab.tooltip_text="本轮未接入，不可选择"
	var tile=styled(right);slot=lbl(tile,"空孵化位",18)
	timer_bar=ProgressBar.new();timer_bar.custom_minimum_size.y=24;timer_bar.show_percentage=true;tile.add_child(timer_bar)
	claim_btn=btn(tile,"领取海狮",take)
	lbl(right,"孵化位 1 · 其余原服批量、赠送、轮回未开放。",13)
	feedback=lbl(self,"本机银两和等待时间可配置，不是原服售价或孵化速度。",14)
	lbl(self,"本机时钟按真实经过时间计算；关闭游戏继续，换版本缺资料保留原蛋。不联网、不扣灵石。",13)
func setup(p:Dictionary,root:String,births,writer:Callable,portrait:Texture2D):
	build();quote_data={};face.texture=portrait;loaded=true
	service.setup(root,p,births,writer);refresh()
func _process(dt:float):
	if not loaded or not is_visible_in_tree():return
	elapsed+=dt
	if elapsed>=1.0:elapsed=0.0;refresh()
func refresh():
	if not loaded:return
	var j=service.job();var q=service.quote()
	if not quote_data.is_empty() and not q.ok:quote_data={}
	var config=service.cfg
	caption.text="本机价：%s 银两\n等待：%s 秒"%[config.price_silver,config.seconds] if not config.is_empty() else "本机购蛋规则不可用。"
	if not quote_data.is_empty():caption.text+="\n核对扣 %d 银、等待 %d 秒。"%[quote_data.price,quote_data.seconds]
	buy_btn.disabled=not q.ok or not quote_data.is_empty();confirm_btn.visible=not quote_data.is_empty();cancel_btn.visible=not quote_data.is_empty()
	if j.is_empty():
		slot.text="孵化槽为空";timer_bar.value=0;claim_btn.disabled=true
		if not q.ok:slot.text+=" · "+q.message
	else:
		var remain=service.remaining();var c=service.can_claim()
		timer_bar.value=100.0*clampf(1.0-float(remain)/float(int(j.due)-int(j.started)),0.0,1.0) if remain>=0 else 0
		slot.text="海狮蛋 · %s"%("剩余 %d:%02d"%[int(remain/60),remain%60] if remain>0 else ("已孵化" if remain==0 else "时钟异常"))
		claim_btn.disabled=not c.ok
		if not c.ok and c.code not in ["wait","empty"]:feedback.text=c.message
func preview_purchase():
	var q=service.quote();if not q.ok:feedback.text=q.message;refresh();return
	quote_data=q;feedback.text="购买会直接把原物品编号的蛋放进单机孵化槽。";refresh()
func cancel():
	quote_data={};feedback.text="已取消，未扣银。";refresh()
func buy():
	if quote_data.is_empty():return
	var r=service.buy(quote_data.price,quote_data.seconds);feedback.text=r.message
	if r.ok:quote_data={}
	refresh()
func take():
	var r=service.claim();feedback.text=r.message;refresh()
	if r.ok:claimed.emit(r.pet_id)
