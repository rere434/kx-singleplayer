extends VBoxContainer
## Owner-local source inspector. Neither mounts nor rider combinations modify game state.
signal back_requested
const V=preload("res://units/native_model_variants.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Codec=preload("res://runtime/content_db.gd")
const GOLD=Color("#f3d196")
const MIST=Color("#d6decb")
const ACT={"idle":"待机100","walk":"行走110","run":"奔跑120","attack":"攻击401","hit":"受击320","ko":"倒下330","cast":"施法520"}
var source:=""
var folders:ItemList;var files:OptionButton;var acts:OptionButton;var character:OptionButton;var group:OptionButton
var mount:Node2D;var stage:Control;var status:Label;var combo_status:Label;var point_status:Label;var point:CheckButton;var combine:Button;var detach:Button
var data_names:Dictionary={}
var folder:="";var stem:="1";var ready_ui:=false
func setup(p:String)->void:
	source=p
	if ready_ui:_load()
func _ready():
	_build();ready_ui=true;_load()
func lab(parent:Control,t:String,n:=14,color:=MIST,wrap:=true)->Label:
	var l=Label.new();l.text=t;l.add_theme_color_override("font_color",color);l.add_theme_font_size_override("font_size",n);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF;parent.add_child(l);return l
func button(parent:Control,t:String,fn:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=32;parent.add_child(b);b.pressed.connect(fn);return b
func _build():
	add_theme_constant_override("separation",7)
	var h=HBoxContainer.new();add_child(h);lab(h,"本机坐骑原文件",23,GOLD,false)
	var filler=Control.new();filler.size_flags_horizontal=Control.SIZE_EXPAND_FILL;h.add_child(filler);button(h,"返回原物种",func():back_requested.emit())
	lab(self,"只读坐骑原模型和同号原动作。人物搭接为明确的原文件挂点组合候选，不开放正式骑乘、不推断原比例与同步规则。",15)
	var columns=HBoxContainer.new();columns.size_flags_vertical=SIZE_EXPAND_FILL;columns.add_theme_constant_override("separation",12);add_child(columns)
	var left=VBoxContainer.new();left.custom_minimum_size.x=265;columns.add_child(left)
	folders=ItemList.new();folders.size_flags_vertical=SIZE_EXPAND_FILL;folders.custom_minimum_size.y=145;left.add_child(folders);folders.item_selected.connect(_choose_folder)
	lab(left,"名称仅来自原物种表第85字段的唯一坐骑外键；无对应名称不猜，不将未核验形态分配出战。",13)
	var right=VBoxContainer.new();right.size_flags_horizontal=SIZE_EXPAND_FILL;columns.add_child(right)
	var panel=PanelContainer.new();panel.size_flags_vertical=SIZE_EXPAND_FILL;panel.custom_minimum_size.y=295
	var sty=StyleBoxFlat.new();sty.bg_color=Color("#254740");sty.border_color=Color("#998658");sty.set_border_width_all(1);panel.add_theme_stylebox_override("panel",sty);right.add_child(panel)
	stage=Control.new();stage.clip_contents=true;panel.add_child(stage);mount=Avatar.new();stage.add_child(mount)
	stage.resized.connect(func():mount.position=Vector2(stage.size.x*.5,stage.size.y*.86);mount.set_height_px(int(clampf(stage.size.y*.52,145,230))))
	var row=HBoxContainer.new();right.add_child(row);lab(row,"原文件",15,GOLD,false);files=OptionButton.new();row.add_child(files);files.item_selected.connect(_choose_file);lab(row,"原动作",15,GOLD,false);acts=OptionButton.new();row.add_child(acts);acts.item_selected.connect(_choose_action)
	point=CheckButton.new();point.text="显示原v_mount矩阵原点";row.add_child(point);point.toggled.connect(func(on):mount.set_mount_marker(on))
	status=lab(right,"",14);status.custom_minimum_size.y=26;point_status=lab(right,"",12);point_status.custom_minimum_size.y=21
	var r=HBoxContainer.new();right.add_child(r);lab(r,"挂点组合候选",14,GOLD,false)
	character=OptionButton.new();character.add_item("女修");character.set_item_metadata(0,"player_0001");character.add_item("男修");character.set_item_metadata(1,"player_0003");r.add_child(character)
	character.item_selected.connect(func(_i):_groups())
	group=OptionButton.new();r.add_child(group);combine=button(r,"尝试真实3D搭接",_combine);detach=button(r,"仅坐骑",_detach)
	combo_status=lab(right,"未搭接；不将未知动作组当正式骑姿。",14)
func _names()->Dictionary:
	var c=Codec.new();c.root_path=source;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var path=c._safe_file(["ini","EudemonType.ini"]);var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	var out={}
	if not f or f.get_length()>8*1024*1024:return out
	var bytes=f.get_buffer(f.get_length());var text=c._decode(bytes,c._utf8_probe(bytes))
	for ln in text.split("\n",false):
		var row=ln.strip_edges().split("\t",true)
		if row.size()<86 or not V.folder_ok(row[84],6) or not row[0].is_valid_int() or row[1].is_empty():continue
		var id=str(int(row[84]));if not out.has(id):out[id]=[]
		var n=("%s · %s"%[row[1],row[0]])
		if not n in out[id]:out[id].append(n)
	return out
func _load():
	folders.clear();files.clear();acts.clear();mount.hide();folder="";data_names=_names()
	for f in V.mount_folders(source):
		var names=data_names.get(str(int(f)),[]);var s=f+"　"+str(names[0]).get_slice(" · ",0) if names.size()==1 else f+"　未见唯一原表名"
		folders.add_item(s);folders.set_item_metadata(folders.item_count-1,f)
	_groups()
	if folders.item_count>0:folders.select(0);_choose_folder(0)
	else:status.text="本机没有实际数值坐骑目录。";combine.disabled=true
func _choose_folder(i:int):
	if i<0 or i>=folders.item_count:return
	folder=str(folders.get_item_metadata(i));files.clear()
	for f in V.files(source,folder,"mount"):
		var label=str(f.stem)+".c3"+(" · 缺件" if not f.model or not f.texture else "")
		files.add_item(label);files.set_item_metadata(files.item_count-1,f.stem)
	if files.item_count>0:files.select(0);_choose_file(0)
func _choose_file(i:int):
	if i<0 or i>=files.item_count:return
	stem=str(files.get_item_metadata(i));acts.clear();mount.hide()
	var ok=mount.configure_variant(source,folder,stem,"mount");var proof=mount.variant_report()
	combo_status.text="未搭接；不将未知动作组当正式骑姿。"
	if ok:
		mount.show();mount.set_height_px(int(clampf(stage.size.y*.52,145,230)));mount.set_facing(-1);mount.set_mount_marker(point.button_pressed)
		for a in proof.actions:acts.add_item(ACT.get(a,a));acts.set_item_metadata(acts.item_count-1,a)
		if acts.item_count>0:acts.select(0)
	var names=data_names.get(str(int(folder)),[])
	status.text=("原表关联："+ " / ".join(names)) if not names.is_empty() else "未见唯一原表名称。"
	status.text+="　"+str(proof.bones)+"骨 · "+str(proof.actions.size())+"个核实原动作 · "+str(proof.reason)
	combine.disabled=not ok or proof.mode!="animated" or not proof.anchor or group.selected<0 or group.is_item_disabled(group.selected)
	detach.disabled=true
func _choose_action(i:int):
	if i>=0 and i<acts.item_count:
		mount.set_action(str(acts.get_item_metadata(i)));mount.reset_action();mount.playing=true
func _groups():
	group.clear();var sex=str(character.get_item_metadata(character.selected)).trim_prefix("player_");var local=preload("res://runtime/local_path.gd")
	for n in range(1,10):
		var key=str(n);var path=local.file(source,"c3/"+sex+"/420/"+key+"/100.c3")
		if path.is_empty():continue
		group.add_item("原目录 "+key);group.set_item_metadata(group.item_count-1,key)
	group.select(0) if group.item_count>0 else group.select(-1)
	if not folder.is_empty():combine.disabled=mount.variant_report().get("mode")!="animated" or group.item_count==0 or not mount.mount_anchor().valid
func _combine():
	if combine.disabled or group.selected<0:return
	var r=mount.configure_candidate_rider(source,str(character.get_item_metadata(character.selected)),str(group.get_item_metadata(group.selected)))
	detach.disabled=not r.ok
	combo_status.text=str(r.reason)+("；同号原动作："+", ".join(r.actions.keys()) if r.ok else "")
func _detach():
	mount.clear_candidate_rider();detach.disabled=true;combo_status.text="已收起诊断人物；仅坐骑原身。"
func _process(_d):
	if not ready_ui or not is_instance_valid(mount):return
	var x=mount.mount_anchor()
	point_status.text=("原具名挂点：%s　源帧 %d"%[str(x.pos),x.frame]) if x.valid else "原挂点不可用"
	if is_instance_valid(mount._candidate_rider) and not mount.candidate_info().visible:point_status.text+="　当前坐骑动作无同号人物动作，候选人物隐藏"
