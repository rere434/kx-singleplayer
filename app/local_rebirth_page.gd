extends VBoxContainer
## No full original passive-rebirth screenshot was proven. Original text
## and historic NPC dialogue colors inform this explicitly local page only.
signal back_requested
signal refresh_requested
signal battle_requested
signal config_requested
signal root_requested
const R=preload("res://game/local_rebirth.gd")
var profile:Dictionary
var source=""
var writer:Callable
var status:Label
var confirm:ConfirmationDialog
var op=""
var before={}
func label_(parent:Node,txt:String,sz:int=16)->Label:
	var l=Label.new();l.text=txt;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func btn_(parent:Node,txt:String,cb:Callable)->Button:
	var b=Button.new();b.text=txt;b.custom_minimum_size.y=38;b.pressed.connect(cb);parent.add_child(b);return b
func note(parent:Node,text:String):
	var pc=PanelContainer.new();var box=StyleBoxFlat.new();box.bg_color=Color("#f5dbb3");box.border_color=Color("#c58c76");box.set_corner_radius_all(8);box.set_border_width_all(2);box.content_margin_top=12;box.content_margin_bottom=12;box.content_margin_left=12;box.content_margin_right=12;pc.add_theme_stylebox_override("panel",box);parent.add_child(pc)
	var l=label_(pc,text,18);l.add_theme_color_override("font_color",Color("#784329"))
func setup(p:Dictionary,base:String,w:Callable,host_ready:bool):
	name="LocalRebirthPage";profile=p;source=base;writer=w;add_theme_constant_override("separation",9)
	var row=HBoxContainer.new();add_child(row);var tit=label_(row,"兵解历练 · 明确本机恢复",25);tit.size_flags_horizontal=SIZE_EXPAND_FILL
	if not R.locked(p):btn_(row,"返回资源台",func():back_requested.emit())
	btn_(row,"查看单机参数",func():config_requested.emit());btn_(row,"重新选择原资源目录",func():root_requested.emit())
	status=label_(self,"当前未授权原完整转世机制；本机恢复与原晋升明确分开。")
	confirm=ConfirmationDialog.new();add_child(confirm);confirm.name="RebirthConfirm";confirm.confirmed.connect(_commit)
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;add_child(sc);var area=VBoxContainer.new();area.size_flags_horizontal=SIZE_EXPAND_FILL;area.add_theme_constant_override("separation",9);sc.add_child(area)
	note(area,"真实旧天劫失败后，原证支持临时回1重修、元婴暂隐、前世关系与历练所得分离。当前本机规则不自动赠仙阶、自由点、法宝或经验；缺原完整限制及旧原地图，不冒充原服务端。")
	if not host_ready:status.text="原资料尚未核完、原档锁定或经验源不符。已有封存前世保持；未写、不逃出临时体。";return
	var st=R.status(p,base);var cfg=R.settings()
	if not st.ok:status.text=st.message;return
	if st.active.is_empty():
		var f=R.failure(p,base)
		if not f.ok:status.text=f.message;return
		label_(area,"实际原档：%s · 原失败目标%d · 真失败第%d场 · 旧人物%d级，真实旧元婴/装备/幻兽不改。"%[p.created_role.name,f.target,f.record.waves.size(),int(p.level)],18)
		label_(area,"原当前目标阶 realize_level 原列=%d；它只是5670原字段，而非已证完整顿悟门槛。默认本机明确70级（可配）；2009历史20及旧直接飞升规则不套用。"%int(f.source.realize_hint))
		label_(area,"已完整归档的真实旧败恢复：%d 次。本次是同一失败的独立恢复入口，不是获得当前目标仙阶。"%st.history.size())
		var b=btn_(area,"确认开始本机兵解（临时1级）",func():ask("begin","真实前世原人物及全部原账将严格封存。独立1级历练不使用前世元婴、旧装备、已学技能、旧宠；真实参加战斗才得独立经验。达到当前本机门槛并单独确认回复真身，原失败记录仍归档。不授仙阶/物资/点数。"));b.name="BeginRebirth";b.disabled=cfg.is_empty() or not cfg.enabled or not cfg.allow_local
		if b.disabled:status.text="严格默认关闭。只有在开发参数 local_rebirth 明确允许本机恢复，才可开始真实独立历练。"
	else:
		var a=st.active;var ready=int(a.level)==int(a.policy.target_level);var matching=not cfg.is_empty() and cfg.enabled and cfg.allow_local and R.digest(cfg)==R.digest(a.policy)
		var title_row=HBoxContainer.new();area.add_child(title_row)
		var native=preload("res://runtime/native_rebirth_icon.gd").read_exact(base)
		if native.ok:
			var pic=TextureRect.new();pic.name="OriginalRebirthMarker";pic.texture=native.texture;pic.custom_minimum_size=Vector2(22,22);pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.size_flags_vertical=SIZE_SHRINK_CENTER;pic.tooltip_text="实际原人物装备窗兵解标志（原22px，非原完整历练窗）。";title_row.add_child(pic)
		label_(title_row,"当前临时真身：%s ・ %d级（独立XP %d/%d，目标%d级）"%[p.created_role.name,int(a.level),int(a.xp),int(a.policy.xp_per_level),int(a.policy.target_level)],23)
		label_(area,"已真实独立胜利%d次，每次本机经验%d；临时经验/战斗进度可冷读，没有普通胜场、掉落、灵石、贡献、银两或成就。"%[a.battles.size(),int(a.policy.xp_per_win)],16)
		label_(area,"前世只读封存：原人物%d级、元婴%d级、旧阶%d；所有同UID物品与幻兽、原学课、原实际失败收据均未改变。"%[int(p.level),int(p.local_yuanying.level),int(a.old_rank)])
		label_(area,"冻结参数不可在本轮中途换。恢复参数/原资源后可从当前真胜继续，不会显式关闭规则就逃回前世。")
		var start=btn_(area,"开始本机兵解历练斗法",func():battle_requested.emit());start.name="RebirthBattle";start.disabled=not matching or ready
		var restore=btn_(area,"确认回复真身（仅恢复失败前）",func():ask("restore","仅恢复已封存的原本人状态、原先合法的旧仙阶与已有元婴等；旧败归档。首飞回真正凡人可重试，后阶同一已消费令盘仍保UID、恢复ready。不会自动飞升、发任何点或材料。"));restore.name="RestoreRebirth";restore.disabled=not ready or not matching
		status.text="本轮真实独立历练已达门槛；待本人确认回复真身。" if ready and matching else ("正在独立回1历练，真实胜后请保存本次经验。" if matching else "本机恢复当前关闭或与本轮冻结参数不符；保持临时状态，只能恢复原冻结参数。")
func ask(k:String,txt:String):
	op=k;before=profile.duplicate(true);confirm.title="真实兵解本机确认";confirm.dialog_text=txt;confirm.ok_button_text="确认";confirm.popup_centered(Vector2i(540,260))
func _commit():
	if op=="" or before!=profile or not writer.is_valid():op="";status.text="确认前实际档变化，未写。";return
	var k=op;op="";var r=R.begin_candidate(profile,source) if k=="begin" else R.restore_candidate(profile,source)
	if not r.ok:status.text=r.message;return
	var paid=writer.call(r.profile)
	if not paid is Dictionary or not paid.get("ok",false):status.text="真实写入失败，保留前世及独立真胜。";return
	profile.clear();profile.merge(r.profile,true);status.text=r.message;refresh_requested.emit()
