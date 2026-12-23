extends VBoxContainer
## Explicit local preparation window; the original screenshot of the
## thunder-filled arena is not used as any game asset or fake scene.
signal start_requested(mode:String)
signal back_requested
const Trial=preload("res://game/disaster_trial.gd")
var plan=Trial.new()
var report:TextEdit
var status:Label
var original_btn:Button
var practice_btn:Button
func label_(parent:Node,t:String,sz:int=15)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func button_(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=34;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(cb);parent.add_child(b);return b
func setup(base:String,p:Dictionary):
	name="DisasterPracticePage";size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"九战预演 · 单机无奖",24);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button_(top,"返回资源台",func():back_requested.emit())
	status=label_(self,"正式天劫仍锁定；九战仅供本机练习，不完成修真、不消耗机会、不记待飞升或胜场。")
	var summary=label_(self,"");summary.add_theme_color_override("font_color",Color("#ffda9d"))
	var actions=HFlowContainer.new();actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(actions)
	original_btn=button_(actions,"开始原候选九战预演",func():start_requested.emit("original"));original_btn.name="OriginalDisasterPractice"
	practice_btn=button_(actions,"开始本机九战演武",func():start_requested.emit("practice"));practice_btn.name="ReplacementDisasterPractice"
	original_btn.disabled=true;practice_btn.disabled=true
	report=TextEdit.new();report.name="NineWaveSourceReport";report.editable=false;report.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;report.size_flags_vertical=Control.SIZE_EXPAND_FILL;report.size_flags_horizontal=Control.SIZE_EXPAND_FILL;report.custom_minimum_size.y=175;add_child(report)
	var r=plan.prepare(base)
	original_btn.disabled=not plan.verified_rosters.has("original");practice_btn.disabled=not plan.verified_rosters.has("practice")
	if plan.cfg.is_empty() or not plan.cfg.get("enabled",false):status.text=str(r.message);report.text="规则关闭或无效。";return
	var meter="各存活队员最大生命" if plan.cfg.lightning_basis=="max" else "各存活队员当前生命"
	var reset="保留生者/死者当前生命法力" if plan.cfg.between_waves=="carry" else "只回满活体生命法力"
	summary.text="人物 %s　｜　雷击基数：%s　｜　波间：%s"%[str(p.get("created_role",{}).get("name","正式档")),meter,reset]
	var lines=PackedStringArray()
	lines.append("原指南九战数量、雷击比例已核；每单位分配、敌三类数值、原候选排列为本机配置；非原天劫地图与雷电特效。\n既有出征本人宠随队，不借宠、不开元婴换身；新场清临时状态，倒地不会凭空复起。")
	lines.append("\n原候选模式： "+("六种原外键与实际模型、贴图、基础动作已核" if not original_btn.disabled else "缺件，不能启动。"))
	lines.append("本机替代模式： "+("用六种本机已核实际原身体，而非天兵天王" if not practice_btn.disabled else "缺足够不同原身体，不能启动。"))
	for name in plan.verified_rosters:
		var names=[]
		for row in plan.verified_rosters[name]:names.append(str(row.name))
		lines.append("%s实际来源：%s"%[Trial.MODES[name],"、".join(names)])
	lines.append("\n【九波固定比例与数量】")
	for i in 9:
		var row="%d / 9　雷击 %d%%　敌 %d　原指南：%d兵(5★)"%[i+1,Trial.Source.LIGHTNING[i],Trial.slot_count(i),Trial.Source.SOLDIERS[i]]
		if Trial.Source.KINGS[i]>0:row+=" + %d王(%d★)"%[Trial.Source.KINGS[i],Trial.Source.KING_STARS[i]]
		if i==8:row+=" + 李靖"
		if plan.verified_rosters.has("practice"):
			var n=[]
			for e in plan.wave_roster("practice",i):
				if not e.name in n:n.append(e.name)
			row+="　（演武："+ "、".join(n)+"）"
		lines.append(row)
	if not plan.missing.is_empty():
		lines.append("\n【原候选/本机替代的未核材料】")
		for m in plan.missing:lines.append(str(m))
	report.text="\n".join(lines)
