extends Window
## Original quality/level concepts from the actual tool table and official
## screenshots; local processor is explicit, not a recovered original NPC.
const P=preload("res://game/production_tools.gd")
const INK=Color("#622c1b")
var host
var body:VBoxContainer
var confirm:ConfirmationDialog
var pending={}
func setup(h)->void:
	host=h;name="ProductionToolWindow";title="生产工具 · 原品级与等级"
	size=Vector2i(610,420);min_size=size;unresizable=true;transient=true;exclusive=true
	close_requested.connect(queue_free)
	var panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sty=StyleBoxFlat.new();sty.bg_color=Color("#f1d6b4");sty.border_color=Color("#966244");sty.set_border_width_all(2);sty.set_corner_radius_all(6)
	sty.content_margin_left=12;sty.content_margin_right=12;sty.content_margin_top=10;sty.content_margin_bottom=10
	panel.add_theme_stylebox_override("panel",sty);add_child(panel)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;panel.add_child(scroll)
	body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(body)
	confirm=ConfirmationDialog.new();confirm.title="核对同一原工具升级";confirm.ok_button_text="确认升级";confirm.cancel_button_text="取消"
	confirm.confirmed.connect(commit);confirm.canceled.connect(func():pending={});add_child(confirm)
	rebuild();popup_centered()
func txt(s:String,fs:int=15)->void:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",INK);l.add_theme_font_size_override("font_size",fs);body.add_child(l)
func rebuild():
	for c in body.get_children():body.remove_child(c);c.queue_free()
	txt("生产工具改良 / 等级锻造",22)
	txt("原110件工具资料，保持同一实物；本机加工点办理（不冒称原NPC）。等级本机银，品质实际白碧石×1。请先清空车载原料。",14)
	var p=host.app.profile;var m=host.model.production
	if not host.model.production_ready:txt("原工具升级谱未通过；保留基础工具。");return
	txt("现有银两 %d / 白碧石 %d（人物装备背包已有材料入口）"%[int(p.gold),int(p.inventory.get(P.STONE,0))])
	for kind in P.FAMILIES:
		var held=P.hold(p,kind)
		if not m.rows.has(held):
			txt("未持有 "+{"811":"铁镐","812":"铁斧","840":"运输车"}[kind]);continue
		var r=m.rows[held]
		txt("%s　Lv%d　%s　%s"%[r.name,int(r.level),P.QUALITY[int(r.quality)],("原载重%d"%int(r.capacity)) if kind=="840" else ("原采集效果%d"%int(r.effect))],18)
		if kind!="840":
			var info=host.model.profession_tool(p,kind,int(r.req))
			txt(str(info.get("notice",info.get("message","原工具职业条件待核。"))),13)
		var buttons=HBoxContainer.new();body.add_child(buttons)
		for op in ["level","quality"]:
			var to=m.edge(held,op);var btn=Button.new();btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			btn.name="Tool"+kind+op
			var q=host.model.upgrade_quote(p,kind,op)
			if to=="":
				btn.text="已达原等级上限" if op=="level" else "已达原品级上限"
			else:
				var v=m.rows[to]
				var cost=P.fee(r.price,v.price,int(m.settings.level_fee_pct),int(host.model.settings.price_divisor))
				btn.text=("升Lv%d（本机%d银）"%[int(v.level),cost] if op=="level" else "升%s（白碧石1）"%P.QUALITY[int(v.quality)])+" → "+str(v.capacity if kind=="840" else v.effect)
			btn.disabled=not q.ok or not host._at(host.shop);btn.tooltip_text=str(q.get("message","同一原工具UID保留"))
			btn.pressed.connect(request.bind(kind,op));buttons.add_child(btn)
	if host.message!="":txt(host.message,13)
	var back=Button.new();back.text="关闭";back.pressed.connect(queue_free);body.add_child(back)
func request(kind:String,op:String):
	if not host._at(host.shop) or not host.app._wild_slot_current():return
	pending=host.model.upgrade_quote(host.app.profile,kind,op)
	if not pending.get("ok",false):host.message=str(pending.message);pending={};rebuild();return
	var q=pending
	confirm.dialog_text="原%s（%s Lv%d）→ %s（%s Lv%d）；%s。真实消耗%s，保留同时唯一的生产工具UID，不进入人物装备槽。确认继续？"%[q.source_tool.name,P.QUALITY[int(q.source_tool.quality)],int(q.source_tool.level),q.target_tool.name,P.QUALITY[int(q.target_tool.quality)],int(q.target_tool.level),("载重%d→%d"%[int(q.source_tool.capacity),int(q.target_tool.capacity)]) if kind=="840" else ("采集效果%d→%d"%[int(q.source_tool.effect),int(q.target_tool.effect)]),("白碧石1" if q.stone==1 else "%d单机银"%int(q.fee))]
	if q.has("profession"):confirm.dialog_text+="\n"+str(q.profession.notice)
	if q.old.is_empty():confirm.dialog_text+=" 旧基础工具首次登记独立本机UID，不另发工具。"
	confirm.popup_centered(Vector2i(520,225))
func commit():
	var q=pending;pending={}
	host._upgrade_paid(q);rebuild()
