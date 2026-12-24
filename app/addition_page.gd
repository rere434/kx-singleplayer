extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const WorkshopDetail=preload("res://app/workshop_slot_detail.gd")
const Smith=preload("res://game/addition_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var art=Art.new()
var system=Smith.new()
var onsite:=false
var profile:Dictionary
var persist_profile:=Callable()
var chosen=""
var donor=""
var page:=0
var ids:Array=[]
var cells:Array=[]
var badges:Array=[]
var left_slot:Button
var stone_slot:Button
var proc_label:Label
var process_bar:ProgressBar
var info:Label
var detail:Label
var status:Label
var wallet:Label
var prior:Button
var next:Button
var page_note:Label
var buy_button:Button
var open_button:Button
var add_button:Button
var confirm:Button
var cancel:Button
var token:=0
var material_picker:OptionButton
var material_rank:=1
const SCALE=1.25
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y)*SCALE;n.size=Vector2(w,h)*SCALE
func words(host:Control,txt:String,x,y,w,h,sz:=14)->Label:
	var l=art.txt(host,txt,sz,Color("#5b321b"));place(l,x,y,w,h);l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func button(host:Control,txt:String,cb:Callable,x,y,w,h)->Button:
	var b=WorkshopDetail.button(host,txt,cb);place(b,x,y,w,h);return b
func setup(p:Dictionary,source:String,proof=null)->void:
	name="AdditionSmith";profile=p;system.setup(source,proof)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"装备追加 · 普通 +12",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"返回师傅" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center)
	var row=HBoxContainer.new();center.add_child(row);row.add_theme_constant_override("separation",16)
	var a=Control.new();a.custom_minimum_size=Vector2(244,312)*SCALE;row.add_child(a)
	art.picture(a,"Equip_SuperadditionBG",a.custom_minimum_size,"装备追加")
	left_slot=button(a,"主装备",clear,19,48,87,82)
	stone_slot=button(a,"副材料",clear_donor,134,48,83,82);stone_slot.disabled=true
	process_bar=ProgressBar.new();a.add_child(process_bar);place(process_bar,35,142,170,12);process_bar.show_percentage=false;process_bar.max_value=20
	var old=StyleBoxFlat.new();old.bg_color=Color("#925439");old.set_corner_radius_all(6);var bar=StyleBoxFlat.new();bar.bg_color=Color("#e6bf4b");bar.set_corner_radius_all(6)
	process_bar.add_theme_stylebox_override("background",old);process_bar.add_theme_stylebox_override("fill",bar)
	proc_label=words(a,"",40,140,159,20,12)
	info=words(a,"",21,164,202,91,14)
	add_button=button(a,"合成",request.bind("add"),20,273,79,29)
	var add_icon=art._tex(art._frame0(art.art_text,"Equip_SynthesizeBtn","data/interface/"),true)
	if add_icon!=null:add_button.icon=add_icon;add_button.text="";add_button.expand_icon=true;add_button.accessibility_name="合成"
	button(a,"关闭",clear,146,273,78,29)
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,312)*SCALE;row.add_child(bag);art.picture(bag,"Pack_BG",bag.custom_minimum_size,"背包")
	for i in 40:
		var b=button(bag,"",pick.bind(i),32+(i%8)*35,43+(i/8)*35,33,33);cells.append(b)
		var l=words(b,"",0,17,29,13,11);l.add_theme_color_override("font_color",Color.WHITE);l.add_theme_color_override("font_outline_color",Color.BLACK);l.add_theme_constant_override("outline_size",4);badges.append(l)
	wallet=words(bag,"",52,225,95,22,12)
	var nav=HBoxContainer.new();bag.add_child(nav);place(nav,164,264,172,29)
	prior=art.action(nav,"‹",turn.bind(-1));page_note=art.txt(nav,"",13,Color("#5b321b"));next=art.action(nav,"›",turn.bind(1))
	var buttons=HBoxContainer.new();content.add_child(buttons);buttons.alignment=BoxContainer.ALIGNMENT_CENTER
	material_picker=OptionButton.new();material_picker.custom_minimum_size.x=210;material_picker.fit_to_longest_item=false;buttons.add_child(material_picker)
	for rank in range(1,12):
		if not system.facts.material_tiers.has(str(rank)):continue
		material_picker.add_item("+%d补天石 · %d点"%[rank,system.stone_points(rank)]);material_picker.set_item_metadata(material_picker.item_count-1,rank)
	material_picker.add_item("同类副装备 · 全部追加经验");material_picker.set_item_metadata(material_picker.item_count-1,0)
	material_picker.item_selected.connect(select_material)
	buy_button=art.action(buttons,"采购+1补天石礼包",request.bind("buy"));open_button=art.action(buttons,"打开礼包",request.bind("open"))
	confirm=art.action(buttons,"确认",accept);cancel=art.action(buttons,"取消确认",discard)
	detail=art.txt(content,"",15);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(content,"",14,Color("#c2e8ce"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.text="普通追加到+12；补天石凭据独立，也可选择同类已追加副装备。"
	refresh()
func select_material(index:int):
	if index<0 or index>=material_picker.item_count:return
	system.cancel();token=0;material_rank=int(material_picker.get_item_metadata(index));donor="";status.text="";refresh()
func clear():
	chosen="";donor="";discard()
func clear_donor():
	donor="";discard()
func discard():
	system.cancel();token=0;status.text="已取消，未消耗材料。";refresh()
func turn(n:int):page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i>=ids.size():return
	system.cancel();token=0
	var id=str(ids[page*40+i])
	if material_rank==0 and chosen!="" and id!=chosen:donor=id
	else:chosen=id;donor=""
	status.text="";refresh()
func item(b:Button,id:String,label:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=label if b.icon==null else "";b.tooltip_text=label;art.slotstyle(b,false)
func describe(v:Array,stat:String="")->String:
	if v.size()==2 and stat in ["atk","def","spd"]:return "%s +%d%%/+%d"%[{"atk":"攻击","def":"防御","spd":"敏捷"}[stat],v[0],v[1]]
	if v.size()!=6:return "尚无追加属性"
	var s=[]
	for i in 3:
		if v[i]!=0 or v[i+3]!=0:s.append("%s +%d%%/+%d"%[["生命","法力","攻击"][i],v[i],v[i+3]])
	return " / ".join(s) if not s.is_empty() else "尚无追加属性"
func refresh():
	var facts=system.facts;var a=State.inspect(profile)
	ids=profile.get("inventory",{}).keys().filter(func(k):return k is String and Gear.owned(profile,k));ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i];var nm=str(facts.row(id).get("name",facts.materials.get(id,id)))
		item(b,id,nm.left(2));b.disabled=id=="" or not facts.has(id);art.slotstyle(b,id!="" and id in [chosen,donor]);b.tooltip_text=nm+State.display(profile,id)+("（主件）" if id==chosen and id!="" else ("（永久消耗的副件）" if id==donor and id!="" else ""));badges[i].text=str(profile.inventory[id]) if id!="" else "";WorkshopDetail.paint(b,profile,id,nm,facts.row(id),facts.quality)
	wallet.text=str(profile.get("gold",0));prior.disabled=page==0;next.disabled=(page+1)*40>=ids.size();page_note.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var old=State.record(profile,chosen);var row=facts.row(chosen);var rank=int(old.get("rank",0));var pts=int(old.get("points",0));var need=int(facts.thresholds.get(str(rank),0))
	item(left_slot,chosen,str(row.get("name","放入装备"))+" +"+str(rank) if chosen!="" else "主装备")
	var count=State.material_quantity(a,"stones",material_rank);var packs=State.material_quantity(a,"packs",material_rank)
	var using_donor=material_rank==0
	if using_donor:
		var d=State.record(profile,donor);item(stone_slot,donor,str(facts.row(donor).get("name","选择副装备"))+State.display(profile,donor));stone_slot.disabled=token!=0 or donor==""
	else:item(stone_slot,State.STONE if count>0 else "","补天石+%d ×%d"%[material_rank,count]);stone_slot.disabled=true
	process_bar.max_value=maxi(1,need);process_bar.value=pts
	proc_label.text="已达追加上限" if rank>=int(system.policy.get("max_rank",12)) else "%d / %d"%( [pts,need] )
	var ready=system.preview(profile,"donor" if using_donor else "add",chosen,material_rank,donor);var buyable=system.preview(profile,"buy","",material_rank);var openable=system.preview(profile,"open","",material_rank)
	material_picker.disabled=token!=0 or material_picker.item_count==0
	buy_button.visible=not onsite and not using_donor;buy_button.text="采购+%d礼包 · %d银"%[material_rank,system.price(material_rank)];buy_button.disabled=using_donor or token!=0 or not buyable.ok
	open_button.visible=not onsite and not using_donor;open_button.text="打开+%d礼包 ×%d"%[material_rank,packs];open_button.disabled=using_donor or token!=0 or not openable.ok
	add_button.disabled=token!=0 or not ready.ok
	confirm.visible=token!=0;cancel.visible=token!=0
	if token!=0:confirm.text={"add":"确认追加","buy":"确认采购","open":"确认打开","donor":"确认消耗副件"}[system.pending.quote.op]
	info.text=("选择主件后，再从背包选择同类副件；点击左槽清主、副槽清副。\n副件全部经验转入，确认后永久消耗。" if using_donor else "主选装备，副为+%d石\n此级石：%d / 总石：%d\n单机每石 +%d进度"%[material_rank,count,State.total_stones(a),system.stone_points(material_rank)])
	var nm=str(row.get("name","请选择原装备"))
	var result=ready.get("piece",{});var target=int(result.get("rank",rank));var next_stats=describe(row.get("bonus",{}).get(str(target),[]),str(row.get("stat","")))
	detail.text=nm+State.display(profile,chosen)+" · 原品级/等级不变\n当前追加："+describe(row.get("bonus",{}).get(str(rank),[]),str(row.get("stat","")))+" → "+next_stats+"\n"+(str(system.pending.quote.message) if token!=0 else ready.message)+"\n同ID其余普通件不增加数值，选中及佩戴优先标记件。"
func request(op:String):
	if token!=0 or (onsite and op!="add"):return
	var r=system.quote(profile,"donor" if op=="add" and material_rank==0 else op,chosen,material_rank,donor)
	if r.ok:token=r.token
	if WorkshopAction.direct("addition",r):accept();return
	status.text="" if r.ok else r.message
	refresh()
func accept():
	if token==0:return
	if onsite and system.pending.get("quote",{}).get("op","") not in ["add","donor"]:discard();return
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message
	if r.ok and r.code=="donor":donor=""
	refresh()
