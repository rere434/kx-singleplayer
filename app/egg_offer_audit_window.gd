extends Window
## New offline diagnostic, not a purported original UI, shop, or account feature.
const A=preload("res://game/egg_offer_audit.gd")
const Shell=preload("res://app/egg_direct_window.gd")
const FamilyEvidence=preload("res://game/egg_family_evidence.gd")
var families=FamilyEvidence.new()
var audit=A.new()
var ready_report=false
var t:Thread
var pending=""
var query:LineEdit
var filter:OptionButton
var list:ItemList
var status:Label
var info:Label
var inspect:Button
var selected=""
var ids=[]
var bodies={}
var filters=["全部","可购买","未可购买","无显式或经核物种桥","有原工坊外键","人工复核映射","两表价格不合","原表零价","仅原限制卡住","原头像未核","六维未核","原体或动作缺件","九件文件齐全","不可判断原体","含任一原物品限制","分系已核","分系未核"]
func label(parent,s:String)->Label:
	var b=Label.new();b.text=s;b.add_theme_color_override("font_color",Shell.INK);parent.add_child(b);return b
func open(source_model):
	title="本机蛋目录 · 只读资料核对";size=Vector2i(840,540);min_size=Vector2i(580,390);transient=true;exclusive=true;close_requested.connect(queue_free)
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",Shell.box(Color("#f9ead0"),10));add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body=VBoxContainer.new();panel.add_child(body)
	var head=label(body,"本机蛋目录核对  ·  不消费，不生成蛋，不改存档");head.add_theme_font_size_override("font_size",18)
	status=label(body,"正在核对本机原始购蛋名录、物品、物种和头像…");status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bar=HBoxContainer.new();body.add_child(bar);query=LineEdit.new();query.name="EggAuditSearch";query.placeholder_text="按原名、蛋号、物种号、外观搜索";query.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(query)
	filter=OptionButton.new();filter.name="EggAuditFilter";bar.add_child(filter);for name_ in filters:filter.add_item(name_)
	var split=HSplitContainer.new();split.size_flags_vertical=Control.SIZE_EXPAND_FILL;split.split_offset=310;body.add_child(split)
	list=ItemList.new();list.name="EggAuditList";list.custom_minimum_size.x=180;list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(list)
	var scroll=ScrollContainer.new();scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(scroll);var right=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(right)
	info=label(right,"载入后选择一枚蛋。");info.name="EggAuditEvidence";info.custom_minimum_size.x=230;info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inspect=Button.new();inspect.text="实际核验此原体与七动作";inspect.disabled=true;right.add_child(inspect)
	var back=Button.new();back.text="关闭核对窗";back.pressed.connect(queue_free);body.add_child(back)
	query.text_changed.connect(func(_x):redraw());filter.item_selected.connect(func(_i):redraw());list.item_selected.connect(func(i):selected=list.get_item_metadata(i);show_evidence());inspect.pressed.connect(check_body)
	families.prepare(source_model)
	popup_centered();t=Thread.new()
	if t.start(Callable(audit,"build").bind(A.snapshot(source_model)))!=OK:t=null;status.text="无法启动只读核对线程。";return
	set_process(true)
func _process(_d):
	if t==null or t.is_alive():return
	var result=t.wait_to_finish();t=null
	if pending!="":
		bodies[pending]=str(result);pending="";show_evidence()
	else:
		ready_report=bool(result)
		if ready_report:redraw()
		else:status.text=audit.error if audit.error!="" else "未找到可识别的原名录。"
func _exit_tree():
	if t!=null and t.is_started():t.wait_to_finish()
	t=null
func matches(r)->bool:
	var q=query.text.strip_edges().to_lower()
	if q!="" and not (r.name+" "+r.id+" "+r.sid+" "+r.look).to_lower().contains(q):return false
	match filter.selected:
		1:return r.buy
		2:return not r.buy
		3:return r.link in ["none","ambiguous","unknown_source"]
		4:return r.link=="explicit"
		5:return r.link=="reviewed"
		6:return "price_diff" in r.tags
		7:return "zero" in r.tags
		8:return "limit_only" in r.tags
		9:return r.look!="" and not r.face
		10:return r.sid!="" and r.bounds.is_empty()
		11:return r.art=="missing"
		12:return r.art=="nine"
		13:return r.look==""
		14:return "limit" in r.tags
		15:return families.by_egg.has(r.id)
		16:return not families.by_egg.has(r.id)
	return true
func redraw():
	if not ready_report:return
	ids=[];list.clear();var buy=0
	for id in audit.rows:
		var r=audit.rows[id];if r.buy:buy+=1
		if matches(r):ids.append(id)
	for id in ids:
		var r=audit.rows[id];var i=list.add_item(("[%s]  "%("可购" if r.buy else "未开放"))+r.name+"  "+id)
		list.set_item_metadata(i,id)
	if selected not in ids:selected=ids[0] if not ids.is_empty() else ""
	if selected!="":list.select(ids.find(selected))
	status.text="原名录 %d 种 · 本机允许购买 %d 种 · 当前筛选 %d 种。此页为本次本机核对快照，不发宠。"%[audit.rows.size(),buy,ids.size()]
	if not audit.source_notes.is_empty():status.text+="\n"+" / ".join(audit.source_notes)
	show_evidence()
func show_evidence():
	inspect.disabled=true
	if selected=="" or not audit.rows.has(selected):info.text="没有符合条件的条目。";return
	var r=audit.rows[selected];var lines=["%s蛋   %s"%[r.name,r.id]]
	lines.append("原专用购蛋价：%s　物品表灵石价：%s"%[str(r.list_price) if r.list_price>=0 else "未核",str(r.item_price) if r.item_price>=0 else "未核"])
	lines.append("物种：%s（%s）　原双外观：%s"%[r.sid if r.sid!="" else "未确认",{"explicit":"工坊明示外键","reviewed":"逐项多源复核，非工坊外键","ambiguous":"外键冲突","none":"无已核桥","unknown_source":"整张桥表未读到"}[r.link],r.look if r.look!="" else "未确认"])
	var fr=families.by_egg.get(selected,{})
	if fr.is_empty():lines.append("并孵分系：未核。"+str(families.explanations.get(selected,"实际可持原蛋条件未齐；以下分开列出各项。")))
	else:
		lines.append("并孵分系：%s · 宝典PID %d。%s"%[fr.family,fr.pid,fr.basis])
		var why=families.admission_reason(selected);if why!="":lines.append(why)
	var stats=[];var labels=["生命","法力","攻击","防御","敏捷","幸运"]
	var keys=["hp","mp","atk","def","agi","luck"]
	for i in keys.size():
		var v=r.bounds.get(keys[i],[]);if v.size()==2:stats.append(labels[i]+" %d–%d"%[v[0],v[1]])
	lines.append("客户端初始上下限（不是成长率，不覆盖宝典）："+("；".join(stats) if not stats.is_empty() else "未核／占位"))
	lines.append("真实头像："+("已解码" if r.face else ("未能解码" if r.look!="" else "无可信外观，不猜")))
	if r.amount!="":lines.append("原物品字段 uAmountLimit="+r.amount+"（不能推算购买上限）")
	if not r.optional.is_empty():
		var category={"ordinary":"普通身份","riding":"坐骑储备","premium_hold":"较高价特殊候选"}.get(r.optional.kind,"未核")
		lines.append("本机可选补完："+category+"，原字段1并不证明限购。")
		if r.optional.mount!="0":lines.append("原坐骑配置线索 "+r.optional.mount+"，骑乘/特殊出征仍锁。")
		lines.append(r.optional.reason if r.optional.reason!="" else "已允许本机按人物/物种终身额度尝试购买；非原服规则。")
	if not r.limit_info.is_empty():lines.append("不同于普通支持项的原限制："+"，".join(r.limit_info))
	if not r.item_info.is_empty():lines.append("需留意的其他原物品字段："+"，".join(r.item_info))
	for tag in r.tags:lines.append("• "+A.EXPLAIN.get(tag,tag))
	if r.art=="missing":lines.append("预期本机相对目录 c3/monster/"+r.folder+"/ 下缺或不可读："+"、".join(r.missing))
	if r.art=="nine":
		lines.append(str(bodies.get(selected,"尚未在本页进行原体解析。")))
		inspect.disabled=t!=null or bodies.has(selected)
	info.text="\n".join(lines)
func check_body():
	if t!=null or selected=="" or audit.rows[selected].art!="nine":return
	pending=selected;inspect.disabled=true;info.text+="\n正在私下读取选中原体，不生成角色…";t=Thread.new()
	if t.start(Callable(audit,"inspect_body").bind(selected))!=OK:t=null;pending="";show_evidence()
