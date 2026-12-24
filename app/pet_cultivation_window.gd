extends Window
## Independent local panel, reference: official detailed pet information /
## original pet_operation05 image (warm orange, five separate qualities,
## ordinary star separate). No claim that a local index is original UI.
const Model=preload("res://game/local_cultivation_rating.gd")
const INK=Color("#4b2e26")
var host
var key:String
var source:String
var model=Model.new()
var body:VBoxContainer
var enroll_btn:Button
var confirm:ConfirmationDialog
var pending:Dictionary={}
var feedback=""
func setup(h,k:String)->void:
	host=h;key=k;source=h.source;name="PetCultivationWindow";title="幻兽列表 · 本机培养评估（试行）"
	size=Vector2i(594,475);min_size=size;transient=true;exclusive=true;unresizable=true
	close_requested.connect(queue_free)
	var base=PanelContainer.new();base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var s=StyleBoxFlat.new();s.bg_color=Color("#f1d6b4");s.border_color=Color("#966244");s.set_border_width_all(2);s.set_corner_radius_all(6)
	s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=10;s.content_margin_bottom=10
	base.add_theme_stylebox_override("panel",s);add_child(base)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;base.add_child(scroll)
	var col=VBoxContainer.new();col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.add_child(col)
	confirm=ConfirmationDialog.new();confirm.title="登记独立本机培养规则";confirm.ok_button_text="确认冻结";confirm.cancel_button_text="取消"
	confirm.confirmed.connect(commit);add_child(confirm)
	body=col
	model.setup(source,host.growth.initials)
	rebuild();popup_centered()
func context_ok()->bool:
	return is_instance_valid(host) and host.screen=="pets" and host.source==source and not host.training and not host.block_save and not host.xp_source_mismatch
func alive()->bool:return context_ok() and host._wild_slot_current()
func txt(node:Node,s:String,font:int=15)->Label:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",INK);l.add_theme_font_size_override("font_size",font);node.add_child(l);return l
func button(node:Node,s:String,callback:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=30;b.pressed.connect(callback);node.add_child(b);return b
func rebuild()->void:
	for c in body.get_children():body.remove_child(c);c.queue_free()
	txt(body,"本机培养评估（不是原版总星）",22)
	var q=model.view(host.profile,key)
	if not q.ok:txt(body,q.message)
	else:
		var pet=host.profile.pets[key];var pol=q.policy
		txt(body,pet.name+"　档内普通星 "+str(q.original_stars)+"★　原版综合公式未恢复",16)
		txt(body,("已登记规则（冻结）" if q.enrolled else "只读估算／未登记")+" · "+("当前允许记录" if q.enabled else "本机试行已关闭"),13)
		txt(body,"独立培养进度　%d / %d 分（%.1f本机分段）"%[q.score,q.cap,float(q.score)/1000.0],20)
		var grid=GridContainer.new();grid.columns=2;body.add_child(grid)
		txt(grid,"真实五维初值");txt(grid,"%d / %d 分"%[q.initial.score,int(pol.initial_per_stat)*5])
		txt(grid,"实际课堂素质");txt(grid,"%d / %d 分"%[q.class_score,int(pol.class_per_subject)*5])
		var c=q.class_record.values
		txt(body,"德 %d　智 %d　体 %d　美 %d　劳 %d / 每项2400"%[int(c["1"]),int(c["2"]),int(c["3"]),int(c["4"]),int(c["5"])],13)
		txt(body,"同UID实战 %d / %d 胜，已赚经验 %d / %d：两项较低进度计 %d / %d 分"%[q.battle_record.wins,pol.battle_target_wins,q.battle_record.earned,pol.battle_target_earned_xp,q.battle_score,pol.battle_cap],14)
		txt(body,"登记后新确认真实副宠消耗 %d / %d 次：%d / %d 分；每次%d分。旧历练没有逐次UID证据，不补计。"%[q.confirmations,pol.fusion_target,q.fusion_score,int(pol.fusion_target)*int(pol.fusion_points),pol.fusion_points],14)
		txt(body,"这里不授予原普通星、战力、仙兽、内丹、官职、装备或奖励。规则只冻结此宠，修改参数不重算旧登记。",13)
		if not q.enabled:txt(body,"默认关闭。参数工作台 local_cultivation_rating.enabled 可显式开启。",13)
		enroll_btn=button(body,"登记此真实个体（冻结本机规则）" if not q.enrolled else "此宠已登记",request);enroll_btn.name="CultivationEnroll";enroll_btn.disabled=not q.can_enroll or not context_ok()
	button(body,"本机灵纹淬养（非原飞升；独立材料）",open_tempering).name="TemperingEntry"
	if feedback!="":txt(body,feedback,13)
	button(body,"返回幻化",queue_free)
func request()->void:
	if not alive():feedback="档位暂不可写或来源已变；请确认已退出其他实例后重试。";rebuild();return
	pending=model.view(host.profile,key)
	if not pending.get("can_enroll",false):feedback="当前不能新登记";pending={};rebuild();return
	confirm.dialog_text="只冻结该UID的独立本机进度规则。已有真实课堂与战斗收据可读；过去的融合历练标量不补计。登记不收费、不授予任何星级、战力或奖励。"
	confirm.popup_centered(Vector2i(510,185))
func commit()->void:
	var q=pending;pending={}
	if not alive():feedback="角色、档位或来源已变，未登记。";rebuild();return
	# Refresh the exact original source on confirmation, not only the UI cache.
	model.setup(source,host.growth.initials)
	var r=model.enroll(host.profile,q,host._commit_mode_candidate.bind("pets",source))
	feedback=str(r.message);rebuild()

func open_tempering()->void:
	if not context_ok() or get_node_or_null("PetTemperingWindow")!=null:return
	var w=preload("res://app/pet_tempering_window.gd").new()
	add_child(w);w.setup(host,key)
