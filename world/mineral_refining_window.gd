extends Window
## A deliberately named local-only extension of the existing processing station.
const M=preload("res://game/mineral_refining.gd")
var host;var service=M.new();var family="121";var grade=5
var pick_family:OptionButton;var pick_grade:OptionButton;var qty:SpinBox
var status:Label;var available:Label;var request:Button;var confirm:Button;var cancel_btn:Button;var refresh_btn:Button
var quote={}
func lbl(p:Node,s:String,pt:int=14)->Label:
	var a=Label.new();a.text=s;a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;a.add_theme_font_size_override("font_size",pt);p.add_child(a);return a
func btn(p:Node,s:String,cb:Callable)->Button:
	var a=Button.new();a.text=s;a.custom_minimum_size.y=32;a.pressed.connect(cb);p.add_child(a);return a
func eligible()->bool:
	return is_instance_valid(host) and host.loaded and host.context() and host.task=="" and host._at(host.shop) and host._ground_current() and host.app._wild_slot_current() and not host.model.ledger(host.app.profile).is_empty() and host.model.cargo_total(host.model.ledger(host.app.profile))==0
func setup(h):
	host=h;name="MineralRefiningWindow";title="本机矿石提纯 · 已加工成品";size=Vector2i(540,360);min_size=Vector2i(520,340);transient=true;exclusive=true;unresizable=true
	service.setup(host.app.source)
	var pane=PanelContainer.new();pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(pane)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#73513c");skin.border_color=Color("#d3aa69");skin.set_border_width_all(2)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_content_margin(side,14)
	pane.add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();col.add_theme_constant_override("separation",10);pane.add_child(col)
	lbl(col,"加工成品选矿 / 单机补完，不是原官服公式",19)
	lbl(col,"只限启用后实际加工所得、当前仍持有的品质1原矿。旧库存不追授。",13)
	var line=HBoxContainer.new();col.add_child(line)
	pick_family=OptionButton.new();line.add_child(pick_family)
	for f in ["121","120","110"]:
		pick_family.add_item(M.FAMILY[f][1]);pick_family.set_item_metadata(pick_family.item_count-1,f)
	pick_family.item_selected.connect(func(i):family=str(pick_family.get_item_metadata(i));discard())
	pick_grade=OptionButton.new();line.add_child(pick_grade)
	for q in range(5,10):pick_grade.add_item("品质"+str(q));pick_grade.set_item_metadata(pick_grade.item_count-1,q)
	pick_grade.item_selected.connect(func(i):grade=int(pick_grade.get_item_metadata(i));discard())
	qty=SpinBox.new();qty.min_value=1;qty.max_value=20;qty.value=1;qty.step=1;line.add_child(qty);qty.value_changed.connect(func(_n):discard())
	available=lbl(col,"")
	status=lbl(col,"",15);status.custom_minimum_size.y=85
	var ops=HBoxContainer.new();col.add_child(ops)
	request=btn(ops,"核对提纯",propose);confirm=btn(ops,"确认支付",commit);cancel_btn=btn(ops,"放弃",discard);refresh_btn=btn(ops,"刷新核对",discard);btn(ops,"关闭",close)
	close_requested.connect(close);refresh();popup_centered()
func refresh():
	if not is_instance_valid(host):return
	var p=host.app.profile;var enabled_=eligible()
	var q=service.check(p,family,grade,int(qty.value))
	available.text="%s：实际加工余额 %d · 背包 %s · 普通币 %s"%[M.FAMILY[family][1],M.credit(p,family),str(p.inventory.get(M.target(family,1),0)),str(p.gold)]
	request.disabled=not enabled_ or not q.ok or not quote.is_empty();confirm.disabled=not enabled_ or quote.is_empty();cancel_btn.disabled=quote.is_empty()
	if quote.is_empty():status.text=q.message if enabled_ else "请在实际本机加工格点，结束工作并先加工车载原料。"
func propose():
	if not eligible():return
	var r=service.quote(host.app.profile,family,grade,int(qty.value));status.text=r.message;quote=r if r.ok else {};refresh()
	if r.ok:status.text=r.message
func discard():
	service.cancel();quote={};refresh()
func commit():
	if quote.is_empty():return
	var t=quote.token;quote={}
	if not eligible():
		service.cancel();refresh();status.text="实际档位、工作格或存档锁未就绪；本次确认已失效，未耗矿或普通币。请刷新核对。";return
	var r=service.commit(host.app.profile,t,func(c):
		if not eligible():return {"ok":false}
		return host.app._commit_world_shop(c,host.w,host.app.profile,host.app.source,host.own_slot))
	host.message=r.message;host.app.tell(r.message);host._refresh();refresh();status.text=r.message
func close():service.cancel();quote={};hide();queue_free()
