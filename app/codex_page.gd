extends VBoxContainer
## Local-only atlas, keyed by what its own catalog calls PID. It supplies no default model binding.
var rows:Array=[]
var filtered:Array=[]
var page:=0
const PAGE:=16
var search:LineEdit
var category:OptionButton
var map_filter:OptionButton
var office_filter:OptionButton
var local_star_rows:Dictionary={}
var local_star_issue:String=""
var list:ItemList
var detail:RichTextLabel
var page_label:Label
var status:Label
const EggRoutes=preload("res://game/codex_egg_routes.gd")
var route_root="";var route_index="";var route_stamp=""
var route_btn:Button;var route_status:Label;var route_service
const Worker=preload("res://app/codex_route_worker.gd")
var route_job
var current_idx=-1
func _request_routes():
	if route_root=="" or route_job!=null or not is_inside_tree():return
	var owner_=get_tree().root;var worker=owner_.get_node_or_null("CodexAcquisitionWorker")
	if worker==null:
		worker=Worker.new();worker.name="CodexAcquisitionWorker";owner_.add_child(worker)
	if not worker is Worker:route_status.text="本机核对服务未就绪；可继续查宝典。";return
	route_service=null
	var err=worker.request(route_root,route_index,route_stamp)
	if err!=OK:
		route_status.text="另一份导入目录正在核对；完成后再点，不混用旧数据。" if err==ERR_BUSY else "未能启动只读核对；原宝典可照常查阅。"
		if current_idx>=0:_selected(current_idx)
		return
	route_job=worker
	worker.finished.connect(_routes_ready,CONNECT_ONE_SHOT)
	route_btn.disabled=true;route_status.text="正在核对本机来源，可直接离开宝典；稍后重开可继续同一次核对。"
	if current_idx>=0:_selected(current_idx)
func _routes_ready(ok:bool,found):
	route_job=null
	if not is_inside_tree() or is_queued_for_deletion():return
	route_btn.disabled=false
	if not ok or found.stamp!=route_stamp:
		route_status.text=found.message if not ok else "宝典文件已更换。请重开宝典，旧页面不配新渠道。"
		route_service=null
	else:
		route_service=found;route_status.text="已核本机来源；切换物种即可看获取路线，不会自动购买。"
	if current_idx>=0:_selected(current_idx)
func _exit_tree():
	if is_instance_valid(route_job) and route_job.finished.is_connected(_routes_ready):route_job.finished.disconnect(_routes_ready)
	route_job=null
var data_meta:Dictionary={}
func _label(t:String,p:int)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",p);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return n
func setup(path:String="user://kx_codex/catalog.json",local_source:String="")->void:
	route_root=local_source;route_index=path;set_process(false)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	add_child(_label("幻兽宝典　｜　离线资料",28))
	add_child(_label("资料来自官网宝典，不代表你已捕获这些幻兽。PID 是宝典编号，不是模型号。",16))
	status=_label("",14);add_child(status)
	var handle=FileAccess.open(path,FileAccess.READ)
	if not handle:
		status.text="还没有本机宝典。用 Prepare-Local.cmd 的 --codex 参数指定你的原 Excel 或 CSV 合集，然后重开此页。";return
	if handle.get_length()>24*1024*1024:status.text="索引超出 24 MiB 安全上限，未加载。";return
	var raw=handle.get_buffer(handle.get_length());route_stamp=EggRoutes.P.digest(raw)
	var j:=JSON.new()
	if j.parse(raw.get_string_from_utf8())!=OK or not j.data is Dictionary or j.data.get("schema","")!="kx.codex/1" or not j.data.get("pets") is Array:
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
	_load_star_index(path)
	var bar=HBoxContainer.new();add_child(bar)
	search=LineEdit.new();search.placeholder_text="输入名称或 PID";search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(search)
	category=OptionButton.new();category.add_item("全部类别");var cats:Array=[]
	for p in rows:
		var cat=str(p.get("category",""));if cat!="" and not cat in cats:cats.append(cat)
	cats.sort()
	for c in cats:category.add_item(c)
	bar.add_child(category)
	map_filter=_build_filter(bar,"全部地图","maps");office_filter=_build_filter(bar,"全部官职","office")
	search.text_changed.connect(func(_x):_filter());category.item_selected.connect(func(_i):_filter())
	var routebar=HBoxContainer.new();add_child(routebar);route_btn=Button.new();route_btn.name="CheckLocalEggRoutes";route_btn.text="核对本机获取渠道";routebar.add_child(route_btn);route_btn.disabled=route_root=="";route_btn.pressed.connect(_request_routes)
	route_status=_label("请先选择自己的客户端资料目录。" if route_root=="" else "点此核对获得途径；只读，不会发宠或消费。",13);routebar.add_child(route_status)
	var split=HSplitContainer.new();split.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(split)
	list=ItemList.new();list.custom_minimum_size=Vector2(320,230);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;split.add_child(list);list.item_selected.connect(_selected)
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail.custom_minimum_size.x=270;split.add_child(detail)
	var nav=HBoxContainer.new();add_child(nav)
	for delta in [-1,1]:
		var b=Button.new();b.text="上一页" if delta<0 else "下一页";b.pressed.connect(func():_move(delta));nav.add_child(b)
	page_label=_label("",14);nav.add_child(page_label);_filter()
func _build_filter(host:Node,caption:String,key:String)->OptionButton:
	var f=OptionButton.new();f.add_item(caption);f.set_item_metadata(0,"");var choices:Dictionary={}
	for row in rows:
		var v=row.get(key)
		if v is Array:
			for ent in v:
				if not str(ent).strip_edges().is_empty():choices[str(ent)]=true
		elif v is String and not v.strip_edges().is_empty():choices[v]=true
	var keys=choices.keys();keys.sort()
	for k in keys:f.add_item(k);f.set_item_metadata(f.item_count-1,k)
	f.add_item("未列");f.set_item_metadata(f.item_count-1,"__unset__")
	f.item_selected.connect(func(_i):_filter());host.add_child(f);return f
func _matches(value:Variant,criterion:String)->bool:
	if criterion=="":return true
	if criterion=="__unset__":return value==null or (value is String and value=="") or (value is Array and value.is_empty())
	return criterion in value if value is Array else value==criterion
func _load_star_index(base:String)->void:
	# Read a single expected bounded companion table in this locally selected snapshot.
	# Never open links found in the workbook and never blindly follow paths from JSON.
	var desc=data_meta.get("tables",{}).get("星级速查",{})
	var rel=str(desc.get("file",""))
	var parts=rel.split("/")
	if parts.size()!=2 or not parts[0].begins_with("snapshot-") or parts[1]!="table-03.jsonl":
		local_star_issue="未带星级速查明细";return
	var token=parts[0].trim_prefix("snapshot-")
	if token.length()!=32 or not token.is_valid_hex_number(false):
		local_star_issue="星级表路径无效";return
	var dir=DirAccess.open(base.get_base_dir())
	if dir==null or dir.is_link(parts[0]):local_star_issue="星级表目录未找到／不读符号链接";return
	var inner=DirAccess.open(base.get_base_dir().path_join(parts[0]))
	if inner==null or inner.is_link(parts[1]):local_star_issue="星级文件未找到／不读符号链接";return
	var f=FileAccess.open(base.get_base_dir().path_join(rel),FileAccess.READ)
	if f==null or f.get_length()>4*1024*1024:local_star_issue="星级资料缺失或超过上限";return
	var out:Dictionary={};var count=0
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.is_empty():continue
		var row=JSON.parse_string(line)
		if not row is Dictionary or not row.get("values") is Dictionary:local_star_issue="星级表行格式不符";return
		var v:Dictionary=row.values;var pid=str(v.get("PID",""));var star=str(v.get("星级",""));var names=str(v.get("该星级全部技能",""))
		if not pid.is_valid_int() or not star.is_valid_int() or star.to_int()<0 or count>=25000:local_star_issue="星级表键值或行数错误";return
		if not out.has(pid):out[pid]={}
		if out[pid].has(star):local_star_issue="同一幻兽有重复星级";return
		out[pid][star]=names;count+=1
	if count!=int(desc.get("rows",-1)):local_star_issue="星级表与目录行数不一致";return
	local_star_rows=out
func _filter()->void:
	filtered=[];page=0
	var query:=search.text.strip_edges().to_lower()
	var cat:=category.get_item_text(category.selected) if category.selected>0 else ""
	for p in rows:
		if cat!="" and str(p.get("category",""))!=cat:continue
		if not _matches(p.get("maps",[]),str(map_filter.get_selected_metadata())) or not _matches(p.get("office"),str(office_filter.get_selected_metadata())):continue
		if query!="" and not query in (str(p.name)+" "+str(int(p.pid))).to_lower():continue
		filtered.append(p)
	_redraw()
func _move(n:int)->void:
	page=clampi(page+n,0,maxi(0,ceili(float(filtered.size())/PAGE)-1));_redraw()
func _redraw()->void:
	list.clear();detail.text="";current_idx=-1;var first:=page*PAGE
	for idx in range(first,mini(first+PAGE,filtered.size())):
		var p=filtered[idx];list.add_item("%03d  %s  ·  %s" % [int(p.pid),str(p.name),str(p.get("category",""))])
	page_label.text="第 %d / %d 页，共 %d 只"%[page+1,maxi(1,ceili(float(filtered.size())/PAGE)),filtered.size()]
	if list.item_count>0:list.select(0);_selected(0)
func _selected(index:int)->void:
	var which:=page*PAGE+index;if which<0 or which>=filtered.size():return
	current_idx=index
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
	var maps=p.get("maps",[])
	text_s+="\n\n属性类别：%s　内丹：%s\n官职：%s　飞升神技：%s"%[_known(p.get("attribute_category")),_known(p.get("core_category")),_known(p.get("office")),_known(p.get("god_skill"))]
	text_s+="\n地图："+("、".join(maps) if maps is Array and not maps.is_empty() else "未列")+"　／　出现时间："+_known(p.get("appearance_time"))
	text_s+="\n捕捉／蛋宠地点："+_known(p.get("capture"))+"\n形态 %s　形态/动作记录 %s"%[_known(p.get("shape_count")),_known(p.get("form_action_count"))]
	if route_job==null and route_service!=null:text_s+="\n\n"+str(route_service.describe(p).text)
	text_s+="\n\n星级技能　（资料，不代表已习得）"
	var nodes:Dictionary=local_star_rows.get(str(int(p.pid)),{})
	if nodes.is_empty():text_s+="\n"+(local_star_issue if not local_star_issue.is_empty() else "未列")
	else:
		var ordered=nodes.keys();ordered.sort_custom(func(a,b):return int(a)<int(b))
		for st in ordered:text_s+="\n★ "+str(st)+"　"+_known(nodes[st])
	detail.text=text_s
func _known(v:Variant)->String:
	return "未列" if v==null or str(v).strip_edges()=="" else str(v)
