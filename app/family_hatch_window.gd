extends Window
const Policy=preload("res://app/interaction_policy.gd")
const SlotButton=preload("res://app/source_slot_button.gd")
var busy=false;var selected_binding={}
## Reference: source hatch03_1 (four horizontal tabs, 5 × 2 open cells),
## hatch06/07 (species picker, paid quantity shortcuts). Render code, not copied art.
signal changed(text:String)
const Base=preload("res://app/egg_direct_window.gd")
const Service=preload("res://game/family_incubator.gd")
const TONES=[Color("#eea577"),Color("#b69bdb"),Color("#8ebecb"),Color("#acd17a")]
var model
var fusion_values:Dictionary={}
var hub=Service.new()
var profile:Dictionary
var writer:Callable
var family="人形系"
var tabs={}
var entry:OptionButton
var quantity:SpinBox
var source_line:Label
var cash:Label
var detail:Label
var msg:Label
var cells=[]
var mature_appraiser
var faces={}
var face:TextureRect
var quote={}
var shortcuts={}
var preview_held:Button
var preview_exchange:Button
var confirm:Button
var cancel_btn:Button
var claim:Button
var repurchase_window
var appraisal_window
var active_idx=-1
var painted_at=0
var visible_records={}
# Window-local identity; never a saved purchase, permanent marker, or roster key shortcut.
var pinned={}
var compare_service
var ref_icon:TextureRect
var ref_line:Label
var hover_note:Label
var clear_ref:Button
var hovered=-1
const AXES=[["hp","生命"],["mp","法力"],["atk","攻击"],["def","防御"],["agi","敏捷"],["luck","幸运"]]
var control
func label(parent:Node,t:String,n:int=14)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",Base.INK);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func button(p:Node,t:String,cb:Callable)->Button:
	var b=control.button(p,t,cb);b.custom_minimum_size.y=28;return b
func open(p:Dictionary,path:String,births,sink:Callable)->void:
	control=Base.new();profile=p;writer=sink;model=Service.P.source(path,births,true);hub.open(model)
	title="幻兽批量孵化所";size=Vector2i(780,530);min_size=Vector2i(665,480);transient=true;exclusive=true
	close_requested.connect(queue_free)
	var border=PanelContainer.new();border.add_theme_stylebox_override("panel",Base.box(Color("#e8b78b"),8));add_child(border);border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base=VBoxContainer.new();border.add_child(base);base.add_theme_constant_override("separation",6)
	var head=HBoxContainer.new();base.add_child(head)
	label(head,"幻兽批量孵化所",21).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(head,"鉴定 / 对比",open_appraisal).name="OpenHatchAppraisal"
	button(head,"成蛋处置",open_repurchase).name="OpenHatchRepurchase"
	button(head,"返回旧孵化位",queue_free).size_flags_horizontal=Control.SIZE_SHRINK_END
	var line=HBoxContainer.new();base.add_child(line)
	for i in Service.E.Categories.size():
		var f=Service.E.Categories[i];var tab=button(line,f,show_family.bind(f));tab.add_theme_stylebox_override("normal",Base.box(TONES[i]));tabs[f]=tab
	var info=HBoxContainer.new();base.add_child(info)
	var left=VBoxContainer.new();left.custom_minimum_size.x=184;info.add_child(left)
	var compare_bar=HBoxContainer.new();left.add_child(compare_bar)
	ref_icon=TextureRect.new();ref_icon.custom_minimum_size=Vector2(34,34);ref_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;ref_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;ref_icon.visible=false;compare_bar.add_child(ref_icon)
	ref_line=label(compare_bar,"尚未指定已鉴定对比幻兽。",13);ref_line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	clear_ref=button(left,"清除对比",clear_reference);clear_ref.visible=false
	label(left,"同系幻兽 · 选择兑换",17)
	entry=OptionButton.new();entry.name="FamilyHatchSpecies";entry.add_theme_color_override("font_color",Base.INK);entry.add_theme_stylebox_override("normal",Base.box(Color("#fff1cd")));left.add_child(entry)
	entry.item_selected.connect(func(_i):cancel_offer();refresh())
	var qrow=HBoxContainer.new();left.add_child(qrow);label(qrow,"数量");quantity=SpinBox.new();quantity.min_value=1;quantity.max_value=Service.SLOTS;quantity.step=1;quantity.value=1;qrow.add_child(quantity)
	quantity.value_changed.connect(func(_v):cancel_offer();refresh())
	var quick=HBoxContainer.new();left.add_child(quick)
	for n in [2,5,10,0]:
		var b=button(quick,str(n) if n else "全部",preset.bind(n));shortcuts[n]=b
	cash=label(left,"")
	var face_row=HBoxContainer.new();left.add_child(face_row);face=TextureRect.new();face.custom_minimum_size=Vector2(35,35);face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face_row.add_child(face)
	source_line=label(face_row,"");source_line.custom_minimum_size.x=128
	preview_exchange=button(left,"兑换并入格",prepare.bind("exchange"));preview_exchange.name="FamilyExchange"
	preview_held=button(left,"放入已持实物",prepare.bind("held"));preview_held.name="FamilyHeld"
	var right=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;info.add_child(right)
	label(right,"已开孵化格　每系 10 格",17)
	var grid=GridContainer.new();grid.columns=5;grid.name="FamilySlots";right.add_child(grid)
	for i in Service.SLOTS:
		var cell=SlotButton.new();grid.add_child(cell);cell.pressed.connect(pick_cell.bind(i));cell.text="空位";cell.custom_minimum_size.y=28;cell.add_theme_color_override("font_color",Base.INK);cell.add_theme_stylebox_override("normal",Base.box(Color("#fff1cd")));cell.add_theme_stylebox_override("hover",Base.box(Color("#fff8da")));cell.add_theme_stylebox_override("pressed",Base.box(Color("#c69b70")));cell.name="FamilyCell"+str(i+1);cell.custom_minimum_size=Vector2(64,58);cell.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;cell.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP;cell.add_theme_constant_override("icon_max_width",24);cell.expand_icon=false;cells.append(cell)
		cell.mouse_entered.connect(hover_cell.bind(i));cell.mouse_exited.connect(leave_cell.bind(i));cell.focus_entered.connect(hover_cell.bind(i));cell.focus_exited.connect(leave_cell.bind(i))
	detail=label(right,"点一格查看个体与剩余时间。");detail.custom_minimum_size.y=55
	hover_note=label(right,"",13);hover_note.name="FamilyGridFusionPreview";hover_note.visible=false
	var bay_actions=HBoxContainer.new();right.add_child(bay_actions)
	claim=button(bay_actions,"领取选中成蛋",take);claim.name="FamilyClaim"
	button(bay_actions,"成蛋鉴定（无需对比宠）",open_mature_appraiser).name="FamilyDirectAppraiser"
	label(right,"扩容需另完成原任务，本版本未开放；旧单枚孵化位与原背包蛋仍可使用。",12)
	msg=label(base,"");msg.custom_minimum_size.y=40
	focus_exited.connect(func():
		if not quote.is_empty():cancel_offer())
	var act=HBoxContainer.new();base.add_child(act)
	confirm=button(act,"确认整笔入格",apply);confirm.name="FamilyConfirm";cancel_btn=button(act,"取消确认",cancel_offer)
	show_family(family);popup_centered()
func selected_mature_uid()->String:
	if selected_binding.is_empty() or selected_binding.get("family")!=family:return ""
	var slot=str(selected_binding.get("slot",""));var j=hub.state(profile).get("slots",{}).get(slot,{})
	if j.is_empty() or j.get("id")!=selected_binding.get("id") or j.get("pet",{}).get("birth6",{}).get("uid")!=selected_binding.get("uid") or int(j.get("due",4102444800))>hub.now():return ""
	return str(selected_binding.uid)
func open_mature_appraiser():
	if is_instance_valid(mature_appraiser):mature_appraiser.grab_focus();return
	mature_appraiser=preload("res://app/mature_egg_appraiser.gd").new();add_child(mature_appraiser);mature_appraiser.open(self,selected_mature_uid())
func _exit_tree():
	if is_instance_valid(control):control.free()
func select_egg()->String:
	return "" if entry.selected<0 else str(entry.get_item_metadata(entry.selected))
func show_family(f:String):
	if f not in Service.E.Categories:return
	family=f;active_idx=-1;selected_binding={};end_hover();cancel_offer();entry.clear()
	var es=hub.families.by_egg.keys();es.sort()
	for egg in es:
		if hub.eligible_family(egg)!=f or ((model.offer_for(egg).is_empty() or model.disabled_reason(egg)!="") and int(profile.inventory.get(egg,0))<1):continue
		var data=hub.families.by_egg[egg];entry.add_item(data.name);entry.set_item_metadata(entry.item_count-1,egg)
	if entry.item_count:entry.select(0)
	quantity.value=1;refresh()
func preset(n:int):
	var e=select_egg();var free=hub.empty_slots(profile,family).size()
	var cap=mini(free,model.available_direct_batch(profile,e)) if e!="" else 0
	if cap<1 or (n!=0 and n>cap):return
	quantity.value=cap if n==0 else n;cancel_offer();refresh()
func cancel_offer():
	quote={}
	if confirm:confirm.visible=false
	if cancel_btn:cancel_btn.visible=false
	if msg:msg.text="每枚独立计时。普通放入或兑换直接执行；高价整笔确认一次。成熟格右键领取，左键查看。"
func true_face(egg:String):
	if egg=="":return null
	if not faces.has(egg):faces[egg]=model.portrait(egg)
	return faces[egg]
func refresh():
	if not claim or not is_instance_valid(claim):return
	var state=hub.state(profile);var records=state.get("slots",{});var t=hub.now();var egg=select_egg();var available=hub.empty_slots(profile,family).size();var funds=load(Service.P.SPIRIT).ledger(profile)
	cash.text="已赚灵石：%d　|　空格：%d"%[int(funds.get("balance",0)),available]
	var r=model.offer_for(egg);var held=int(profile.inventory.get(egg,0));var offer=hub.families.by_egg.get(egg,{})
	source_line.text=("%s蛋　持有%d\n%s　原价%s"%[offer.get("name",""),held,family,str(r.price) if not r.is_empty() else "未核"]) if egg!="" else "此系暂无可核实的蛋。"
	if egg!="" and Service.P.GoldEgg.box_for_egg(egg)!="" and held>0 and r.is_empty():source_line.text="%s蛋　持有%d\n%s　金币礼包已付款，入格不再收费。"%[offer.get("name",""),held,family]
	source_line.tooltip_text=str(offer.get("basis",hub.families.catalog.status))
	face.texture=true_face(egg)
	preview_held.text="放入 %d 枚已持蛋"%int(quantity.value)
	preview_exchange.text=("兑换 %d 枚（%d灵石）"%[int(quantity.value),int(r.price)*int(quantity.value)]) if not r.is_empty() else "兑换并入格"
	preview_held.disabled=held<int(quantity.value) or available<int(quantity.value);preview_exchange.disabled=r.is_empty() or available<int(quantity.value) or model.disabled_reason(egg)!=""
	if model.limited_rows.has(egg):
		var left=model.limited_remaining(egg,profile);preview_exchange.disabled=preview_exchange.disabled or left<int(quantity.value)
		preview_exchange.tooltip_text="本机补完：本种终身可购余%d枚（非原已证限购）。"%left
	else:preview_exchange.tooltip_text=""
	var cap=mini(available,model.available_direct_batch(profile,egg)) if egg!="" else 0
	for n in shortcuts:shortcuts[n].disabled=cap<1 or (int(n)>0 and int(n)>cap)
	for f in tabs:tabs[f].text=("● " if f==family else "")+f
	visible_records=records;paint_cells(records,t)
func paint_cells(records:Dictionary,t:int):
	painted_at=t
	for i in Service.SLOTS:
		var cell=cells[i];var j=records.get(family+":"+str(i),{});cell.icon=null
		if j.is_empty():cell.text="%02d\n空位"%(i+1);cell.clear_slot();cell.tooltip_text="尚未放入幻兽蛋";continue
		var left=maxi(0,int(j.due)-t);cell.text=("%02d\n%s"%[i+1,"成熟 · 右键领取" if left==0 else "孵化中"])
		if left==0:cell.icon=true_face(str(j.pet.birth6.acquired.egg_item_id))
		var bind_={"family":family,"slot":family+":"+str(i),"id":str(j.id),"uid":str(j.pet.birth6.uid)}
		var action=take_bound if left==0 else Callable()
		cell.bind_slot({"title":str(j.pet.name),"icon":cell.icon,"subtitle":"第%d格 · %s"%[i+1,str(j.pet.birth6.uid).right(10)],"description":Service.elapsed(left) if left>0 else "已经成熟，领取不再支付费用。","right_hint":"右键领此个体" if left==0 else ""},bind_,action)
	var chosen=records.get(family+":"+str(active_idx),{})
	claim.disabled=chosen.is_empty() or t<int(chosen.get("due",0)) or selected_binding.get("id")!=chosen.get("id") or selected_binding.get("uid")!=chosen.get("pet",{}).get("birth6",{}).get("uid");detail.text="左键查看；成熟格右键直接领取。"
	if active_idx>=0 and chosen.is_empty():detail.text="第%d格是空位。"%(active_idx+1)
	if not chosen.is_empty():detail.text="%s · 第%d格　%s\n剩余 %s　离线也会计时"%[chosen.pet.name,active_idx+1,chosen.id,Service.elapsed(maxi(0,int(chosen.due)-t))]
func _process(_dt):
	if not is_visible() or not claim:return
	var t=hub.now()
	# Only redraw countdowns on a new wall-clock second. Do not reread local
	# source/purchase ledgers from the queue merely to paint a wait timer.
	if t!=painted_at:paint_cells(visible_records,t)
func clear_reference():
	pinned={};compare_service=null
	if ref_line:ref_line.text="尚未指定已鉴定对比幻兽。";ref_line.tooltip_text=""
	if clear_ref:clear_ref.visible=false
	if ref_icon:ref_icon.texture=null;ref_icon.visible=false
	end_hover()
func end_hover():
	hovered=-1
	if hover_note:hover_note.text="";hover_note.visible=false
func leave_cell(i:int):
	if hovered==i:end_hover()
func pin_reference(verifier,uid:String)->bool:
	if verifier==null or verifier.hub!=hub or not verifier.current():return false
	var choice=verifier.subjects(profile).get(uid,{})
	if choice.is_empty() or choice.where not in ["roster","home"] or not verifier.known(verifier.record(profile),choice):return false
	pinned={"uid":uid,"where":choice.where,"key":choice.key,"type":choice.type,"birth":choice.birth}
	compare_service=verifier;end_hover()
	ref_line.text="对比：%s · %s/%s"%[choice.name,"身上" if choice.where=="roster" else "仓库",choice.key];ref_line.tooltip_text=uid
	var bank=profile.pets if choice.where=="roster" else profile.get("singleplayer_home",{}).get("pets",{})
	var individual=bank.get(choice.key,{})
	var egg=str(individual.get("birth6",{}).get("acquired",{}).get("egg_item_id",""))
	# Exact private art only: no reusing an unrelated pet face for native/non-egg records.
	ref_icon.texture=true_face(egg) if individual.get("birth6",{}).get("uid")==uid and egg!="" else null
	ref_icon.visible=ref_icon.texture!=null
	clear_ref.visible=true;return true
func hover_cell(i:int):
	end_hover()
	if pinned.is_empty() or compare_service==null or i<0 or i>=Service.SLOTS:return
	var slots=hub.state(profile).get("slots",{});var j=slots.get(family+":"+str(i),{})
	if j.is_empty():return
	var r=compare_service.subjects(profile).get(pinned.uid,{})
	for k in ["where","key","type","birth"]:
		if r.get(k)!=pinned[k]:clear_reference();return
	if not compare_service.current() or not compare_service.known(compare_service.record(profile),r):clear_reference();return
	hovered=i
	if hub.now()<int(j.due) or j.pet.type_id!=r.type:return
	var result=compare_service.compare(profile,r.uid,j.pet.birth6.uid,fusion_values)
	hover_note.visible=true
	if not result.ok:
		hover_note.text="不能显示对比："+result.message;return
	var projected=result.absorption
	if not projected.ok:
		hover_note.text="已鉴定；当前规则不能估算幻化，不显示推测值。";return
	var parts=[]
	for axis in AXES:parts.append("%s +%d"%[axis[1],projected.gains[axis[0]]])
	hover_note.text="第%d格 · %s｜%s\n本机单副宠预估；需满足正式幻化条件，不是原服评分。"%[i+1,j.pet.name,"　".join(parts)]
func pick_cell(i:int):
	if busy:return
	active_idx=i;var slot=family+":"+str(i);var j=hub.state(profile).get("slots",{}).get(slot,{})
	selected_binding={} if j.is_empty() else {"family":family,"slot":slot,"id":str(j.id),"uid":str(j.pet.birth6.uid)}
	cancel_offer();refresh();hover_cell(i)
func prepare(route:String,force_confirm:bool=false):
	if busy or not quote.is_empty():return
	cancel_offer()
	var q=hub.quote(profile,family,select_egg(),int(quantity.value),route);msg.text=q.message
	if not q.ok:return
	quote=q
	var choice=Policy.review("spirit" if route=="exchange" else "none",q.total,["ordinary_buy" if route=="exchange" else "ordinary_transfer"])
	if not choice.get("valid",false):quote={};msg.text=choice.reason;refresh();return
	if choice.confirm or force_confirm:confirm.visible=true;cancel_btn.visible=true;msg.text+="\n"+("背包已设先确认。" if force_confirm else choice.reason)
	else:apply()
func persist(r:Dictionary)->bool:
	if not r.ok:msg.text=r.message;return false
	var written=writer.call(r.profile.duplicate(true)) if writer.is_valid() else null
	if not written is Dictionary or written.get("ok")!=true:msg.text="保存失败；本次整笔未生效，原余额、持蛋与格子不变。";return false
	profile.clear();profile.merge(r.profile,true);end_hover();changed.emit(r.message);return true
func apply():
	if busy or quote.is_empty():return
	var q=quote.duplicate(true);quote={};busy=true
	var r=hub.place(profile,q);var ok=persist(r);busy=false
	if not ok:confirm.hide();cancel_btn.hide();refresh();return
	cancel_offer();refresh();pick_cell(int(r.slots[0].get_slice(":",1)));msg.text=r.message
func take():take_bound(selected_binding.duplicate(true))
func take_bound(binding:Dictionary):
	if busy or not quote.is_empty() or binding.is_empty() or binding.get("family")!=family or not is_visible():return
	var slot=str(binding.get("slot",""));var j=hub.state(profile).get("slots",{}).get(slot,{})
	if j.is_empty() or j.get("id")!=binding.get("id") or j.get("pet",{}).get("birth6",{}).get("uid")!=binding.get("uid"):
		msg.text="此格的个体已变化；原领蛋操作取消。";return
	busy=true;var r=hub.collect(profile,slot,str(binding.id),str(binding.uid));var ok=persist(r);busy=false
	if not ok:refresh();return
	if selected_binding.get("slot")==slot:selected_binding={};active_idx=-1
	cancel_offer();refresh();msg.text=r.message

func open_appraisal():
	if is_instance_valid(appraisal_window):appraisal_window.grab_focus();return
	appraisal_window=preload("res://app/hatch_appraisal_window.gd").new();add_child(appraisal_window);appraisal_window.open(self,selected_mature_uid())


func use_one_held(item:String,mode:String)->void:
	if mode not in ["place_one","confirm_first"] or int(profile.inventory.get(item,0))<1:
		msg.text="已没有这枚实物，未入格。";return
	var f=hub.eligible_family(item)
	if f=="":
		msg.text="未核实本机原蛋分系，保留实物；如有独立旧出生依据，可从捕兽与出征的旧位选择。";return
	show_family(f)
	var match_i=-1
	for i in entry.item_count:
		if entry.get_item_metadata(i)==item:match_i=i;break
	if match_i<0:
		msg.text="未找到对应原物种，实物原样保留。";return
	entry.select(match_i);quantity.value=1;refresh();prepare("held",mode=="confirm_first")
	if not quote.is_empty() and mode=="place_one":
		apply()

func open_repurchase():
	if is_instance_valid(repurchase_window):repurchase_window.grab_focus();return
	repurchase_window=preload("res://app/hatch_repurchase_window.gd").new();add_child(repurchase_window);repurchase_window.open(self)
