extends Window
## Existing warm local item-use layout; only own real body timers and inventory.
signal updated(message:String)
const Role=preload("res://game/role_creation.gd")
const Interaction=preload("res://app/interaction_policy.gd")
var model
var profile:Dictionary={}
var writer:Callable
var target_picker:OptionButton
var item_picker:OptionButton
var request:Button
var approve:Button
var cancel_btn:Button
var current_info:Label
var status:Label
var info:Label
var mode_info:Label
var token=0
var last=-1
var shown_quote={}
var shown_before={}
var shown_key=""
var shown_item=""
var shown_risk={}
var busy=false
func lab(p:Node,val:String,sz:int=15)->Label:
	var l=Label.new();l.text=val;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("#573728"));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;p.add_child(l);return l
func btn(p:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=31;p.add_child(b);b.pressed.connect(cb);return b
func open(p:Dictionary,service,sink:Callable,selected:String=""):
	name="ExperienceDraughtsWindow";title="经验丹 · 独立身体药效";size=Vector2i(510,405);min_size=Vector2i(450,350);transient=true;exclusive=true;close_requested.connect(close)
	profile=p;model=service;writer=sink
	var fill=PanelContainer.new();fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#ddb88a");skin.border_color=Color("#a4744d");skin.set_border_width_all(1);skin.set_content_margin_all(12);fill.add_theme_stylebox_override("panel",skin);add_child(fill)
	var body=VBoxContainer.new();body.add_theme_constant_override("separation",7);fill.add_child(body)
	lab(body,"经验丹",22);lab(body,"选择本人、本人元婴或真实有身份幻兽（战外）",14)
	target_picker=OptionButton.new();target_picker.name="ExperienceTarget";body.add_child(target_picker)
	for k in ["hero","yuan"]+p.get("pets",{}).keys().map(func(i):return "pet/"+str(i)):
		var who=model.target(p,k)
		if not who.is_empty():target_picker.add_item(who.name);target_picker.set_item_metadata(target_picker.item_count-1,k)
	target_picker.item_selected.connect(func(_i):discard())
	current_info=lab(body,"",14);mode_info=lab(body,"",13)
	item_picker=OptionButton.new();item_picker.name="ExperienceHeld";body.add_child(item_picker);item_picker.item_selected.connect(func(_i):discard())
	info=lab(body,"",15);info.custom_minimum_size.y=52
	var row=HBoxContainer.new();body.add_child(row);request=btn(row,"服用1枚",preview);request.name="UseOneExperienceDose";approve=btn(row,"确认服用",finish);approve.name="ConfirmExperienceDoseRisk";cancel_btn=btn(row,"取消",discard);btn(row,"关闭",close)
	status=lab(body,"官网和本地表有差异，已付药效锁定原模式/时长；仅真实普通胜利分得的自身份额。",13)
	rebuild(selected);refresh();popup_centered()
func rebuild(selected:String=""):
	item_picker.clear();var ix=-1
	for id in model.items:
		var n=profile.get("inventory",{}).get(id,0)
		if not Role._exact_int(n,1,999999):continue
		item_picker.add_item("%s ×%d"%[model.items[id].name,int(n)]);item_picker.set_item_metadata(item_picker.item_count-1,id)
		if id==selected:ix=item_picker.item_count-1
	if item_picker.item_count:item_picker.select(maxi(0,ix))
func key()->String:return str(target_picker.get_item_metadata(target_picker.selected)) if target_picker.selected>=0 else ""
func item()->String:return str(item_picker.get_item_metadata(item_picker.selected)) if item_picker.selected>=0 else ""
func refresh():
	var t=model.now();var active=model.active_record(profile,key(),t)
	current_info.text="当前：无有效经验丹。" if active.is_empty() else "当前：+%d%%，剩余%d秒（%s）"%[int(active.pct),maxi(0,int(active.until)-t),"官网" if active.mode=="guide" else "5670表"]
	mode_info.text="新药口径：%s；30分钟原时长，本机%d秒。"%["官网5/10/15/20%" if model.cfg.get("mode")=="guide" else "5670表四种100%",int(model.cfg.get("duration_seconds",0))] if not model.cfg.is_empty() and model.cfg.get("enabled",false) else "新药配置关闭或无效；已经付费的有效记录仍按原选择。"
	var r=model.check(profile,key(),item(),t)
	var risk=_risk_for(item())
	info.text=r.message if not r.ok else "%s · %s"%[r.name,r.message]
	if r.ok and not active.is_empty():info.text+="\n将替换当前 +%d%% 药效（不叠加或保留旧剩余时间）。"%int(active.pct)
	if r.ok and risk.confirm:info.text+="\n"+str(risk.reason)
	request.disabled=not r.ok or token!=0 or busy or not risk.valid;approve.visible=token!=0;cancel_btn.visible=token!=0;last=t
	approve.disabled=token==0;cancel_btn.disabled=token==0
	if token==0:
		shown_quote=r.duplicate(true);shown_before=profile.duplicate(true);shown_key=key();shown_item=item();shown_risk=risk
func _risk_for(id:String)->Dictionary:
	# Actual original 5/7-level recipes require the preceding cooked pill
	# and another three/four herbs (no actual shop price is published).
	# Use conservative one-confirm UI for this higher chained consumption;
	# do not invent a rare flag or market price for the original product.
	var upper=int(model.items.get(id,{}).get("level",0))>=5
	var r=Interaction.review("none",0,["consume_instance"] if upper else ["stack_use"])
	if upper and r.valid:r.reason="高阶连锁丹方（本机谨慎确认一次，非原稀有等级判定）。"
	return r
func _process(_dt:float):
	if visible and is_instance_valid(target_picker) and model.now()!=last:refresh()
func discard():
	model.cancel();token=0;status.text="已取消，经验丹和当前药效不变。";refresh()
func _expired():
	model.cancel();token=0;refresh();status.text="实际物品、目标或药效已变化，未服用，请重新核对。"
func preview()->void:
	if busy or token!=0 or request.disabled:return
	if not shown_quote.get("ok",false) or profile!=shown_before or key()!=shown_key or item()!=shown_item or _risk_for(item())!=shown_risk:
		_expired();return
	var q=model.quote(profile,key(),item())
	if not q.get("ok",false):model.cancel();refresh();status.text=q.message;return
	token=int(q.get("token",0));var proof=q.duplicate(true);proof.erase("token")
	if token<=0 or proof!=shown_quote:_expired();return
	if shown_risk.confirm:status.text=q.message+" "+str(shown_risk.reason);refresh();return
	finish()
func finish()->void:
	if busy or token<=0:return
	var id=item();var tk=token;token=0
	busy=true
	var q=model.commit(profile,tk,writer)
	busy=false;status.text=q.message
	if q.ok:rebuild(id);updated.emit(q.message)
	refresh()
func close():
	model.cancel();token=0;queue_free();hide()
