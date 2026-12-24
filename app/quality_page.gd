extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const WorkshopDetail=preload("res://app/workshop_slot_detail.gd")
const Smith=preload("res://game/quality_smith.gd")
const Facts=preload("res://game/quality_source.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var art=Art.new()
var system=Smith.new()
var onsite:=false
var profile:Dictionary
var persist_profile:=Callable()
var chosen:=""
var page:=0
var ids:Array=[]
var cells:Array=[]
var counts:Array=[]
var source_box:Button
var target_box:Button
var gem_box:Button
var blood_btn:Button
var blood=false
var buy_btn:Button
var mend_btn:Button
var confirm:Button
var cancel:Button
var prev:Button
var next:Button
var wallet:Label
var page_text:Label
var gem_text:Label
var detail:Label
var status:Label
var quote_text:Label
var token:=0
func _exit_tree():
	if is_instance_valid(art):art.free()
func label_at(parent:Control,s:String,x,y,w,h,fs:=13)->Label:
	var l=art.txt(parent,s,fs,Color("#422617"));art.pos(l,x,y,w,h);l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func btn_at(parent:Control,s:String,cb:Callable,x,y,w,h)->Button:
	var b=WorkshopDetail.button(parent,s,cb);art.pos(b,x,y,w,h);return b
func setup(p:Dictionary,source:String,facts,shared_socket=null,live_book=null)->void:
	name="QualitySmith";profile=p;system.setup(facts,shared_socket,live_book)
	art.resolver.root_path=source
	art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_vertical=SIZE_EXPAND_FILL;size_flags_horizontal=SIZE_EXPAND_FILL
	var head=HBoxContainer.new();add_child(head)
	art.txt(head,"装备品质改良",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(head,"返回师傅" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	var center=CenterContainer.new();add_child(center);var pair=HBoxContainer.new();center.add_child(pair);pair.add_theme_constant_override("separation",16)
	var left=Control.new();left.custom_minimum_size=Vector2(298,328);pair.add_child(left)
	art.picture(left,"Equip_MendBG",left.custom_minimum_size,"装备改良")
	source_box=btn_at(left,"",func():select_item(""),22,49,94,104);target_box=btn_at(left,"",func():pass,148,77,99,110);target_box.disabled=true
	gem_box=btn_at(left,"",func():pass,49,211,51,47);gem_box.disabled=true
	gem_text=label_at(left,"",108,198,156,65,14)
	mend_btn=btn_at(left,"改良",request.bind("mend"),53,286,68,29)
	var icon=art._tex(art._frame0(art.art_text,"Equip_MendBtn","data/interface/"),true)
	if icon!=null:
		mend_btn.icon=icon;mend_btn.text="";mend_btn.expand_icon=true;mend_btn.accessibility_name="改良";mend_btn.tooltip_text="预览改良，确认后才扣材料"
	btn_at(left,"取消",func():select_item(""),164,286,68,29)
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,328);pair.add_child(bag);art.picture(bag,"Pack_BG",Vector2(344,312),"背包")
	for i in 40:
		var b=btn_at(bag,"",pick.bind(i),32+(i%8)*35,43+(i/8)*35,33,33);cells.append(b)
		var l=label_at(b,"",0,17,31,14,11);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;l.add_theme_color_override("font_color",Color.WHITE);l.add_theme_color_override("font_outline_color",Color.BLACK);l.add_theme_constant_override("outline_size",4);counts.append(l)
	wallet=label_at(bag,"",52,225,95,22)
	var pn=HBoxContainer.new();bag.add_child(pn);art.pos(pn,164,265,172,29)
	prev=art.action(pn,"‹",turn.bind(-1));page_text=art.txt(pn,"",13,Color("#452d11"));next=art.action(pn,"›",turn.bind(1))
	var controls=HBoxContainer.new();controls.alignment=BoxContainer.ALIGNMENT_CENTER;add_child(controls)
	blood_btn=art.action(controls,"改用血脂石",toggle_blood)
	buy_btn=art.action(controls,"采购白碧石",request.bind("buy"))
	confirm=art.action(controls,"确认",accept);cancel=art.action(controls,"取消确认",discard)
	quote_text=art.txt(self,"",15,Color("#ffdb9a"));quote_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;quote_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail=art.txt(self,"",15);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(self,"",14,Color("#bde7d4"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.text="在右侧选自己的饰品、防具或已佩戴主手。图标缺原件时以文字显示。"
	refresh()
func turn(by:int):
	page=clampi(page+by,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i<ids.size():select_item(ids[page*40+i])
func select_item(id:String):
	system.cancel();token=0;chosen=id;status.text="";refresh()
func set_item(b:Button,id:String,txt:String):
	b.icon=art.icon(id) if id!="" else null
	b.expand_icon=true;b.text=txt if b.icon==null else "";b.tooltip_text=txt
	art.slotstyle(b,false);b.add_theme_font_size_override("font_size",13)
func toggle_blood():
	if token!=0:return
	blood=not blood;refresh()
func refresh():
	var f=system.facts
	ids=profile.get("inventory",{}).keys().filter(func(k):return k is String and Gear.owned(profile,k))
	ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i];var nm=f.label(id) if id!="" else ""
		set_item(b,id,nm.left(2));art.slotstyle(b,id!="" and id==chosen);b.tooltip_text=nm
		b.disabled=id=="" or not f.supports(id);counts[i].text=str(int(profile.inventory[id])) if id!="" else "";WorkshopDetail.paint(b,profile,id,nm,f.entry(id) if f.supports(id) else {},f)
	wallet.text=str(int(profile.get("gold",0)));prev.disabled=page==0;next.disabled=(page+1)*40>=ids.size();page_text.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var target=f.target(chosen)
	set_item(source_box,chosen,f.label(chosen) if chosen!="" else "放入装备")
	set_item(target_box,target,f.label(target) if target!="" else "改良预览")
	var mat=system.Addition.BLOOD if blood else Facts.STONE
	set_item(gem_box,mat if profile.inventory.get(mat,0)>0 else "","血脂石" if blood else "白碧石")
	gem_text.text="白碧石 ×%d\n耗 1 枚，必成"%int(profile.inventory.get(Facts.STONE,0))
	blood_btn.visible=system.policy.get("blood_enabled",false) and system.blood_source();blood_btn.disabled=token!=0
	blood_btn.text="改用白碧石（必成）" if blood else "改用血脂石（概率）"
	if blood:gem_text.text="血脂石 ×%d\n耗1枚，%.2f%%"%[maxi(0,system.blood_stock(profile)),int(system.policy.get("blood_success_bp",0))/100.0]
	var ready=system.preview(profile,"blood_mend" if blood else "mend",chosen)
	var buyable=system.preview(profile,"buy")
	buy_btn.visible=not onsite;buy_btn.text="单机采购白碧石 · %s两"%str(system.policy.get("stone_silver","—"));buy_btn.disabled=token!=0 or not buyable.ok;buy_btn.tooltip_text=buyable.message
	mend_btn.disabled=token!=0 or not ready.ok;source_box.disabled=chosen==""
	confirm.visible=token!=0;cancel.visible=token!=0;quote_text.visible=token!=0;quote_text.text=str(system.pending.get("message",""))
	if token!=0:confirm.text="确认采购" if system.pending.op=="buy" else "确认改良"
	if target!="":
		detail.text="%s：%s　→　%s：%s\n%s"%[f.label(chosen),f.statline(chosen),f.label(target),f.statline(target),ready.message]
	elif chosen!="":detail.text=f.label(chosen)+"：本机没有此物的下一档品质。"
	else:detail.text="耐久修满后同等级升一品，不会升装备等级。普通饰品、防具和白品武器可到对应货架购买；主手需已佩戴且有原品质/身份/动作依据。白碧石本机价由设置决定。" if not f.edges.is_empty() else "改良关闭："+f.error
func request(op:String):
	if token!=0 or (onsite and op!="mend"):return
	var q=system.quote(profile,"blood_mend" if op=="mend" and blood else op,chosen)
	if q.ok:token=q.token
	if WorkshopAction.direct("quality",q):accept();return
	status.text=q.message if not q.ok else "";refresh()
func discard():
	system.cancel();token=0;status.text="已取消，未消耗银两或装备。";refresh()
func accept():
	if token==0:return
	if onsite and system.pending.get("op","") not in ["mend","blood_mend"]:discard();return
	var receipt=token;token=0
	var q=system.commit(profile,receipt,persist_profile)
	if q.ok and q.code in ["mend","blood_mend"]:chosen=q.id
	status.text=q.message;refresh()
