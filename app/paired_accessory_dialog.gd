extends AcceptDialog
const Pair=preload("res://game/paired_reserve.gd")
signal changed
var system=Pair.new()
var p:Dictionary
var book
var writer:Callable
var kind=""
var list:VBoxContainer
var result:Label
var check:ConfirmationDialog
var pending={}
var actions:Dictionary={}
var inspect_btn:Button
var last_comparison:Dictionary={}
func setup(person:Dictionary,b,write:Callable,slot:String)->void:
	p=person;book=b;writer=write;kind=slot;title="指环2 · 单机实物" if kind=="ring" else "耳环2 · 单机实物"
	min_size=Vector2i(550,350);get_ok_button().text="关闭"
	var wrap=VBoxContainer.new();add_child(wrap);var note=Label.new();wrap.add_child(note);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.text="第二格存放独立实物。戴入会从普通背包取走一件，另一件的追加、孔和附灵不会被复制。卸下时保留原号和耐久。"
	var scroll=ScrollContainer.new();wrap.add_child(scroll);scroll.custom_minimum_size.y=160
	list=VBoxContainer.new();scroll.add_child(list);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result=Label.new();wrap.add_child(result);result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	check=ConfirmationDialog.new();add_child(check);check.title="确认移动这一件？";check.confirmed.connect(commit);check.canceled.connect(func():pending={};system.cancel())
	inspect_btn=check.add_button("看战前五维",false,"compare")
	check.custom_action.connect(compare_candidate)
	confirmed.connect(queue_free);canceled.connect(queue_free);render()
func action(key:String,text:String,op:String,id:String,uid:String,tip:String="")->void:
	var bb=Button.new();list.add_child(bb);bb.text=text;bb.tooltip_text=tip.strip_edges();actions[key]=bb
	bb.pressed.connect(func():
		pending=system.quote(p,book,op,id,uid)
		if not pending.ok:result.text=pending.message;pending={};return
		last_comparison={};inspect_btn.visible=op in ["wear","rest","take","take_mark"]
		check.dialog_text=pending.message+("\n"+tip.strip_edges() if not tip.is_empty() else "");check.popup_centered()
	)
func render()->void:
	for child in list.get_children():list.remove_child(child);child.queue_free()
	actions.clear();var x=Pair.inspect(p)
	if x.is_empty():result.text="独立实物记录异常，不会移动物品。";return
	for id in Pair.TYPE:
		if Pair.TYPE[id]!=kind or not p.inventory.has(id) or not book.catalog.items.has(id):continue
		var r=book.catalog.items[id];action("take:"+id,"戴入背包实物 · "+str(r.szName)+"（普通库存 "+str(int(p.inventory[id]))+"）","take",id,"")
	var ledger=Pair.Add.inspect(p)
	for id in ledger.get("pieces",{}):
		var mark=ledger.pieces[id]
		if Pair.Marks.kind(id)!=kind or not Pair.Marks.shape(mark) or not book.catalog.items.has(id) or p.get("equipment_slots",{}).get(kind,"")==id:continue
		action("marked:"+id,"按原实物号戴入 · "+str(book.catalog.items[id].szName)+" #"+str(int(mark.uid))+" · +"+str(int(mark.rank)),"take_mark",id,"",Pair.details({"id":id,"uid":mark.uid,"wear":mark.get("wear",0),"mark":mark}))
	for uid in x.pieces:
		var v=x.pieces[uid]
		if Pair.Marks.kind(v.id)!=kind:continue
		var r=book.catalog.items.get(v.id,{});var label=str(r.get("szName",v.id))+" #"+uid;var tip=Pair.details(v)
		if int(v.wear)>0:action("repair:"+uid,"修理 "+label+"（已耗 "+str(int(v.wear)/10.0)+" 耐久）","repair","",uid,tip)
		if x.slots.get(kind,"")==uid:action("rest:"+uid,"已戴 · "+label+" · 卸回独立格","rest","",uid,tip)
		else:action("wear:"+uid,"独立格 · "+label+" · 再次佩戴","wear","",uid,tip);action("return:"+uid,"同一号转回普通背包 · "+label,"return","",uid,tip)
		if x.slots.get(kind,"")!=uid and p.get("equipment_slots",{}).get(kind,"")!=v.id and ledger.get("pieces",{}).has(v.id):
			var other=ledger.pieces[v.id];action("swap:"+uid,"与普通背包同款 #"+str(int(other.uid))+" 互换 · "+label,"swap","",uid,"独立格："+tip+"\n普通背包："+Pair.details({"id":v.id,"uid":other.uid,"wear":other.get("wear",0),"mark":other}))
	if actions.is_empty():result.text="本角色没有适用实物。普通饰品铺可买松香戒指、龙魂耳坠、天云耳坠；不自动发放。"
func commit()->void:
	if pending.is_empty():return
	var q=pending;pending={};var out=system.confirm(p,book,q.token,writer);render();result.text=out.message
	if out.ok:changed.emit()

func compare_candidate(action_name:StringName):
	if action_name!=&"compare" or not pending.get("ok",false) or system.armed.is_empty() or not check.visible or not inspect_btn.visible:return
	var snapshot=system.armed
	if snapshot.profile!=p or snapshot.token!=pending.token:
		check.dialog_text="角色已改变，取消后重选。";return
	last_comparison=preload("res://game/physical_wear_comparison.gd").diff(p,snapshot.facts.candidate,book)
	check.dialog_text=pending.message+"\n\n"+str(last_comparison.message)
