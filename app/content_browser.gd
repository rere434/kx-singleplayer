extends VBoxContainer
## External content cards. A seen row is not a playable/equippable mechanic.
const DB=preload("res://runtime/content_db.gd")
const KINDS=["equip","item","skill","status","text"]
const LABELS=["可识别装备/工具","全部物品","技能参数","技能状态","仅有技能说明"]
static var warm_index
var db
var external_root=""
var reused=false
var kind="equip"
var index_page=0
var selection=""
var progress:Label
var row_list:ItemList
var category:OptionButton
var query:LineEdit
var levels_box:OptionButton
var more:CheckBox
var icon_preview:TextureRect
var icon_note:Label
var desc:TextEdit
var previous:Button
var next:Button
var pager:Label
var _built=false
var _updated=false
var _level=1
var _note_cache={}
var _selected_data={}
func _label(s:String)->Label:
	var l=Label.new();l.text=s;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func _button(s:String,parent:Node,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.pressed.connect(cb);parent.add_child(b);return b
func _ready():_layout()
func setup(root_path:String,force:bool=false)->void:
	external_root=root_path
	_layout();reused=false;_updated=false
	if not force and warm_index!=null and warm_index.reusable_for(root_path):
		db=warm_index;reused=true
	else:
		warm_index=null;db=DB.new();db.start(root_path)

	_shadow("正在索引本机目录…");query.editable=false;category.disabled=true;progress.text="正在本机建立目录，不会写入原件。";set_process(true)
func _layout():
	if _built:return
	_built=true;size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var t=_label("本机图鉴  /  装备与技能");t.add_theme_font_size_override("font_size",26);add_child(t)
	var hints=_label("数据来自你选择的客户端目录。图鉴可查不代表单机战斗已实现。");add_child(hints)
	var bar=HBoxContainer.new();add_child(bar)
	category=OptionButton.new();bar.add_child(category)
	for s in LABELS:category.add_item(s)
	query=LineEdit.new();query.size_flags_horizontal=SIZE_EXPAND_FILL;query.placeholder_text="按 ID、中文名或装备类别查找";query.max_length=100;bar.add_child(query)
	_button("重读本机表",bar,func():setup(external_root,true))
	category.item_selected.connect(func(i):kind=KINDS[i];start_search())
	query.text_changed.connect(func(_s):start_search())
	progress=_label("");add_child(progress)
	var split=HSplitContainer.new();split.size_flags_vertical=SIZE_EXPAND_FILL;split.split_offset=300;add_child(split)
	var left=VBoxContainer.new();left.custom_minimum_size.x=220;split.add_child(left)
	row_list=ItemList.new();row_list.size_flags_vertical=SIZE_EXPAND_FILL;left.add_child(row_list)
	row_list.item_selected.connect(func(i):show_entry(str(row_list.get_item_metadata(i))))
	var nav=HBoxContainer.new();left.add_child(nav)
	previous=_button("上一页",nav,func():page_to(index_page-1))
	pager=_label("—");pager.size_flags_horizontal=SIZE_EXPAND_FILL;pager.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;nav.add_child(pager)
	next=_button("下一页",nav,func():page_to(index_page+1))
	var right=VBoxContainer.new();right.size_flags_horizontal=SIZE_EXPAND_FILL;split.add_child(right)
	var portrait=HBoxContainer.new();right.add_child(portrait)
	icon_preview=TextureRect.new();icon_preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon_preview.custom_minimum_size=Vector2(55,55);portrait.add_child(icon_preview)
	icon_note=_label("");icon_note.size_flags_horizontal=SIZE_EXPAND_FILL;portrait.add_child(icon_note)
	var controls=HBoxContainer.new();right.add_child(controls)
	levels_box=OptionButton.new();controls.add_child(levels_box);levels_box.item_selected.connect(func(i):_level=int(levels_box.get_item_metadata(i));read_card())
	more=CheckBox.new();more.text="展开原始字段";more.toggled.connect(func(_v):write_card());controls.add_child(more)
	desc=TextEdit.new();desc.editable=false;desc.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;desc.size_flags_vertical=SIZE_EXPAND_FILL;desc.custom_minimum_size=Vector2(260,115);right.add_child(desc)
	_shadow("选择本地目录后可建立索引。")
func _shadow(s:String):
	icon_preview.texture=null;icon_note.text="";row_list.clear();levels_box.clear();levels_box.hide();desc.text=s;_selected_data={};selection=""
	previous.disabled=true;next.disabled=true;pager.text="—"
func _process(_dt:float)->void:
	if db==null:return
	if not db.complete:
		db.tick()
		progress.text="读取 %s · 已扫描 %d 条原表行（逐帧索引）"%[db.stage,db.rows_total]
		return
	if not _updated:
		_updated=true;warm_index=db;query.editable=true;category.disabled=false;start_search()
	if db.searching:
		db.search_tick()
		if db.searching:progress.text="正在筛选…";return
		page_to(0)
func start_search():
	if db==null or not db.complete:return
	_shadow("搜索中…");db.search(kind,query.text);index_page=0
	if not db.searching:page_to(0)
func page_to(p:int):
	var pages=ceili(db.matches.size()/float(db.PAGE_SIZE))
	index_page=clampi(p,0,maxi(0,pages-1))
	row_list.clear();var entries=db.page(index_page)
	for id in entries:
		var i=row_list.add_item("%s   ·   %s"%[id,db.title(kind,id)])
		row_list.set_item_metadata(i,id)
	previous.disabled=index_page<=0;next.disabled=index_page+1>=pages
	pager.text="%d / %d"%[(index_page+1) if pages else 0,pages]
	progress.text="%d 项 · 装备按客户端 EquipmentName 的编号段归类；未归类物品仍可在“全部物品”查找。"%db.matches.size()
	if db.warnings.size()>0:progress.text+="  资料提示："+"；".join(db.warnings)
	if row_list.item_count:row_list.select(0);show_entry(str(row_list.get_item_metadata(0)))
	else:_shadow("没有匹配的记录。请清空关键词、换一个分类，或核对外部明文表。");pager.text="0 / 0"
func show_entry(id:String):
	selection=id;_level=1;levels_box.clear();_note_cache={}
	var portrait=db.icon(kind,id)
	icon_preview.texture=portrait.get("texture",null)
	icon_note.text=str(portrait.state)+("  ·  "+str(portrait.rel) if portrait.has("rel") else "")
	var levels:Array=db.levels(id) if kind=="skill" else []
	if kind=="text":
		_note_cache=db.detail(kind,id,1)
		var keys=_note_cache.get("explain",{}).keys()
		for key in keys:
			if key.begins_with("Explain") and key.substr(7).is_valid_int():levels.append(int(key.substr(7)))
		levels.sort()
	levels_box.visible=not levels.is_empty()
	for lv in levels:
		var i=levels_box.item_count
		levels_box.add_item("原表等级 "+str(lv) if kind=="skill" else "说明等级 "+str(lv));levels_box.set_item_metadata(i,int(lv))
	if not levels.is_empty():levels_box.select(0);_level=int(levels[0])
	read_card()
func read_card():
	_selected_data=_note_cache if not _note_cache.is_empty() else db.detail(kind,selection,_level)
	write_card()
func _kv(out:Array,row:Dictionary,key:String,hint:String):
	if row.has(key):out.append(hint+"："+str(row[key]))
func write_card():
	if _selected_data.is_empty():return
	var d:Dictionary=_selected_data;var r:Dictionary=d.row;var e:Dictionary=d.explain
	var out:Array=[str(d.name)+"  ·  "+selection,""]
	if kind in ["equip","item"]:
		out.append("归类："+(d["class"]+"（编号段匹配）" if d["class"]!="" else "未在类别表中匹配；不据此推断可装备"))
		_kv(out,r,"usRequiredLevel","要求等级");_kv(out,r,"uPrice","价格字段 uPrice");_kv(out,r,"ucRequiredProfession","职业要求原码");_kv(out,r,"ucRequiredSex","性别要求原码")
		_kv(out,r,"strTypeDesc","原表分类说明");_kv(out,r,"strDesc","原表说明")
		out.append("");out.append("非零属性（固定值 / 比例；无佐证的槽位不命名）")
		var n=0
		for key in r:
			if (key.begins_with("unAttrValueAdd_") or key.begins_with("unAttrPercentAdd_")) and r[key]!="0" and not r[key].is_empty():
				var display=str(key)
				if key.ends_with("_0") or key.ends_with("_1"):
					var stat="生命" if key.ends_with("_0") else "法力"
					display=stat+("比例加成（%）" if key.begins_with("unAttrPercent") else "固定加成")+" · "+key
				_kv(out,r,key,display);n+=1
		if n==0:out.append("没有非零槽位")
		out.append("来源：ini/sdb_tsv/ItemType.tsv；类别：ini/EquipmentName.ini")
	elif kind in ["skill","text"]:
		out.append("等级 "+str(_level))
		_kv(out,e,"Explain"+str(_level),"该级说明");_kv(out,e,"ShortTip"+str(_level),"该级短提示")
		if not e.has("Explain"+str(_level)):out.append("未提供该等级的中文说明。")
		if kind=="text":out.append("只有 MagicExplain 说明，未匹配技能参数行。")
		else:
			_kv(out,r,"dwCostMp","法力消耗字段");_kv(out,r,"dwCostHp","生命消耗字段");_kv(out,r,"uHitCount","命中次数字段");_kv(out,r,"uTarget","目标原码");_kv(out,r,"uArea","范围原码")
			for key in ["strIntoneEffect","strIntoneSound","strAtkEffect","strAtkSound","strHitEffect","strHitSound","strGroundEffect","strBackEffect"]:
				if r.get(key,"") not in ["","NULL","0"]:_kv(out,r,key,key)
		out.append("来源：ini/MagicExplain.ini；参数：ini/sdb_tsv/MagicType.tsv")
	else:
		_kv(out,r,"dwTurnAmount","状态回合数字段");_kv(out,r,"strStatusDesc","原表说明")
		for key in ["strAddEffect","strStatusEffect","strEventEffect"]:
			if r.get(key,"") not in ["","NULL","0"]:_kv(out,r,key,key)
		out.append("来源：ini/sdb_tsv/SkillStatus.tsv；状态ID不等同于技能ID。")
	if more.button_pressed:
		out.append("");out.append("—— 当前记录：原始字段 ——")
		for key in r:out.append(str(key)+" = "+str(r[key]))
		for key in e:out.append(str(key)+" = "+str(e[key]))
	desc.text="\n".join(out);desc.scroll_vertical=0
