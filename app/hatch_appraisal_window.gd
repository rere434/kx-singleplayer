extends Window
const A=preload("res://game/hatch_appraisal.gd")
const Base=preload("res://app/egg_direct_window.gd")
const N={"hp":"初始生命","mp":"初始法力","atk":"初始攻击","def":"初始防御","agi":"初始敏捷","luck":"幸运"}
var service=A.new();var parent_view;var guide;var picker:OptionButton;var lookup:LineEdit;var cells:ItemList;var line:Label;var notice:Label;var result:Label
var pin_btn:Button
var forecast:Label
var fee_btn:Button;var batch_btn:Button;var ok_btn:Button;var cancel_btn:Button;var compare_btn:Button;var area="roster";var quote={};var chosen="";var cell_id="";var projected={}
func text(n,t:String)->Label:
	var l=Label.new();l.text=t;l.add_theme_color_override("font_color",Base.INK);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_child(l);return l
func open(parent_):
	parent_view=parent_;guide=Base.new();service.open(parent_.hub)
	title="选择对比幻兽 · 鉴定";size=Vector2i(700,540);min_size=Vector2i(580,440);transient=true;exclusive=true;close_requested.connect(queue_free)
	var border=PanelContainer.new();border.add_theme_stylebox_override("panel",Base.box(Color("#ecc299"),8));add_child(border);border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll=ScrollContainer.new();border.add_child(scroll)
	var pane=VBoxContainer.new();pane.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(pane)
	var bar=HBoxContainer.new();pane.add_child(bar);text(bar,"选择对比幻兽").size_flags_horizontal=Control.SIZE_EXPAND_FILL;guide.button(bar,"返回孵化所",queue_free)
	var sources=HBoxContainer.new();pane.add_child(sources);guide.button(sources,"身上",set_area.bind("roster"));guide.button(sources,"仓库",set_area.bind("home"));picker=OptionButton.new();picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sources.add_child(picker)
	picker.item_selected.connect(func(i):chosen=picker.get_item_metadata(i);quote={};refresh(false))
	pin_btn=guide.button(sources,"设作主格对比",pin_choice);pin_btn.name="PinHatchComparison"
	var uidrow=HBoxContainer.new();pane.add_child(uidrow);lookup=LineEdit.new();lookup.placeholder_text="本机个体UID（非原身份牌）";lookup.size_flags_horizontal=Control.SIZE_EXPAND_FILL;uidrow.add_child(lookup);guide.button(uidrow,"查找",find_uid)
	line=text(pane,"");cells=ItemList.new();cells.name="HatchMatureCompareList";cells.custom_minimum_size.y=110;cells.add_theme_color_override("font_color",Base.INK);cells.add_theme_stylebox_override("panel",Base.box(Color("#fff0d4")));pane.add_child(cells)
	cells.item_selected.connect(func(i):cell_id=cells.get_item_metadata(i);quote={};refresh(false))
	var row=HBoxContainer.new();pane.add_child(row)
	fee_btn=guide.button(row,"鉴定选中双方",preview.bind(false));batch_btn=guide.button(row,"同种成熟蛋批量鉴定",preview.bind(true));compare_btn=guide.button(row,"对比属性",compare)
	notice=text(pane,"");result=text(pane,"");result.custom_minimum_size.y=65
	forecast=text(pane,"");forecast.name="HatchFusionProjection"
	var yes=HBoxContainer.new();pane.add_child(yes);ok_btn=guide.button(yes,"确认扣本机银两",commit_offer);cancel_btn=guide.button(yes,"取消",cancel_offer)
	refresh(true);popup_centered()
func _exit_tree():
	if is_instance_valid(guide):guide.free()
func pin_choice():
	if parent_view.pin_reference(service,chosen):
		queue_free()
	else:
		notice.text="这只个体未鉴定、位置有变或身份未核；未选取，也不会自动扣费。"
func set_area(loc:String):
	area=loc;chosen="";cell_id="";quote={};refresh(true)
func find_uid():
	var x=lookup.text.strip_edges();var all=service.subjects(parent_view.profile)
	if not all.has(x) or all[x].where not in ["roster","home"]:
		quote={};result.text="";forecast.text="";ok_btn.hide();cancel_btn.hide();notice.text="没有在本机身上/仓库查到这只个体。";return
	area=all[x].where;chosen=x;cell_id="";quote={};refresh(true)
func refresh(rebuild:bool):
	projected=service.subjects(parent_view.profile);var d=service.record(parent_view.profile)
	if rebuild:
		picker.clear();var keys=projected.keys();keys.sort()
		for uid in keys:
			var s=projected[uid]
			if s.where!=area:continue
			picker.add_item("%s · %s　%s"%[s.name,s.key,"已鉴定" if service.known(d,s) else "未鉴定"]);picker.set_item_metadata(picker.item_count-1,uid)
			if uid==chosen:picker.select(picker.item_count-1)
		if picker.item_count:chosen=picker.get_item_metadata(picker.selected)
		else:chosen=""
	cells.clear();var selected=projected.get(chosen,{});var eligible=[]
	if not selected.is_empty():
		for uid in projected:
			var s=projected[uid]
			if s.where=="cell" and s.type==selected.type and s.due<=parent_view.hub.now():eligible.append(s)
		eligible.sort_custom(func(a,b):return a.key<b.key)
		for s in eligible:
			cells.add_item("%s　%s　%s"%[s.key,s.name,"已鉴定" if service.known(d,s) else "未鉴定"]);cells.set_item_metadata(cells.item_count-1,s.uid)
			if s.uid==cell_id:cells.select(cells.item_count-1)
	if eligible.is_empty():cell_id=""
	elif cells.get_selected_items().is_empty():cells.select(0);cell_id=cells.get_item_metadata(0)
	line.text=("身上" if area=="roster" else "仓库")+"｜"+(selected.name+"　UID: "+chosen if chosen!="" else "无可核实个体")+"\n孵化格仅列成熟的同种个体，共"+str(eligible.size())+"只。"
	pin_btn.disabled=selected.is_empty() or not service.known(d,selected) or not service.current()
	if not service.current():line.text+="\n缺原鉴定提示，无法收费或比较。"
	ok_btn.visible=not quote.is_empty();cancel_btn.visible=not quote.is_empty();compare_btn.disabled=chosen=="" or cell_id==""
	fee_btn.disabled=compare_btn.disabled or not service.current();batch_btn.disabled=fee_btn.disabled
	result.text="";forecast.text=""
func cancel_offer():quote={};ok_btn.visible=false;cancel_btn.visible=false;notice.text="已取消，未扣费。"
func preview(group:bool):
	quote={};result.text="";forecast.text=""
	var d=service.record(parent_view.profile);var picks=[]
	if group:
		for i in cells.item_count:
			var u=cells.get_item_metadata(i)
			if not service.known(d,projected[u]):picks.append(u)
	else:
		for u in [chosen,cell_id]:
			if projected.has(u) and not service.known(d,projected[u]):picks.append(u)
	if picks.is_empty():notice.text="没有需要鉴定的同种个体。";ok_btn.visible=false;cancel_btn.visible=false;return
	var q=service.offer(parent_view.profile,picks);notice.text=q.message
	if q.ok:quote=q
	ok_btn.visible=not quote.is_empty();cancel_btn.visible=ok_btn.visible
func commit_offer():
	if quote.is_empty():return
	var r=service.pay(parent_view.profile,quote)
	if not r.ok:notice.text=r.message;return
	if not parent_view.persist(r):notice.text="保存失败，原有银两和未鉴定状态保留。";return
	quote={};refresh(true);notice.text=r.message;parent_view.refresh()
func compare():
	quote={};ok_btn.visible=false;cancel_btn.visible=false
	var r=service.compare(parent_view.profile,chosen,cell_id,parent_view.fusion_values);result.text="";notice.text=r.message;forecast.text=""
	if not r.ok:return
	var parts=[]
	var forecast_ok=r.absorption.get("ok",false)
	for k in A.FIELDS:
		var v=r.rows[k];var label="%s：主宠 %d｜成蛋 %d（差 %+d）"%[N[k],v.main,v.egg,v.diff]
		if forecast_ok:label+="　若幻化 +%d → %d"%[r.absorption.gains[k],r.absorption.after[k]]
		parts.append(label)
	result.text="\n".join(parts)
	forecast.text=("单副宠预估，按本局比例 %.1f%%、各项权重和取整。需先领取，主副宠等级、主宠星级、槽位、当日次数与幸运草等仍以幻化台为准。不是原服评分；未消费，也未改变个体。"%(float(r.absorption.rate)*100.)) if forecast_ok else r.absorption.message
