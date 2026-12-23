extends Node
## Uses the established task list, rather than constructing a look-alike second journal.
const Catalog=preload("res://quests/newplayer/catalog.gd")
const Flow=preload("res://quests/newplayer/flow.gd")
var data=Catalog.new()
var flow=Flow.new()
var depot
var host
var page
var entry:Button
var nav:Button
var confirm:Button
var reload:Button
var mode:CheckBox
var order=[]
var selected="3752"
var loaded=false
var worker:Thread
var scanning=false
var route_pending=false
var spoken=false
var note=""
var tick=0.
func setup(j,p)->void:
	host=j;page=p
	depot=preload("res://quests/newplayer/depot_tab.gd").new();add_child(depot);depot.setup(self)
	entry=p._button("新手接引",399,412,149,32,open_guide);entry.name="OpenBeginnerRoutes"
	reload=p._button("重读本机",164,37,99,27,rescan);reload.name="ReloadBeginnerSources"
	mode=CheckBox.new();mode.name="OptInBeginner";mode.text="本地走访（不发原奖）";mode.add_theme_color_override("font_color",Color("#382314"));mode.add_theme_color_override("font_pressed_color",Color("#382314"));mode.add_theme_font_size_override("font_size",14);p._place(mode,44,410,228,32);mode.toggled.connect(func(on):
		if not on:spoken=false;route_pending=false
		render())
	nav=p._button("走向接引人",281,412,114,32,walk);nav.name="BeginnerApproach";confirm=p._button("当面确认",400,412,149,32,visit);confirm.name="BeginnerTalk"
	p.listing.item_selected.connect(func(i):
		if p.tab=="beginner" and i>=0 and i<order.size():selected=order[i];spoken=false;route_pending=false;note="";render())
	p.other_tab_entered.connect(leave)
	p.open_hunt.connect(leave);p.open_story.connect(leave)
	if host.local_routes!=null:host.local_routes.launch.pressed.connect(leave)
	leave()
func _exit_tree()->void:
	if worker!=null:worker.wait_to_finish();worker=null
func leave()->void:
	if is_instance_valid(depot):depot.close()
	for b in [nav,confirm,mode,reload]:b.hide()
	route_pending=false;spoken=false
func open_guide()->void:
	if page==null:return
	if not page.visible:page.show_journal()
	page.other_tab_entered.emit()
	host._track_hunt=false;host._track_story=false;host.story_routing=false;page.tab="beginner";entry.hide()
	page._choices.clear();page.selected={};page.hunt_go.hide();page.hunt_action.hide();page.accept_go.hide();page.continue_go.hide();page.footer.hide();page.code.show();page.code.text="新手原任务";page.listing.size=Vector2(217,331)
	for k in page.pages:page.pages[k].modulate=Color(.8,.79,.8)
	for b in [nav,confirm,mode,reload]:b.show()
	if not loaded and not scanning:rescan()
	else:_list()
func rescan()->void:
	if scanning:return
	spoken=false;route_pending=false;loaded=false;scanning=true;data=Catalog.new();note="读取本机明文、地图和图块引用……";_list()
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("_single");return
	worker=Thread.new()
	if worker.start(data.scan.bind(host.skin.root))!=OK:worker=null;call_deferred("_single")
func _single()->void:
	data.scan(host.skin.root);_loaded()
func _loaded()->void:
	scanning=false;loaded=true;note=""
	if page.tab=="beginner":_list()
func _list()->void:
	order.clear();page.listing.clear()
	if not loaded:render();return
	for id in Catalog.IDS:
		if not data.records.has(id):continue
		order.append(id);var r:Dictionary=data.records[id]
		var prefix=("可走" if not r.read_only else ("缺图" if not r.end.is_empty() and not data.maps[r.end.map].complete else "资料"))
		page.listing.add_item(prefix+" "+id+" "+r.name)
	if selected not in order:selected=order[0] if not order.is_empty() else ""
	if selected!="":page.listing.select(order.find(selected))
	render()
func current()->Dictionary:return data.records.get(selected,{}) if loaded else {}
func terrain(m:Dictionary)->String:
	if m.complete:return "原格网可读，图层文件 %d/%d。"%[m.found,m.tiles]
	if not m.dmap and m.hint!="":return m.issue+"；另有同名 PUL 线索 %d/%d 图块引用在本机，不当作原地面。"%[m.found,m.tiles]
	return m.issue
func _body(control:RichTextLabel,value:String)->void:
	if control.text!=value:control.text=value
func render()->void:
	if page.tab!="beginner":return
	nav.text="走向接引人";nav.disabled=true;confirm.disabled=true;confirm.text="尚未当面确认";reload.disabled=scanning;mode.disabled=true
	var r=current()
	if r.is_empty():
		page.quest_name.text="◆  本机新手旅程";page.info.text="正在核对。" if scanning else "所选目录没有可读的新手任务记录。"
		page.goal.text="原图或记录不齐时，不会以竹林、缩略图或自编坐标代替。";page.prize.text="不发原版奖励。";page.status_note.text=note;return
	page.quest_name.text="◆  "+r.name;_body(page.info,host.model.clean(r.body))
	var lines=[]
	if r.id=="3752":lines.append("原表没有给出起始NPC或出生坐标。")
	else:lines.append("起："+str(r.start_check.detail))
	lines.append("终："+str(r.end_check.detail))
	var domains=[]
	for pt in [r.start,r.end]:
		if not pt.is_empty() and pt.map not in domains:domains.append(pt.map)
	for dom in r.extra:
		if dom not in domains:domains.append(dom)
	for dom in domains:
		if data.maps.has(dom):lines.append("地图 "+dom+" · "+terrain(data.maps[dom]))
	_body(page.goal,"\n".join(lines));page.goal.tooltip_text=page.goal.text
	var ph=flow.phase(host.model.profile,r) if selected==Catalog.START else 0
	var prize=host.model.clean(r.prize);var item_re=RegEx.new();item_re.compile("\\[item ([0-9]+) [0-9]+ [0-9]+ [0-9]+\\]")
	prize=item_re.sub(prize,"【物品编号 $1】",true)
	_body(page.prize,"原表奖励预览 · 本次不发放\n"+prize)
	if selected==Catalog.START:
		mode.disabled=r.read_only or ph!=0
		if not r.read_only and ph==0 and mode.button_pressed:
			var w:Dictionary=host.world.state()
			nav.disabled=not bool(w.get("external")) or w.map!=r.physical or w.source!=host.skin.root or w.engaged or not host.world.is_reachable_cell(Vector2i(r.end.cell[0],r.end.cell[1]))
			confirm.disabled=not (spoken and host.world.can_talk_source_quest() and flow._at(r,w,host.skin.root))
			confirm.text="记录本次走访" if not confirm.disabled else "抵达后按 F"
		if ph==1:confirm.text="本机已接引"
		elif ph<0:confirm.text="源数据已变"
	if selected=="3807":
		depot.render(r)
	nav.modulate=Color(.65,.62,.64) if nav.disabled else Color.WHITE
	confirm.modulate=Color(.65,.62,.64) if confirm.disabled else Color.WHITE
	if selected=="3807":return
	var l=note
	if l=="":
		if r.read_only:l=r.why
		elif ph==1:l="已当面走访；下一步从本机原表查武器店，不跳过鸡战。"
		elif ph<0:l="原记录改变，旧收据保留，不复用。"
		else:l="已核到原接引点；选仙隐城 "+str(r.physical)+"，勾选本地走访，走到NPC后按 F。"
	if selected=="3752" and r.read_only and data.maps.has("1000"):
		var m:Dictionary=data.maps["1000"]
		if not m.dmap and m.hint!="":l+=" · 同名表图块 %d/%d；缩略图不能当原图。"%[m.found,m.tiles]
	page.status_note.text=l;page.status_note.tooltip_text=l
func walk()->void:
	var r=current()
	if page.tab!="beginner" or r.is_empty() or nav.disabled:return
	if selected=="3807":depot.walk();return
	spoken=false;route_pending=false
	var n:Dictionary=r.end
	if host.world.navigate_source_quest(n.map,n.id,Vector2i(n.cell[0],n.cell[1])):route_pending=true;page.hide()
	else:note="原NPC地址或路径当前不可用，未移动。";render()
func here(domain:String,npc:String,cell:Vector2i)->bool:
	if selected=="3807":return depot.here(domain,npc,cell)
	var r=current()
	if not route_pending or not mode.button_pressed or selected!=Catalog.START or r.is_empty() or npc!=r.end.id or domain!=r.end.map or [cell.x,cell.y]!=r.end.cell or not host.world.can_talk_source_quest() or not flow._at(r,host.world.state(),host.skin.root):return false
	open_guide();spoken=true;route_pending=false;render();return true
func visit()->void:
	var r=current()
	if not page.visible or page.tab!="beginner" or confirm.disabled or not (spoken and host.world.can_talk_source_quest()):return
	if selected=="3807":depot.act();return
	var receipt=flow.receive(host.model.profile,data,host.world.state(),spoken,mode.button_pressed,host.story_writer)
	note=receipt.message;if receipt.ok:spoken=false
	render()
func _process(dt:float)->void:
	if worker!=null and not worker.is_alive():worker.wait_to_finish();worker=null;_loaded()
	tick+=dt
	if tick<.35:return
	tick=0.
	entry.visible=page.tab in ["active","available","archive","done"]
	if loaded and page.visible and page.tab=="beginner":render()
