extends VBoxContainer
## Offline owner-operated resource inspector, not an original capture/drop menu.
signal back_requested
signal duel_requested(catalog:RefCounted,ids:Array)
const Scan=preload("res://game/native_roster_discovery.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const ModelFiles=preload("res://units/native_model_variants.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const LocalAsset=preload("res://runtime/local_path.gd")
const G=Color("#f3d196")
const M=Color("#d6decb")
const T=Color("#93ddc9")
const S_NAMES={"pending":"待验","partial":"仅预览","battle":"可演武","unusable":"缺件/不可用"}
const A_NAMES={"idle":"待机","walk":"行走","run":"奔跑","attack":"攻击","hit":"受击","ko":"倒下","cast":"施法"}
var pool=Scan.new();var source_path:=""
var did_init:=false;var started:=false
var intro:Label;var numbers:Label;var stats:Label;var detail:Label;var footer:Label
var groups:ItemList;var variants:OptionButton;var preview:Node2D;var stage:Control;var action:OptionButton
var joined:Label;var slot_ids:Array=["",""]
var body_files:OptionButton;var body_hint:Label
var body_group:="";var body_stem:="1"
var mount_page:Control;var saved_controls:Array=[];var was_paused:=false
var count_choice:OptionButton;var extra_buttons:Array[Button]=[]
var btn_check:Button;var btn_batch:Button;var btn_pause:Button;var btn_duel:Button;var btn_set1:Button;var btn_set2:Button;var btn_open:Button
var active:="";var preview_look:="";var snapshot_key:="";var filter_edit:LineEdit
func setup(root_path:String):
	source_path=root_path
	if did_init:_reset()
func _ready():_build();did_init=true;_reset()
func _lab(n:Node,t:String,fs:int=15,col:Color=M,wrap:=false)->Label:
	var l=Label.new();l.text=t;l.add_theme_color_override("font_color",col);l.add_theme_font_size_override("font_size",fs)
	if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.add_child(l);return l
func _btn(n:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=34;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;n.add_child(b);return b
func _gap(n:Node):
	var v=Control.new();v.size_flags_horizontal=SIZE_EXPAND_FILL;n.add_child(v)
func _build():
	add_theme_constant_override("separation",5);var head=HBoxContainer.new();add_child(head);_lab(head,"本机原物种发现",22,G);_gap(head);_btn(head,"原坐骑文件",_open_mounts);_btn(head,"返回自选演武",func():pool.cancel();back_requested.emit())
	intro=_lab(self,"资源工具 · 同款外观放一组。只有所选各组均能读取原模型、原贴图和真正动作，才可参加无奖励演武。",14,M,true)
	var bar=HBoxContainer.new();bar.add_theme_constant_override("separation",6);add_child(bar)
	btn_open=_btn(bar,"读取本机目录",_open);btn_batch=_btn(bar,"核验下 4 组",_batch);btn_pause=_btn(bar,"暂停",_pause);_gap(bar)
	numbers=_lab(self,"",15,T);stats=_lab(self,"",13,M)
	var main=HBoxContainer.new();main.add_theme_constant_override("separation",12);main.size_flags_vertical=SIZE_EXPAND_FILL;add_child(main)
	var left=VBoxContainer.new();left.custom_minimum_size.x=204;left.size_flags_horizontal=SIZE_EXPAND_FILL;main.add_child(left)
	filter_edit=LineEdit.new();filter_edit.placeholder_text="筛外观号、物种号或名字";filter_edit.text_changed.connect(func(_v):_lists());left.add_child(filter_edit)
	groups=ItemList.new();groups.custom_minimum_size=Vector2(180,160);groups.size_flags_vertical=SIZE_EXPAND_FILL;groups.item_selected.connect(func(i):_select(str(groups.get_item_metadata(i))));left.add_child(groups)
	var right=VBoxContainer.new();right.size_flags_horizontal=SIZE_EXPAND_FILL;right.size_flags_stretch_ratio=1.6;main.add_child(right)
	var pad=PanelContainer.new();pad.custom_minimum_size=Vector2(180,142);var sty=StyleBoxFlat.new();sty.bg_color=Color("#254740");sty.set_border_width_all(1);sty.border_color=Color("#8a8d69");pad.add_theme_stylebox_override("panel",sty);right.add_child(pad)
	stage=Control.new();stage.clip_contents=true;pad.add_child(stage);preview=Avatar.new();stage.add_child(preview);stage.resized.connect(func():preview.position=Vector2(stage.size.x*.5,stage.size.y*.85))
	var row=HBoxContainer.new();right.add_child(row);btn_check=_btn(row,"核验此组",_one);action=OptionButton.new();action.custom_minimum_size.x=96;row.add_child(action);action.item_selected.connect(_act)
	detail=_lab(right,"",14,M,true)
	var models=HBoxContainer.new();right.add_child(models);_lab(models,"原文件变体",14,G);body_files=OptionButton.new();models.add_child(body_files);body_files.item_selected.connect(_select_body)
	body_hint=_lab(right,"仅文件预览，不等同原宠形态/进阶。",12,M,true)
	var row2=HBoxContainer.new();right.add_child(row2);_lab(row2,"同款变体",14,G);variants=OptionButton.new();variants.size_flags_horizontal=SIZE_EXPAND_FILL;variants.item_selected.connect(func(_i):_variant());row2.add_child(variants)
	joined=_lab(right,"",13,M,true)
	var seats=HBoxContainer.new();right.add_child(seats);btn_set1=_btn(seats,"设为第一席",_assign.bind(0));btn_set2=_btn(seats,"设为第二席",_assign.bind(1))
	count_choice=OptionButton.new();seats.add_child(count_choice);count_choice.item_selected.connect(_count)
	var extras=GridContainer.new();extras.columns=4;right.add_child(extras)
	for i in range(2,11-1):
		var b=_btn(extras,"设为第%d席"%(i+1),_assign.bind(i));b.hide();extra_buttons.append(b)
	var end=HBoxContainer.new();add_child(end);btn_duel=_btn(end,"开始无奖演武",_go);footer=_lab(end,"",14,G,true);footer.size_flags_horizontal=SIZE_EXPAND_FILL
func _open_mounts():
	if is_instance_valid(mount_page):return
	was_paused=pool.paused;pool.cancel();saved_controls=[]
	for c in get_children():
		if c is Control:saved_controls.append([c,c.visible]);c.hide()
	mount_page=preload("res://app/native_mount_browser.gd").new();mount_page.size_flags_vertical=SIZE_EXPAND_FILL;mount_page.size_flags_horizontal=SIZE_EXPAND_FILL
	add_child(mount_page);mount_page.back_requested.connect(_close_mounts);mount_page.setup(source_path)
func _close_mounts():
	if not is_instance_valid(mount_page):return
	remove_child(mount_page);mount_page.queue_free();mount_page=null
	for row in saved_controls:
		if is_instance_valid(row[0]):row[0].visible=row[1]
	saved_controls.clear()
	if not was_paused:pool.resume()

func _reset():
	if started:pool.cancel()
	pool=Scan.new();started=false;active="";preview_look="";body_group="";body_stem="1";body_files.clear();body_hint.text="仅文件预览，不等同原宠形态/进阶。";preview.hide();slot_ids=["",""];snapshot_key=""
	btn_open.disabled=source_path.is_empty();_counts();_refresh(true)
func _counts():
	var cap=pool.max_enemies();count_choice.clear()
	for n in range(2,maxi(2,cap)+1):
		count_choice.add_item("%d 敌"%n,n);count_choice.set_item_disabled(count_choice.item_count-1,n>cap)
	count_choice.select(0);count_choice.disabled=cap<3
	for b in extra_buttons:b.hide()
func _count(index:int):
	if index<0 or index>=count_choice.item_count or count_choice.is_item_disabled(index):return
	var n=count_choice.get_item_id(index)
	var before=slot_ids.size();slot_ids.resize(n)
	for i in range(before,n):slot_ids[i]=""
	for i in extra_buttons.size():extra_buttons[i].visible=i+2<n
	_variant();_foot()
func _open():
	if source_path.is_empty():return
	pool=Scan.new();started=true;slot_ids.resize(2);slot_ids.fill("");_counts();active="";preview_look="";body_group="";body_stem="1";body_files.clear();preview.hide();var res=pool.begin(source_path);snapshot_key="";_refresh(true)
	if not res.ok:stats.text=str(res.message)
func _batch():pool.enqueue_batch(4);_refresh()
func _one():
	if active!="":pool.enqueue(active);_refresh()
func _pause():
	if pool.paused:pool.resume()
	else:pool.cancel()
	_refresh()
func _process(_delta):
	if not did_init or not started or pool.paused or pool.phase not in ["types","monsters","verify"]:return
	pool.step(5);_refresh()
func _refresh(force:=false):
	if not did_init:return
	var s=pool.summary();numbers.text="本机外观目录 %d   ·   已核 %d   ·   能显示 %d   ·   能演武 %d 组 / %d 个物种"%( [s.local_dirs,s.checked,s.renderable,s.battle_looks,s.battle_types] )
	var phase_label={"new":"尚未读取","types":"读取物种表","monsters":"关联怪物表","ready":"就绪","verify":"核验中","error":"无法读取"}.get(s.phase,"")
	stats.text=("%s%s　原表 %d 种 / %d 个声明外观 · 有怪物关联 %d 种 · 本机动作不齐 %d 组 · 待核队列 %d · 缓存命中 %d"%[phase_label,"（已暂停）" if s.paused else "",s.types,s.declared_looks,s.linked_types,s.missing_actions,s.queue,s.cached]) if s.error=="" else s.error
	btn_batch.disabled=s.phase not in ["ready","verify"] or s.checked+s.queue>=s.local_dirs;btn_pause.disabled=s.phase not in ["types","monsters","verify"];btn_pause.text="继续" if s.paused else "暂停"
	btn_open.text="重新读取本机目录" if started else "读取本机目录"
	var key=str([s.phase,s.checked,s.local_dirs])
	if force or key!=snapshot_key:
		snapshot_key=key;_lists()
func _lists():
	groups.clear();var q=filter_edit.text.strip_edges().to_lower()
	for g in pool.groups():
		var l=str(g.look);var vs=pool.variants(l);var candidate=l
		for v in vs:candidate+=" "+v.type_id+" "+v.name
		if q!="" and candidate.to_lower().find(q)<0:continue
		var name=str(vs[0].name) if not vs.is_empty() else "未关联"
		groups.add_item("%s   %s  ·  %s × %d"%[l,name,S_NAMES[g.state],vs.size()]);groups.set_item_metadata(groups.item_count-1,l)
	var row=-1
	for i in groups.item_count:
		if groups.get_item_metadata(i)==active:row=i;break
	if row<0 and groups.item_count>0:row=0
	if row>=0:groups.select(row);_select(str(groups.get_item_metadata(row)))
	else:_select("")
func _select(look:String):
	active=look;var prev_id=""
	if variants.selected>=0:prev_id=str(variants.get_item_metadata(variants.selected))
	variants.clear();action.clear();var g:Dictionary=pool.local_groups.get(look,{})
	btn_check.disabled=g.is_empty() or g.get("state","")!="pending";btn_set1.disabled=true;btn_set2.disabled=true
	for b in extra_buttons:b.disabled=true
	if g.is_empty():
		preview.hide();preview_look="";body_group="";body_stem="1";body_files.clear();detail.text="读取本机原表，再选择外观核验。";joined.text="";_foot();return
	var bads:Array=g.reasons.duplicate()
	if g.get("why","")!="":bads.append(g.why)
	if g.missing.size()>0:
		var missing=[]
		for a in g.missing:missing.append(A_NAMES.get(a,a))
		bads.append("缺少："+"/".join(missing))
	var native=NativeStarter.applies(look)
	var action_count=str(g.actions.size())+"/7" if not native else str(g.actions.size()-int(g.actions.has("cast")))+"/6（520"+("可用" if g.actions.has("cast") else "可选") +"）"
	detail.text="外观 "+look+"　"+S_NAMES[g.state]+"　原动作 "+action_count+"　怪物关联 "+str(g.linked.size())+"/"+str(g.types.size())+("。"+"；".join(bads) if bads.size()>0 else "。")
	_body_options(g)
	_show_body(g)
	var vs=pool.variants(look);var k=0
	for j in vs.size():
		var v:Dictionary=vs[j];variants.add_item(str(v.name)+" · "+v.type_id);variants.set_item_metadata(j,v.type_id)
		if v.type_id==prev_id:k=j
	if variants.item_count>0:variants.select(k)
	_variant();_foot()
static func default_stem(look:String)->String:
	return look+"000000" if NativeStarter.applies(look) else "1"
func _body_options(g:Dictionary)->void:
	if body_group==str(g.look):return
	body_group=str(g.look);body_stem=default_stem(body_group);body_files.clear()
	# Native starter defaults come from the verified original role armor table.
	# Other original files are preview-only, never a competing battle default.
	var native=NativeStarter.applies(body_group);var choices=ModelFiles.files(source_path,str(g.folder))
	if native:
		var plan=NativeStarter.source_plan(source_path,body_group)
		var exists=plan.ok and LocalAsset.file(source_path,plan.files.body)!="" and LocalAsset.file(source_path,plan.files.texture)!=""
		choices.push_front({"stem":body_stem,"model":exists,"texture":exists})
	var default_index=0
	for row in choices:
		var name=str(row.stem)
		if native and name!=body_stem and not row.model and not row.texture:continue
		var text=name+".c3"
		if name==body_stem:text+=" · 原首选" if native else " · 默认";default_index=body_files.item_count
		if not row.model or not row.texture:text+=" · 缺件"
		body_files.add_item(text);body_files.set_item_metadata(body_files.item_count-1,name)
	body_files.disabled=body_files.item_count<=1
	if body_files.item_count>0:body_files.select(default_index)
func _select_body(i:int)->void:
	if i<0 or i>=body_files.item_count:return
	body_stem=str(body_files.get_item_metadata(i));preview_look="";action.clear()
	var g:Dictionary=pool.local_groups.get(active,{})
	if g.is_empty():return
	_show_body(g);_variant();_foot()
func _show_body(g:Dictionary)->void:
	if body_stem==default_stem(str(g.look)):
		body_hint.text="原生首选"+body_stem+".c3及6门槛动作；520可选、其他原变体仅预览。" if NativeStarter.applies(str(g.look)) else "默认1.c3参与既有核验；其他同名原贴图变体仅预览。"
		if not g.renderable:preview.hide();preview_look="";return
		if preview_look!=str(g.look):
			preview_look=str(g.look)
			if preview.configure(source_path,"monster_"+str(g.folder),"idle"):preview.show();preview.set_height_px(94)
			else:preview.hide();preview_look="";detail.text+=" 原模型未通过："+str(preview.last_error)
		for a in g.actions:action.add_item(A_NAMES.get(a,a));action.set_item_metadata(action.item_count-1,a)
		var n=g.actions.keys().find(preview.action)
		if n>=0:action.select(n)
		return
	# Each distinct file gets its own snapshot and texture, never the 1.c3 tex.
	# If the original binding is different, only that body's own static pose is shown.
	var key=str(g.look)+"/"+body_stem
	if preview_look!=key:
		preview_look=key
		if preview.configure_variant(source_path,str(g.folder),body_stem):preview.show();preview.set_height_px(94)
		else:preview.hide()
	var report=preview.variant_report()
	if report.mode=="animated":
		body_hint.text="原绑定等价 · %d/7原动作 · 仅文件预览，不按未知形态出战。"%report.actions.size()
		for a in report.actions:action.add_item(A_NAMES.get(a,a));action.set_item_metadata(action.item_count-1,a)
		var n=report.actions.keys().find(preview.action)
		if n>=0:action.select(n)
	elif report.mode=="bind":
		body_hint.text="仅原静姿 · "+str(report.reason)+"；不推断原宠形态。"
	else:body_hint.text=str(report.reason)
func _variant():
	btn_set1.disabled=true;btn_set2.disabled=true;joined.text=""
	for b in extra_buttons:b.disabled=true
	if variants.selected<0:return
	var id=str(variants.get_item_metadata(variants.selected));var row:Dictionary=pool.source_types[id]
	joined.text="原物种 "+id+"　怪物记录："+(" / ".join(row.monster_ids) if not row.monster_ids.is_empty() else "无连接，不入战")+"　另一外观字段："+str(row.second_look)
	var allowed=pool.rows.has(id) and preview.visible and body_stem==default_stem(str(row.look));btn_set1.disabled=not allowed;btn_set2.disabled=not allowed
	for b in extra_buttons:b.disabled=not allowed
func _act(i:int):
	if preview.visible and i>=0 and i<action.item_count:preview.set_action(str(action.get_item_metadata(i)));preview.reset_action()
func _assign(i:int):
	if variants.selected<0 or i<0 or i>=slot_ids.size():return
	var id=str(variants.get_item_metadata(variants.selected))
	if pool.rows.has(id) and preview.visible and body_stem==default_stem(str(pool.source_types[id].look)):slot_ids[i]=id;_foot()
func _foot():
	var labels=[];for i in slot_ids.size():labels.append("%d：%s"%[i+1,str(pool.rows.get(slot_ids[i],{}).get("name","未选"))])
	var why=pool.selection_error(slot_ids)
	btn_duel.disabled=why!="";footer.text=" / ".join(labels)+(" · 无奖励" if why=="" else " · "+why)
func _go():
	if not btn_duel.disabled:pool.cancel();duel_requested.emit(pool,slot_ids.duplicate())
func _exit_tree():
	if pool:pool.cancel()
