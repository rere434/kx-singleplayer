extends AcceptDialog
const Index=preload("res://world/poi_index.gd")
var db=Index.new()
var world
var _root=""
var _key=""
var _request=""
var _loaded=false
var _worker:Thread
var _domain:OptionButton
var _list:ItemList
var _text:TextEdit
var _gate:Button
var _walk:Button
var _title:Label
var _detail:Array=[]
signal route_chosen(logical_id:String,record:String)
signal point_chosen(logical_id:String,cell:Vector2i,label:String,npc_id:String)
func _ready()->void:
	title="原图路标 · 本机原表";min_size=Vector2i(490,390)
	get_ok_button().text="关闭"
	var v=VBoxContainer.new();add_child(v)
	_title=Label.new();_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(_title)
	_domain=OptionButton.new();v.add_child(_domain);_domain.item_selected.connect(_select_domain)
	_list=ItemList.new();_list.size_flags_vertical=Control.SIZE_EXPAND_FILL;_list.custom_minimum_size.y=90;v.add_child(_list);_list.item_selected.connect(_show_card);_list.item_activated.connect(_activate)
	_text=TextEdit.new();_text.editable=false;_text.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;_text.custom_minimum_size.y=126;v.add_child(_text)
	var btn=Button.new();btn.text="在地图标出此可达格（不移动）";btn.pressed.connect(mark_selection);v.add_child(btn)
	_walk=Button.new();_walk.name="WalkToOriginalPoint";_walk.text="走到此处（到达后 F）";_walk.disabled=true;_walk.pressed.connect(walk_selection);v.add_child(_walk)
	_gate=Button.new();_gate.text="走到原切图点（到达后按 R）";_gate.visible=false;_gate.pressed.connect(_walk_to_gate);v.add_child(_gate)
func _walk_to_gate()->void:
	var ss=_list.get_selected_items()
	if ss.is_empty() or not is_instance_valid(world):return
	var r=_detail[ss[0]]
	if str(r.kind)!="原路线锚点" or not world.gate_info(r.map_id,r.record).ok:return
	if world.prepare_source_gate(r.map_id,r.record):hide()
	else:_text.text+="\n当前未预检通过： "+str(world._travel_issue if not world._travel_issue.is_empty() else "请查本地动态提示。")
func open_for(current_world,path:String)->void:
	world=current_world
	_request=path
	_key=str(world.state().map)
	_domain.clear();_list.clear();_text.text="";_detail.clear();_gate.hide();_walk.show();_walk.disabled=true
	popup_centered_clamped(Vector2i(570,450),0.90)
	if _loaded and _root==path:
		_populate();return
	_title.text="正在读取本机地图和任务表…"
	_text.text="首次按需索引，不改原文件；可以先关闭面板。"
	if not _worker:_start_read()

func _start_read()->void:
	var path=_request
	var thread=Thread.new()
	if thread.start(_read_index.bind(path))!=OK:
		_text.text="本次未能启动索引。关闭面板再试，地图可继续使用。";return
	_worker=thread
	set_process(true)

func _read_index(path:String)->Dictionary:
	var local=Index.new();local.load_local(path)
	return {"root":path,"index":local}

func _process(_dt:float)->void:
	if not _worker or _worker.is_alive():return
	var done=_worker.wait_to_finish()
	_worker=null
	if done is Dictionary and done.root==_request:
		db=done.index;_root=done.root;_loaded=true
		if visible:_populate()
		set_process(false)
	else:
		_start_read()

func _exit_tree()->void:
	if _worker:
		_worker.wait_to_finish();_worker=null

func _populate()->void:
	_domain.clear();_list.clear();_detail.clear();_text.text=""
	var ds:Array=db.domains(_key) if world.state().external else []
	_title.text="物理地图 "+_key+" · 本机逻辑地图域 %d 个；请选择要查的原版地图 ID。同图实例不合并。"%ds.size()
	_domain.add_item("选择原版地图 ID")
	for id in ds:
		var i=_domain.item_count;_domain.add_item("%s  ·  %s"%[id,db.maps[id].name]);_domain.set_item_metadata(i,id)
	if ds.size()==1:_domain.select(1);_select_domain(1)
	elif ds.is_empty():_text.text="未找到物理 DMAP 对应的明确原表 ID，或当前为原创练习图。"
	if not db.warnings.is_empty():_title.text+="\n资料提示："+"；".join(db.warnings)
func _select_domain(i:int)->void:
	_gate.hide();_walk.show();_walk.disabled=true
	_list.clear();_detail.clear();_text.text=""
	if i<1:return
	_detail=db.cards(world,str(_domain.get_item_metadata(i)))
	for r in _detail:
		_list.add_item("%s [%d,%d]  %s · %s"%["可达" if r.reachable else "不可达",r.cell[0],r.cell[1],r.kind,r.label])
	if _list.item_count>0:_list.select(0);_show_card(0)
	else:_text.text="此逻辑地图没有可确认的图标、导航点或路线。没有资料不等于原作没有。"
func _show_card(i:int)->void:
	if i<0 or i>=_detail.size():return
	var r=_detail[i]
	_gate.hide();_walk.show();_walk.disabled=not walk_allowed(r);_walk.text="走到此处（到达后 F）" if r.kind=="原NPC图标" else "走到此处"
	var s="%s · %s\n来源：ini/%s [%s]；地图 ID %s，原格 (%d,%d)。\n%s\n"%[r.kind,r.label,r.source,r.record,r.map_id,r.cell[0],r.cell[1],r.note]
	if r.has("npc_id"):s+="NPC ID: "+r.npc_id+"（0 表示本条未指定）。"
	if r.has("ani"):s+=" 图标键: "+r.ani+"（不是角色模型）。"
	for link in r.get("links",[]):s+=" 目标地图 ID %s %s / 路线 %s，同编号路线记录格 %s（不等于传送落脚点）。"%[link.map_id,link.map_name,link.route_index,str(link.cell)]
	if r.kind=="原路线锚点":
		_walk.hide()
		var proof=world.gate_info(str(r.map_id),str(r.record))
		_gate.show();_gate.disabled=not proof.ok
		s+="\n本机转场：" + ("双向唯一且两端同格切图记录可核。点下方会先将目标原地形逐图解码、检查准确落点；通过后才走。抵达按 R 会重新核对并保存本机档。" if proof.ok else str(proof.reason))
	for q in r.get("quests",[]):s+="\n%s · #%s %s（%s / %s）"%["接取" if q.field=="BeginNpcID" else "交付",q.quest_id,q.quest,q.source,q.field]
	_text.text=s+"\n未绑定原 NPC 模型、对话或服务端行为。"
func walk_allowed(r:Dictionary)->bool:
	if not is_instance_valid(world) or not r.get("reachable",false):return false
	var st=world.state()
	if st.get("map")!=_key or not st.get("external",false) or st.get("tour",true) or st.get("engaged",true) or st.get("jumping",false) or st.get("sword_flying",false):return false
	var dom=str(r.get("map_id",""))
	# A chosen label never assigns a logical map domain. Shared scenery without
	# proven arrival may still be marked but is not a source-authenticated route.
	return preload("res://world/native_gate.gd").allows_domain(str(st.get("known_travel_domain","")),dom,db.domains(_key))
func _activate(i:int):
	if i<0 or i>=_detail.size():return
	_list.select(i)
	if _detail[i].kind=="原路线锚点":_walk_to_gate()
	else:walk_selection()
func walk_selection()->bool:
	var s=_list.get_selected_items()
	if s.is_empty():return false
	var r=_detail[s[0]]
	if r.kind=="原路线锚点":_walk_to_gate();return false
	if not walk_allowed(r):return false
	var c=Vector2i(r.cell[0],r.cell[1])
	if not world.is_reachable_cell(c) or not world.move_to_cell(c,false,false):return false
	# Same source identity/marker guard as the old mark-only action, then
	# actual walking; no fabricated on-arrival F or R call.
	return mark_selection()
func mark_selection()->bool:
	var selected=_list.get_selected_items()
	if selected.is_empty():return false
	var r=_detail[selected[0]]
	if not r.reachable or world.state().map!=_key:return false
	var c=Vector2i(r.cell[0],r.cell[1])
	if not world.is_reachable_cell(c):return false
	var npc_id=""
	if r.kind=="原NPC图标":
		var id=str(r.get("npc_id",""))
		var city_keeper=r.get("map_id")=="1000" and id=="1670" and r.cell==[301,235] and preload("res://game/city_pet_keeper.gd").npc_identity(_root)
		var classroom=r.get("map_id")=="1000" and id=="4882" and r.cell==[266,232] and preload("res://game/pet_classroom.gd").npc_identity(_root)
		var bath=r.get("map_id")=="1000" and id=="4189" and r.cell==[253,218] and preload("res://game/roster_bath.gd").npc_identity(_root)
		var park=world.find_child("OriginalSchoolPark",true,false)
		var current_park=park!=null and park.has_method("verified_marker") and park.verified_marker(str(r.map_id),id,c)
		if not r.get("quests",[]).is_empty() or city_keeper or classroom or bath or current_park or (world.has_method("native_shop_marker") and world.native_shop_marker(str(r.map_id),id,c)):npc_id=id
	if r.kind=="原导航点" and r.get("note")=="贩卖各种烹饪材料。" and str(r.get("npc_id","")).is_valid_int() and str(r.map_id)==str(world.state().get("known_travel_domain","")):
		npc_id=str(r.npc_id) # For adjacent F only; actual sale separately verifies ID, shelf, terrain and cell.
	if r.kind=="原导航点" and str(r.get("npc_id","")) in ["7316","7317"] and world.has_method("native_shop_marker") and world.native_shop_marker(str(r.map_id),str(r.npc_id),c):
		npc_id=str(r.npc_id) # Verified route only; actual service requires original logical arrival 1000.
	point_chosen.emit(r.map_id,c,str(r.label),npc_id)
	hide()
	return true
