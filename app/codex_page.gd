extends VBoxContainer
## Local-only atlas, keyed by what its own catalog calls PID. It supplies no default model binding.
var rows:Array=[]
var filtered:Array=[]
var page:=0
const PAGE:=16
var search:LineEdit
var category:OptionButton
var list:ItemList
var detail:RichTextLabel
var page_label:Label
var status:Label
var data_meta:Dictionary={}
func _label(t:String,p:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",p);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return n
func setup(path:String="user://kx_codex/catalog.json")->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	add_child(_label("幻兽宝典",30))
	add_child(_label("同一字段以宝典为准。PID 是图鉴编号，不是 3D 模型号。",16))
	status=_label("",14);add_child(status)
	var handle=FileAccess.open(path,FileAccess.READ)
	if not handle:
		status.text="还没有本机宝典。用 Prepare-Local.cmd 的 --codex 参数指定你的原 Excel 或 CSV 合集，然后重开此页。";return
	if handle.get_length()>24*1024*1024:status.text="索引超出 24 MiB 安全上限，未加载。";return
	var j:=JSON.new()
	if j.parse(handle.get_as_text())!=OK or not j.data is Dictionary or j.data.get("schema","")!="kx.codex/1" or not j.data.get("pets") is Array:
		status.text="这份本机索引格式不正确，未混入玩法。";return
	data_meta=j.data
	var ids:={}
	for p in j.data.pets:
		if not p is Dictionary or not p.has("pid") or str(p.get("name","")).strip_edges().is_empty() or not p.get("initial") is Dictionary:
			status.text="条目字段不完整，未启用该索引。";rows.clear();return
		var key:=str(int(p.pid))
		if ids.has(key):status.text="有重复 PID，未启用该索引。";rows.clear();return
		ids[key]=true; rows.append(p)
	if rows.size()!=int(j.data.get("pet_count",-1)):status.text="条目数与索引不符，未启用。";rows.clear();return
	rows.sort_custom(func(a,b):return int(a.pid)<int(b.pid))
	status.text="本机宝典：%d 只。未列项保留为空，不是 0。" % rows.size()
	var bar=HBoxContainer.new();add_child(bar)
	search=LineEdit.new();search.placeholder_text="输入名称或 PID";search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(search)
	category=OptionButton.new();category.add_item("全部类别");var cats:Array=[]
	for p in rows:
		var cat=str(p.get("category",""));if cat!="" and not cat in cats:cats.append(cat)
	cats.sort()
	for c in cats:category.add_item(c)
	bar.add_child(category);search.text_changed.connect(func(_x):_filter());category.item_selected.connect(func(_i):_filter())
	var split=HSplitContainer.new();split.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(split)
	list=ItemList.new();list.custom_minimum_size=Vector2(320,230);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(list);list.item_selected.connect(_selected)
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail.custom_minimum_size.x=270;split.add_child(detail)
	var nav=HBoxContainer.new();add_child(nav)
	for delta in [-1,1]:
		var b=Button.new();b.text="上一页" if delta<0 else "下一页";b.pressed.connect(func():_move(delta));nav.add_child(b)
	page_label=_label("",14);nav.add_child(page_label);_filter()
func _filter()->void:
	filtered=[];page=0
	var query:=search.text.strip_edges().to_lower()
	var cat:=category.get_item_text(category.selected) if category.selected>0 else ""
	for p in rows:
		if cat!="" and str(p.get("category",""))!=cat:continue
		if query!="" and not query in (str(p.name)+" "+str(int(p.pid))).to_lower():continue
		filtered.append(p)
	_redraw()
func _move(n:int)->void:
	page=clampi(page+n,0,maxi(0,ceili(float(filtered.size())/PAGE)-1));_redraw()
func _redraw()->void:
	list.clear();detail.text="";var first:=page*PAGE
	for idx in range(first,mini(first+PAGE,filtered.size())):
		var p=filtered[idx];list.add_item("%03d  %s  ·  %s" % [int(p.pid),str(p.name),str(p.get("category",""))])
	page_label.text="第 %d / %d 页，共 %d 只"%[page+1,maxi(1,ceili(float(filtered.size())/PAGE)),filtered.size()]
	if list.item_count>0:list.select(0);_selected(0)
func _selected(index:int)->void:
	var which:=page*PAGE+index;if which<0 or which>=filtered.size():return
	var p=filtered[which];var text_s="%s\nPID %d　·　%s\n\n初始属性区间（不是成长率）\n"%[p.name,int(p.pid),str(p.get("category",""))]
	var titles={"hp":"生命","mp":"法力","attack":"攻击","defense":"防御","agility":"敏捷","luck":"幸运"}
	for k in titles:
		var v=p.initial.get(k)
		var lo="未列";var hi="未列"
		if v is Dictionary:
			if v.get("min")!=null:lo=str(int(v.min))
			if v.get("max")!=null:hi=str(int(v.max))
		text_s+="%s：%s ～ %s\n"%[titles[k],lo,hi]
	text_s+="\n外观绑定："+("未核实；不按名称或编号猜测" if p.get("model_id")==null else str(p.model_id))
	detail.text=text_s
