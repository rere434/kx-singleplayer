extends Window
## Independent local supplement; warm paper labels from the privately checked
## original pet detail/flight/forge screens, NOT a reconstructed original rite.
const Model=preload("res://game/pet_tempering.gd")
const R=preload("res://game/pet_tempering_receipts.gd")
const INK=Color("#4b2e26")
var host
var source:String
var key:String
var body:VBoxContainer
var goods:OptionButton
var pay:Button
var confirm:ConfirmationDialog
var model=Model.new()
var pending={}
var feedback=""
func setup(h,k:String)->void:
	host=h;source=h.source;key=k
	name="PetTemperingWindow";title="本机灵纹淬养（非原飞升）"
	size=Vector2i(620,510);min_size=size;transient=true;exclusive=true;unresizable=true
	close_requested.connect(queue_free)
	var box=PanelContainer.new();box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style=StyleBoxFlat.new();style.bg_color=Color("#f1d6b4");style.border_color=Color("#966244");style.set_border_width_all(2);style.set_corner_radius_all(6)
	style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=10;style.content_margin_bottom=10
	box.add_theme_stylebox_override("panel",style);add_child(box)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;box.add_child(scroll)
	body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(body)
	confirm=ConfirmationDialog.new();confirm.title="实际消耗材料（不可退）";confirm.ok_button_text="确认消耗";confirm.cancel_button_text="取消"
	confirm.confirmed.connect(commit);confirm.canceled.connect(func():pending={});add_child(confirm)
	refresh();popup_centered()
func context_ok()->bool:
	return is_instance_valid(host) and host.screen=="pets" and host.source==source and not host.training and not host.block_save and not host.xp_source_mismatch
func alive()->bool:return context_ok() and host._wild_slot_current()
func txt(s:String,fs:int=15)->void:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",INK);l.add_theme_font_size_override("font_size",fs);body.add_child(l)
func button(s:String,cb:Callable,node_name:String)->Button:
	var b=Button.new();b.name=node_name;b.text=s;b.custom_minimum_size.y=30;b.pressed.connect(cb);body.add_child(b);return b
func refresh()->void:
	model.setup(source,host.growth.initials);host.book.refresh_tempering(source);rebuild()
func rebuild()->void:
	for c in body.get_children():body.remove_child(c);c.queue_free()
	txt("本机灵纹淬养 · 单机补完",22)
	txt("非原升仙；不改原普通星、原90★门槛、外观、神技、官职或装备栏。默认关闭。",15)
	var v=model.view(host.profile,key)
	if v.ok:
		txt("%s · 独立%d / 3阶 · 个体 %s"%[v.name,int(v.rank),str(v.uid).right(12)],19)
		txt("真实原物种提升表已核；表中初值/成长增量%s / %s仅供源识别，以下战斗百分比不是其公式。"%[str(v.raw_initial),str(v.raw_growth)],13)
		var p=v.policy
		txt("本机每阶：最大生命+%.2f%%　攻击+%.2f%%　防御+%.2f%%　敏捷+%.2f%%"%[float(p.hp_bp)/100,float(p.atk_bp)/100,float(p.def_bp)/100,float(p.spd_bp)/100])
		txt("当前累计：生命+%.2f%% 攻+%.2f%% 防+%.2f%% 敏+%.2f%%（以本机入场已结算永久属性为基数，向下取整）。"%[float(p.hp_bp*v.rank)/100,float(p.atk_bp*v.rank)/100,float(p.def_bp*v.rank)/100,float(p.spd_bp*v.rank)/100],14)
		for a in v.records:txt("已付%d阶：石%d阶×%d，原锻件 %s / UID···%s，登记分%d"%[int(a.tier),int(a.grade),int(a.qty),a.gear_item,str(a.gear_uid).right(12),int(a.score)],13)
		if v.has("cost"):txt("下一阶需本机培养%d / %d分、石%d阶×%d（现有%d）、已领取%d级以上独立锻件×1。"%[int(v.score),int(v.cost.score),int(v.cost.grade),int(v.cost.qty),int(v.get("stone_balance",0)),int(v.cost.min_gear)],15)
		txt(str(v.message))
		goods=OptionButton.new();goods.name="TemperingGoods";body.add_child(goods)
		for g in v.goods:
			goods.add_item("%s / %d级 / 品质%d / UID···%s"%[g.name,int(g.grade),int(g.quality),str(g.uid).right(12)])
			goods.set_item_metadata(goods.item_count-1,g.uid)
		pay=button("预览并确认实际消耗（不可退）",request,"TemperingPay");pay.disabled=not v.can or not context_ok()
	else:txt(str(v.message))
	if feedback!="":txt(feedback,14)
	button("返回本机培养评估",queue_free,"TemperingBack")
func request()->void:
	if not alive() or goods.selected<0:feedback="档位或材料暂不可用，未消耗。";refresh();return
	pending=model.quote(host.profile,key,str(goods.get_item_metadata(goods.selected)))
	if not pending.get("ok",false):feedback=str(pending.message);pending={};refresh();return
	var q=pending
	confirm.dialog_text="本机非原仙兽；将实际消耗 %d阶飞升石×%d，并永久消耗此未穿戴原锻件：%s（%s / UID %s）。\\n材料不进入装备栏，不可退。只登记同一幻兽UID的独立百分比，第%d阶。确认继续？"%[int(q.cost.grade),int(q.cost.qty),q.gear.name,q.gear.item,q.gear.uid,int(q.tier)]
	confirm.popup_centered(Vector2i(530,240))
func commit()->void:
	var q=pending;pending={}
	if not alive():feedback="角色、来源或档位已变；原材料不扣。";refresh();return
	var r=model.apply(host.profile,q,host._commit_mode_candidate.bind("pets",source),int(Time.get_unix_time_from_system()))
	feedback=str(r.message);refresh()
