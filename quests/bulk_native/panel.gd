extends Node
## Task catalog on demand. No automatic accept, F, map authority or rewards.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const Disk=preload("res://app/persistence.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Policy=preload("res://app/interaction_policy.gd")
const Review=preload("res://quests/bulk_native/reviewed_cemetery.gd")
const Dragon=preload("res://quests/bulk_native/reviewed_dragon_gate.gd")
const Native=preload("res://world/native_gate.gd")
var journal
var app
var world
var win:Window
var list:ItemList
var search:LineEdit
var all_rows:CheckButton
var opts={}
var note:Label
var detail:RichTextLabel
var prepare_btn:Button
var go:Button
var act:Button
var apply_btn:Button
var enable_btn:Button
var strict_btn:Button
var selected=""
var routed=""
var message=""
var catalog
var rules
var worker:Thread
var busy=""
var pending=""
var source=""
var slot=""
var profile_owner={}
var confirm:ConfirmationDialog
var intent={}
var cemetery_link
var dragon_link
func setup(j,a):
	name="BulkNativeQuest";journal=j;app=a;world=j.world;source=a.source;slot=a.SLOT;profile_owner=a.profile
	world.map_changed.connect(func(_id):routed="";if rules!=null:rules.cancel())
	cemetery_link=preload("res://quests/local_routes/cemetery_story_host.gd").new();add_child(cemetery_link);cemetery_link.setup(self)
	dragon_link=preload("res://quests/local_routes/cemetery_story_host.gd").new();add_child(dragon_link);dragon_link.setup(self,preload("res://quests/local_routes/dragon_gate_story_link.gd"))
func alive()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and app.screen=="world" and app.world_view==world and app.source==source and app.SLOT==slot and is_same(app.profile,profile_owner) and not app.training and not app.block_save and world.state().external and not world.state().tour and not (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func cancel():
	if is_instance_valid(cemetery_link):cemetery_link.close()
	if is_instance_valid(dragon_link):dragon_link.close()
	routed="";intent={};pending=""
	if rules!=null:rules.cancel()
	if is_instance_valid(confirm):confirm.hide()
	if is_instance_valid(win):win.hide()
func label(p,t:String)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#592f1f"));p.add_child(n);return n
func button(p,name_,t:String,fn:Callable)->Button:
	var b=Button.new();b.name=name_;b.text=t;b.pressed.connect(fn);p.add_child(b);return b
func create():
	if is_instance_valid(win):return
	win=Window.new();win.name="BulkNativeQuestWindow";win.title="原任务本机批量办理";win.size=Vector2i(705,515);win.min_size=Vector2i(450,320);win.content_scale_size=Vector2i(705,515);win.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;win.transient=true;win.exclusive=true;add_child(win);win.close_requested.connect(cancel)
	var skin=ColorRect.new();skin.color=Color("#d7ac7a");win.add_child(skin);skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);skin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if journal.skin!=null:
		var tex=journal.skin.image("missionbg1")
		if tex!=null:
			var bg=TextureRect.new();bg.texture=tex;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;skin.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad=MarginContainer.new();win.add_child(pad);pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for x in ["left","right","top","bottom"]:pad.add_theme_constant_override("margin_"+x,10)
	var col=VBoxContainer.new();pad.add_child(col)
	label(col,"原任务 Type6 / 31 · 现场对话、交物及已核墓地实地行动。目录≠已接。")
	var policy_row=HBoxContainer.new();col.add_child(policy_row)
	for z in [["allow_auto16_manual","手工Auto16"],["allow_closed_root_manual","原关闭任务手接"],["local_task_satchel","本机任务袋"]]:
		var b=CheckButton.new();b.text=z[1];policy_row.add_child(b);opts[z[0]]=b
	apply_btn=button(policy_row,"BulkApplyPolicy","应用选项",apply_options)
	var preset=HBoxContainer.new();col.add_child(preset)
	var cemetery=CheckButton.new();cemetery.text="墓地";cemetery.tooltip_text="默认关闭：原固定实地行动、10078现场手动及两条原心奖（本机数量）。";preset.add_child(cemetery);opts["reviewed_cemetery"]=cemetery
	var dragon=CheckButton.new();dragon.text="龙门关";dragon.tooltip_text="默认关：真实原地点探查及原正文明确的NPC任务物，严格前序。";preset.add_child(dragon);opts["reviewed_dragon_gate"]=dragon
	enable_btn=button(preset,"BulkEnableManual","启用明确单机补完",preset_.bind(true))
	strict_btn=button(preset,"BulkStrict","恢复严格",preset_.bind(false))
	label(preset,"仅切规则，不发奖。")
	var line=HBoxContainer.new();col.add_child(line)
	search=LineEdit.new();search.placeholder_text="搜索原任务号、名称、地图";line.add_child(search);search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;search.text_changed.connect(func(_t):populate())
	all_rows=CheckButton.new();all_rows.text="含待核/既有专线";line.add_child(all_rows);all_rows.toggled.connect(func(_b):populate())
	var mid=HSplitContainer.new();mid.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(mid)
	list=ItemList.new();list.custom_minimum_size.x=245;mid.add_child(list);list.item_selected.connect(choose);list.item_activated.connect(func(i):choose(i);prepare_selected())
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.selection_enabled=true;detail.custom_minimum_size.x=300;detail.add_theme_color_override("default_color",Color("#48291a"));mid.add_child(detail)
	note=label(col,"");note.custom_minimum_size.y=38
	var routes=HBoxContainer.new();col.add_child(routes);label(routes,"共享原域需已验证入口：")
	button(routes,"BulkCemeteryLink","墓地行旅",cemetery_link.open)
	button(routes,"BulkDragonLink","龙门关行旅",dragon_link.open)
	var a=HBoxContainer.new();col.add_child(a)
	prepare_btn=button(a,"BulkVerifyActual","核对双原图",prepare_selected)
	go=button(a,"BulkWalk","走向原NPC",walk)
	act=button(a,"BulkConfirm","本人确认",preview)
	button(a,"BulkRescan","重读本机",read_);
	button(a,"BulkClose","关闭",cancel)
	confirm=ConfirmationDialog.new();confirm.title="本人明确确认";confirm.ok_button_text="确认";confirm.cancel_button_text="取消";win.add_child(confirm);confirm.confirmed.connect(commit);confirm.canceled.connect(func():intent={})
func show_():
	create();win.popup_centered_clamped(Vector2i(705,515),.90)
func open():
	if not alive():return
	cancel();show_()
	if catalog==null or not catalog.ready or catalog.policy!=C.config():read_()
	else:populate()
func job_read(root_:String,extra_:String):
	var c=C.new();c.prepare(root_,extra_);return c
func job_verify(m,id:String):
	return {"id":id,"result":m.prepare_row(id)}
func start_worker(job:Callable,kind:String):
	busy=kind;worker=Thread.new()
	if OS.has_feature("web") and not OS.has_feature("threads"):
		worker=null;single.call_deferred(job);return
	if worker.start(job)!=OK:
		worker=null;single.call_deferred(job)
func single(job:Callable):completed(job.call())
func read_():
	if not alive() or busy!="":return
	routed="";intent={};pending="";message="读取两份明文任务表与实际原NPC、物品身份…"
	if rules!=null:rules.cancel()
	start_worker(job_read.bind(app.source,app.supplement),"read")
	refresh()
func completed(result):
	var job=busy;busy=""
	if not alive():return
	if job=="read":
		catalog=result;rules=K.new();rules.setup(catalog,journal.story_level_step)
		message=catalog.why
		if is_instance_valid(win) and win.visible:populate()
	elif job=="verify":
		message=str(result.result.message)
		if pending==result.id:pending=""
		refresh()
func _process(_dt):
	if worker!=null and not worker.is_alive():
		var r=worker.wait_to_finish();worker=null;completed(r)
func apply_options():
	if not alive() or busy!="" or catalog==null or not catalog.ready:return
	var p=C.config()
	if p.is_empty() or p!=catalog.policy:message="本机配置已变化，请重读后再调整。";refresh();return
	var patch=p.duplicate(true);patch.erase("schema")
	for k in opts:patch[k]=opts[k].button_pressed
	var r=Disk.write_json(C.LOCAL,patch)
	if not r.ok:message=r.message;refresh();return
	read_()
func preset_(enabled:bool):
	if not alive() or busy!="" or catalog==null or not catalog.ready:return
	for k in opts:opts[k].button_pressed=enabled
	apply_options()
func populate():
	if not is_instance_valid(list) or busy!="":return
	list.clear()
	if catalog!=null and catalog.ready:
		for k in opts:opts[k].set_pressed_no_signal(catalog.policy[k])
		var saved=K.ledger(app.profile).get("records",{})
		var keys=catalog.rows.keys();keys.sort_custom(func(a,b):return int(a)<int(b))
		var found=-1
		for id in keys:
			var r=catalog.rows[id];var filter=search.text.strip_edges().to_lower()
			if not all_rows.button_pressed and not r.blocked.is_empty() and not saved.has(id):continue
			var maps=str(r.get("start",{}).get("physical",""))+" / "+str(r.get("end",{}).get("physical",""))
			if filter!="" and not (id+" "+r.name+" "+maps).to_lower().contains(filter):continue
			var mark="·待核" if not r.blocked.is_empty() else "";if saved.has(id):mark="·已签收" if saved[id].phase==2 else ("·已接待核" if not r.blocked.is_empty() else "·已接")
			var idx=list.add_item("#%s %s %s"%[id,r.name,mark]);list.set_item_metadata(idx,id)
			if id==selected:found=idx
		if found>=0:list.select(found)
		else:selected=""
	refresh()
func choose(i:int):
	if busy!="" or i<0 or i>=list.item_count:return
	selected=str(list.get_item_metadata(i));routed="";intent={}
	if rules!=null:rules.cancel()
	refresh()
func prepare_selected():
	if busy!="" or not alive() or rules==null or selected=="" or prepare_btn.disabled:return
	routed="";rules.cancel();pending=selected;message="正在实际解码双原图并核精确可达NPC格…";start_worker(job_verify.bind(rules,selected),"verify");refresh()
func local_map_allowed(n:Dictionary)->bool:
	return not n.is_empty() and catalog.by_map.get(n.physical,[]).size()==1 and catalog.by_map[n.physical][0]==n.domain and app.journey.can_enter(n.physical)
func refresh():
	if not is_instance_valid(win):return
	for b in [prepare_btn,go,act,apply_btn,enable_btn,strict_btn]:b.disabled=true
	list.mouse_filter=Control.MOUSE_FILTER_IGNORE if busy!="" else Control.MOUSE_FILTER_STOP
	if busy!="":note.text=message;return
	if catalog==null or not catalog.ready:note.text=message if message!="" else "请重读本机原表。";return
	for b in [apply_btn,enable_btn,strict_btn]:b.disabled=false
	note.text="原%d条/精确字面%d/严格当前可核元数据%d/旧专线%d。 "%[catalog.summary.source_rows,catalog.summary.exact_literal,catalog.summary.metadata_ready,catalog.summary.reserved]+message
	if selected=="" or not catalog.rows.has(selected):detail.text="选择任务。实际双端原图、原NPC、角色与前置均通过才可办理；本机手动/任务袋选项明确是离线替代。";return
	var r=catalog.rows[selected];var q=rules.status(app.profile,selected,false)
	var text_="#%s %s · Type%s\n原等级 %s–%s / 原前置 %s\n原CanAccept=%s / Auto=%s\n"%( [r.id,r.name,r.type,r.lv_min,r.lv_max,r.previous,r.canaccept,r.auto])
	if not r.start.is_empty() and not r.end.is_empty():
		text_+="原起点 %s #%s 域%s %s\n原终点 %s #%s 域%s %s\n"%[r.start.name,r.start.id,r.start.domain,str(r.start.cell),r.end.name,r.end.id,r.end.domain,str(r.end.cell)]
	if r.auto=="16":text_+="本机手工Auto16替代（未执行原服务器触发）。\n"
	if r.previous=="0" and r.canaccept=="0":text_+="本机独立首接；原自动触发资格未知。\n"
	if r.kind=="handoff":text_+="原交物 %s #%s ×1；明确单机独立任务袋，不进入普通背包或售卖。\n"%[r.item_name,r.item]
	if r.has("reviewed"):
		text_+=(Dragon.detail(r.id) if r.reviewed.get("region","")=="dragon_gate" else Review.detail(r.id))+"\n"
		var rec=K.ledger(app.profile).get("records",{}).get(r.id,{})
		if r.kind=="field":
			var done=rec.get("extra",{}).get("done",{})
			if r.reviewed.tool!="":text_+="原旋风铲 #%s；仅本机任务专用，三点共用。\n"%r.reviewed.tool
			for f in r.reviewed.goals:
				text_+="%s %s %s → %s #%s\n"%[("已实地" if done.has(f.item) else "待实地"),f.name,str(f.cell),f.item_name,f.item]
		elif r.reviewed.heart:
			text_+="原心奖#2011659；本机数量%d（原数量字段未证，接任务冻结）。\n"%int(rec.get("extra",{}).get("heart_units",catalog.policy.heart_units))
	if not r.reward.is_empty():text_+="原经验%d / 金币%d / 元婴经验%d（元婴只显示）；本机经验除数%d / 银两除数%d，领取时冻结。\n"%[r.reward.hero,r.reward.gold,r.reward.yuan,catalog.policy.hero_xp_divisor,catalog.policy.silver_divisor]
	if not r.blocked.is_empty():text_+="原/本机未放行："+ "；".join(r.blocked)
	elif not q.ok or q.blocked!="":
		prepare_btn.disabled=false # diagnostic only; route/claim remain disabled
		text_+=str(q.get("blocked",q.get("message","")))
		if rules.verified_rows.has(selected):text_+="\n双原图和脚格已单独核验；仍不具备实际任务资格。"
	else:
		prepare_btn.disabled=false
		var real=rules.status(app.profile,selected)
		if real.ok and real.blocked=="":
			var n=real.target
			var here_=rules.actual(world,n)
			go.disabled=not here_ and not local_map_allowed(n)
			go.text=("走向当前原地点" if real.action=="field" else "走向当前原NPC") if here_ else "前往本机原图并寻路"
			if go.disabled:
				text_+="共享物理图须既有可靠原域入口，不能从普通图名赋域。\n"
				if n.domain=="2120":text_+="可用下方墓地行旅：原2110→2120，选用独立本机路径、双原图真实验证。\n"
				elif n.domain=="2080":text_+="可用下方龙门关行旅：唯一古洞10089→原2080，须双原图、本人现场，不认11321。\n"
			if real.action=="field":
				act.disabled=not rules.here_field(world,n)
				act.text="使用旋风铲" if r.reviewed.tool!="" else "本人实地探查"
				text_+="实际走到原格后重开任务窗口，明确点击一次。未到格或重复点击不发物。"
			else:
				act.disabled=rules.witness.get("id")!=selected or not rules.here(world,n)
				act.text="当面接取" if real.phase==0 else "当面交付一次"
				text_+="实际原图就绪；本人到真实原NPC格F后才能确认。"
		else:text_+=str(real.get("blocked","须核实际图"))
	detail.text=text_
func walk():
	if not alive() or busy!="" or rules==null or go.disabled:return
	var q=rules.status(app.profile,selected);if not q.ok or q.blocked!="" or not rules.fresh_row(q.row):return
	var id=selected;var n=q.target
	if not rules.actual(world,n):
		if not local_map_allowed(n) or world.state().map==n.physical:return
		if not app.select_world_map(n.physical):message="本机正常选图入口拒绝。";refresh();return
	if rules.route(app.profile,world,id):
		routed=id if q.action!="field" else "";win.hide();app.tell("实际走向原地点；到格后重开任务窗口，点击本人实地行动。不自动取物。" if q.action=="field" else "实际走向原NPC。到场后本人按F；未接取/发奖。")
	else:message="原地图域或路径变化，未移动。";refresh()
func pending_at()->bool:
	if routed=="" or busy!="" or not alive() or rules==null:return false
	var q=rules.status(app.profile,routed)
	return q.ok and q.blocked=="" and q.action!="field" and rules.here(world,q.target)
func from_here(dom:String,npc:String,cell:Vector2i)->bool:
	if not pending_at() or not rules.contact(app.profile,world,routed,dom,npc,cell):return false
	selected=routed;routed="";message="真实原NPC现场F；点击一次明确受领/交付。";show_();populate();return true
func preview():
	if act.disabled or not alive() or rules==null:return
	var q=rules.status(app.profile,selected)
	if not q.ok or q.blocked!="":refresh();return
	if q.action=="field" and not rules.contact_field(app.profile,world,selected):message="本人不在原准确脚格。";refresh();return
	intent={"id":selected}
	var review=Policy.review("none",0,["claim"])
	if review.confirm:confirm.dialog_text="明确本机任务受领/交付。 "+review.reason;confirm.popup_centered(Vector2i(450,170))
	else:commit()
func commit():
	var old=intent;intent={}
	if old.get("id")!=selected or not alive() or rules==null or not win.visible:return
	var r=rules.confirm(app.profile,world,selected,journal.depot_writer)
	message=r.message;app.tell(message);refresh()
func overview_row(o)->Dictionary:
	var n=catalog.summary.metadata_ready if catalog!=null and catalog.ready else 0
	return o._r("bulk_native","原任务批量办理 · Type6/31","guide","真实原表／明确本机补完","自动发现 exact 原身份、原单目标、原固定数字奖；真实地图与前置后才可本人F。","已核元数据%d条；不等于已可接。菜单可一键启用明确本机手动补完或恢复严格。"%n,"本机明确经验/银两折算；任务袋独立，原元婴只展示；不重复旧任务。")
