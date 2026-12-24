extends Node
## The ordinary quest journal hosts both visits; the money dialogue is a clearly marked local service.
const Interaction=preload("res://app/interaction_policy.gd")
const Flow=preload("res://quests/newplayer/warehouse.gd")
var ui
var proof
var proof_for=""
var bank:Window
var bal:Label
var amount:LineEdit
var choices:HBoxContainer
var confirm:Button
var deposit_btn:Button
var withdraw_btn:Button
var cancel:Button
var pending={}
func setup(p)->void:
	ui=p
	ui.page.visibility_changed.connect(func():
		if not ui.page.visible:ui.spoken=false;close())
func close()->void:
	pending={}
	if is_instance_valid(bank):bank.hide()
func p()->Dictionary:return ui.host.model.profile
func valid_site(r:Dictionary)->bool:
	return proof!=null and proof.phase=="ready" and ui.mode.button_pressed and ui.spoken and not r.is_empty() and ui.host.world.can_talk_source_quest() and Flow.onsite(p(),ui.data,r,ui.host.world.state())
func active()->bool:
	return ui.page.visible and ui.page.tab=="beginner" and ui.selected==Flow.ID and ui.loaded and not ui.scanning
func terrain_ok(r:Dictionary)->bool:
	if r.read_only or ui.host.world.state().map!=r.physical:return false
	var key=ui.data.root+"|"+r.stamp+"|"+str(ui.data.get_instance_id())
	if proof==null or proof_for!=key:
		proof=preload("res://world/map_terrain_check.gd").new();proof_for=key;proof.begin(ui.host.world._s,r.physical)
	if proof.phase=="checking":proof.step(2,2000)
	return proof.phase=="ready"
func _process(_dt:float)->void:
	if proof!=null and proof.phase=="checking" and ui!=null and active():proof.step(4,2500)
func render(r:Dictionary)->void:
	var s=Flow.phase(p(),r);var n=Flow.target(p(),r)
	ui.mode.disabled=r.read_only or s<0 or not Flow.allowed(p(),r)
	ui.nav.text="走向"+str(n.get("name","原NPC"))
	var w:Dictionary=ui.host.world.state();var ready=terrain_ok(r);var can=ready and not ui.mode.disabled and ui.mode.button_pressed and ui.host.depot_writer.is_valid()
	ui.nav.disabled=not (can and w.external and not w.get("tour",true) and not w.engaged and w.source==ui.host.skin.root and w.map==r.physical and str(w.get("known_travel_domain","")) in ["",n.map] and ui.host.world.is_reachable_cell(Vector2i(n.cell[0],n.cell[1])))
	ui.confirm.disabled=not (can and valid_site(r))
	ui.confirm.text=["向娘娘接取","当面咨询仓库","打开本机银库"][clampi(s,0,2)] if not ui.confirm.disabled else "抵达后按 F"
	var msg=ui.note
	if msg=="":
		if r.read_only:msg=r.why
		elif s<0:msg="原资料已变或收据无效；旧存档保留。"
		elif not Flow.allowed(p(),r):msg="需要正式角色；未完成时按本机原表限1至50级。"
		elif not ui.host.depot_writer.is_valid():msg="当前不在可保存的正式探索中。"
		elif w.map!=r.physical:msg="请在正式探索进入本机仙隐城；此页不代为传送。"
		elif not ready:msg=(str(proof.why) if proof!=null and proof.phase=="failed" else "正在逐块解码原地表；通过前不接取或存取。")
		elif s==0:msg="勾选本地走访，先到圣衣娘娘处接取；不代写原服旗标。"
		elif s==1:msg="已接取，请当面向仓库老板咨询。存取银两不是任务条件。"
		else:msg="两站走访均已留档。可再到本人处使用个人银库（单机功能）。"
	ui.page.status_note.text=msg;ui.page.status_note.tooltip_text=msg
func walk()->void:
	var n=Flow.target(p(),ui.current());ui.spoken=false;ui.route_pending=false
	if ui.host.world.navigate_source_quest(n.map,n.id,Vector2i(n.cell[0],n.cell[1])):ui.route_pending=true;ui.page.hide()
	else:ui.note="原NPC位置或路径不可用；没有远程交谈。";ui.render()
func here(domain:String,id:String,cell:Vector2i)->bool:
	var r:Dictionary=ui.current()
	if not ui.route_pending or not ui.mode.button_pressed or r.is_empty() or not ui.host.world.can_talk_source_quest() or not Flow.onsite(p(),ui.data,r,ui.host.world.state()):return false
	var n=Flow.target(p(),r)
	if n.id!=id or n.map!=domain or n.cell!=[cell.x,cell.y]:return false
	ui.open_guide();ui.spoken=true;ui.route_pending=false;ui.render();return true
func act()->void:
	var r:Dictionary=ui.current()
	if not active() or not valid_site(r):return
	if not proof.unchanged():ui.note="原地表已变，请重读；未改档。";ui.render();return
	var s=Flow.phase(p(),r)
	if s==2:
		if not ui.data.fresh(r):ui.note="原资料发生变化，银库未开。";ui.render();return
		open_bank();return
	var result=Flow.commit(p(),ui.data,r,ui.host.world.state(),true,ui.host.depot_writer,"receive" if s==0 else "visit")
	ui.note=result.message;if result.ok and s==0:ui.spoken=false
	ui.render()
func label_(v:String)->Label:
	var t=Label.new();t.text=v;t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return t
func button_(h:Control,v:String,cb:Callable)->Button:
	var b=Button.new();b.text=v;h.add_child(b);b.pressed.connect(cb);return b
func open_bank()->void:
	if not is_instance_valid(bank):
		bank=Window.new();bank.title="仓库老板 · 本机个人银库";bank.name="LocalSilverDepot";bank.visible=false;bank.exclusive=true;bank.transient=true;bank.size=Vector2i(476,255);bank.min_size=Vector2i(420,240);ui.page.add_child(bank);bank.close_requested.connect(close)
		var pad=MarginContainer.new();bank.add_child(pad);pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for k in ["margin_left","margin_right","margin_top","margin_bottom"]:pad.add_theme_constant_override(k,13)
		var v=VBoxContainer.new();v.add_theme_constant_override("separation",8);pad.add_child(v)
		v.add_child(label_("仓库老板 · 个人银库｜仅此存档的银两，不存道具。不连接原服，不收手续费。"));bal=label_("");v.add_child(bal)
		amount=LineEdit.new();amount.placeholder_text="输入正整数银两";amount.max_length=10;v.add_child(amount);amount.text_changed.connect(func(_s):pending={};refresh())
		choices=HBoxContainer.new();v.add_child(choices);deposit_btn=button_(choices,"存入",stage.bind("deposit"));deposit_btn.name="BankDeposit";withdraw_btn=button_(choices,"取出",stage.bind("withdraw"));withdraw_btn.name="BankWithdraw";confirm=button_(choices,"确认",transfer);confirm.name="BankOptionalConfirm";cancel=button_(choices,"返回",close)
	pending={};amount.text="";refresh();bank.popup_centered();amount.grab_focus()
func refresh()->void:
	if not is_instance_valid(bank):return
	var st:Dictionary=p().get(Flow.KEY,{})
	bal.text="随身：%d    银库：%d"%[int(p().get("gold",0)),int(st.get("silver",0))]
	var raw=amount.text;var n=int(raw);var valid=raw.is_valid_int() and str(n)==raw and n>=1 and n<=Flow.CAP
	deposit_btn.text="存入 "+str(n) if valid else "存入";withdraw_btn.text="取出 "+str(n) if valid else "取出"
	deposit_btn.disabled=not valid or n>int(p().get("gold",0));withdraw_btn.disabled=not valid or n>int(st.get("silver",0))
	confirm.visible=not pending.is_empty()
	if confirm.visible:confirm.text="确认%s %d"%[("存入" if pending.op=="deposit" else "取出"),pending.amount]
func stage(op:String)->void:
	pending={}
	if not is_instance_valid(bank) or not active() or not bank.visible or not valid_site(ui.current()):close();return
	var raw=amount.text;var n=int(raw);var old=p().get(Flow.KEY,{})
	if not raw.is_valid_int() or str(n)!=raw or n<1 or n>Flow.CAP:refresh();bal.text+=" · 请输入不带符号的正整数。";return
	if op not in ["deposit","withdraw"] or not old is Dictionary or not old.has("rev") or Flow.phase(p(),ui.current())!=2:close();return
	pending={"op":op,"amount":n,"rev":int(old.rev),"wallet":int(p().gold)}
	# This is a reversible movement of already owned silver, NOT spending.
	# Do not apply the economic high-price threshold to its amount.
	var policy=Interaction.review("none",0,["ordinary_transfer"])
	if policy.confirm:refresh();bal.text+=" · "+policy.reason
	else:transfer()
func transfer()->void:
	if pending.is_empty():return
	if not active() or not is_instance_valid(bank) or not bank.visible or not valid_site(ui.current()):close();return
	var req=pending.duplicate();pending={}
	if not proof.unchanged():close();ui.note="原地表已变，未移动银两。";ui.render();return
	var result=Flow.commit(p(),ui.data,ui.current(),ui.host.world.state(),true,ui.host.depot_writer,req.op,req.amount,req.rev,req.wallet)
	# A double click on the old amount cannot accidentally move it twice.
	if result.ok:amount.text=""
	refresh();bal.text+=" · "+result.message;ui.note=result.message;ui.render()
