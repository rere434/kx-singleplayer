extends VBoxContainer
signal back_requested
const Model=preload("res://game/stone_xp_exchange.gd")
var svc=Model.new();var profile:Dictionary;var here:Callable;var writer:Callable
var native_frame=false
var ticket:=0;var info=Label.new();var output=Label.new();var ok=Button.new()
func setup(p:Dictionary,source:String,book,proof,site:Callable,save:Callable):
	profile=p;here=site;writer=save
	var art=preload("res://app/npc_dialog_art.gd").new();art.setup(source);var tex=art.tex("bg")
	if tex!=null:
		var bg=TextureRect.new();bg.top_level=false;bg.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);bg.texture=tex;bg.stretch_mode=TextureRect.STRETCH_SCALE;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
		# Add to a plain overlay Control, not the VBox flow. Its width/height follows the page.
		var layer=Control.new();add_child(layer);layer.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(bg);layer.show_behind_parent=true;resized.connect(func():bg.size=size);bg.size=size;native_frame=true
		info.add_theme_color_override("font_color",Color("#653721"));output.add_theme_color_override("font_color",Color("#653721"))
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(info)
	var ready=svc.open(source,book,proof)
	var grid=GridContainer.new();grid.columns=2;add_child(grid)
	var cfg=Model.rules()
	for pair in [[Model.BLOOD,"person"],[Model.BLOOD,"yuan"],[Model.WHITE,"person"],[Model.WHITE,"yuan"]]:
		var b=Button.new();b.text="%s换%s经验"%[Model.LABEL[pair[0]],"人物" if pair[1]=="person" else "元婴"];grid.add_child(b);b.pressed.connect(ask.bind(pair[0],pair[1]))
		b.disabled=not ready or cfg.is_empty() or not cfg.get("enabled",false) or (not cfg.get("guide_mode",false) and pair!=[Model.BLOOD,"person"])
		if b.disabled:b.tooltip_text="此来源或所选规则尚未开放该分支。"
	output.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(output);ok.text="确认支付裸石并易气";add_child(ok);ok.hide();ok.pressed.connect(pay)
	var leave=Button.new();leave.text="离开";add_child(leave);leave.pressed.connect(func():back_requested.emit())
	refresh();output.text="先选对象与石种，核对消耗和可获经验。不会消耗经验球；不发官职返还。" if ready else "原目标、石料或表格未完整核实，入口只读。"
func refresh():
	var cfg=Model.rules();var d=svc.allowance(profile)
	if cfg.is_empty() or d.is_empty():info.text="易气记录或设置无法核验。";return
	var cap=2 if cfg.guide_mode else 1
	info.text="易灵君 · %s\n血脂：今日已用%d/%d；白碧：%s。四个分支共用本人额度。"%["官网指南模式" if cfg.guide_mode else "5670保守模式（只收血脂石换人物经验）",int(d.blood),cap,"本月已用%d/1"%int(d.white) if cfg.guide_mode else "未开放"]
func ask(id:String,target:String):
	ticket=0;ok.hide();var q=svc.quote(profile,id,target,here);output.text=q.message
	if q.ok:ticket=q.token;ok.show()
func pay():
	var q=svc.commit(profile,ticket,here,writer);ticket=0;ok.hide();refresh();output.text=q.message
func revoke():svc.cancel();here=Callable();writer=Callable();ticket=0
