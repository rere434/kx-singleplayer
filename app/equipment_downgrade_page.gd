extends VBoxContainer
signal back_requested
const Service=preload("res://game/equipment_downgrade.gd")
const Art=preload("res://app/jewelry_shop_page.gd")
const S=1.20
var onsite:=false
var art=Art.new();var system=Service.new();var profile={};var persist_profile:=Callable();var chosen="";var token=0;var last={}
var primary:Button;var preview:Button;var stone:Button;var buy:Button;var use:Button;var confirm:Button;var cancel:Button;var status:Label;var detail:Label;var item_list:OptionButton;var wallet:Label;var ids=[]
func _exit_tree():
	if is_instance_valid(art):art.free()
func put(n:Control,key:String):
	var a=Service.Source.GUI[key];n.position=Vector2(a[0],a[1])*S;n.size=Vector2(a[2],a[3])*S
func btn(host:Control,key:String,cap:String,cb:Callable)->Button:
	var b=art.action(host,cap,cb);put(b,key);return b
func lab(host:Control,key:String,cap:String)->Label:
	var n=art.txt(host,cap,13,Color("#613a24"));put(n,key);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return n
func setup(p:Dictionary,path:String,book=null):
	profile=p;name="EquipmentDowngrade";system.setup(path,book)
	art.resolver.root_path=path;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	var head=HBoxContainer.new();add_child(head);art.txt(head,"童小灵 · 装备降级",22).size_flags_horizontal=SIZE_EXPAND_FILL;art.action(head,"返回师傅" if onsite else "返回人物背包",close)
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var col=VBoxContainer.new();sc.add_child(col);col.size_flags_horizontal=SIZE_EXPAND_FILL
	var row=HBoxContainer.new();col.add_child(row);row.alignment=BoxContainer.ALIGNMENT_CENTER
	# Preserve the real relative placement of 0-1844 (396,90) and 0-1845 (236,132), not two reordered mockups.
	var main_layout=Service.Source.GUI["0-1844"];var shop_layout=Service.Source.GUI["0-1845"]
	var origin=Vector2(mini(main_layout[0],shop_layout[0]),mini(main_layout[1],shop_layout[1]))
	var extent=Vector2(maxi(main_layout[0]+main_layout[2],shop_layout[0]+shop_layout[2]),maxi(main_layout[1]+main_layout[3],shop_layout[1]+shop_layout[3]))
	var canvas=Control.new();canvas.name="OriginalWindowPair";canvas.custom_minimum_size=(extent-origin)*S;row.add_child(canvas)
	var a=Control.new();a.name="LowerWindow";a.custom_minimum_size=Vector2(main_layout[2],main_layout[3])*S;canvas.add_child(a);a.position=(Vector2(main_layout[0],main_layout[1])-origin)*S;art.picture(a,"Equip_Equipdegrade1BG",a.custom_minimum_size,"")
	var colored=art.diagnostics.get("Equip_Equipdegrade1BG",{}).get("loaded",false)
	if not colored:lab(a,"1844-5371","装备降级")
	btn(a,"1844-5372","?",func():status.text="原要求：待降装备必须修满耐久，五彩石100%降至前一已核装备档。");btn(a,"1844-5373","×",close)
	primary=btn(a,"1844-5374","装备",func():choose(""));preview=btn(a,"1844-5375","预览",func():pass);preview.disabled=true
	stone=btn(a,"1844-5376","石",func():pass);stone.disabled=true
	detail=lab(a,"1844-5377","")
	use=btn(a,"1844-5378","降级",start.bind("lower"));var original_button=art._tex(art._frame0(art.art_text,"Equip_degradeBtn","data/interface/"),true)
	if original_button!=null:use.icon=original_button;use.text="";use.expand_icon=true;use.accessibility_name="降级"
	btn(a,"1844-5379","取回",func():choose(""))
	var b=Control.new();b.visible=not onsite;b.name="StoneWindow";b.custom_minimum_size=Vector2(shop_layout[2],shop_layout[3])*S;canvas.add_child(b);b.position=(Vector2(shop_layout[0],shop_layout[1])-origin)*S;art.picture(b,"Equip_Equipdegrade2BG",b.custom_minimum_size,"")
	lab(b,"1845-5374","五彩石");wallet=lab(b,"1845-5373","")
	var bpic=btn(b,"1845-5375","五彩石",func():pass);bpic.icon=art.icon(Service.Source.ID);bpic.expand_icon=true;bpic.disabled=true
	if bpic.icon!=null:bpic.text=""
	buy=btn(b,"1845-5376","购",start.bind("buy"));buy.tooltip_text="按原裸石价用本地已赚灵石购买"
	var ops=HBoxContainer.new();col.add_child(ops);ops.alignment=BoxContainer.ALIGNMENT_CENTER
	art.txt(ops,"已有装备",15);item_list=OptionButton.new();ops.add_child(item_list);item_list.item_selected.connect(func(i):choose(str(item_list.get_item_metadata(i))))
	confirm=art.action(ops,"确认交易",accept);cancel=art.action(ops,"取消确认",discard)
	status=art.txt(col,"本机离线代办，不等同VIP资格。裸石380已赚灵石，竞技礼包是另一个物品，不扣竞技积分。",15);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if onsite:status.text="只受理已修满的实物和自备五彩石。此柜不出售五彩石，不是VIP商城。"
	var observed=art.diagnostics.get("Equip_Equipdegrade1BG",{}).get("loaded",false) and art.diagnostics.get("Equip_Equipdegrade2BG",{}).get("loaded",false)
	art.txt(col,"实际原窗口两张DDS均可见。" if observed else "按原双窗口坐标显示；本地缺失的DDS以文字标注，不借兑换窗贴图。",13)
	refresh()
func close():system.cancel();token=0;back_requested.emit()
func discard():system.cancel();token=0;status.text="已取消，灵石和装备没有变化。";refresh()
func choose(id:String):system.cancel();token=0;chosen=id;status.text="已选择实物，未扣费。";refresh()
func start(op:String):
	if token!=0 or (onsite and op!="lower"):return
	var result=system.quote(profile,op,chosen)
	if result.ok:token=result.token
	status.text=result.message;refresh()
func accept():
	if onsite and system.pending.get("q",{}).get("op","")!="lower":discard();return
	var t=token;token=0;last=system.commit(profile,t,persist_profile);status.text=last.message
	if last.ok and last.dest!=Service.Source.ID:chosen=last.dest
	refresh()
func show_item(b:Button,id:String,label_:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=label_ if b.icon==null else "";b.tooltip_text=label_;art.slotstyle(b,false)
func refresh():
	var dest=str(system.routes.get(chosen,""))
	var bal=Service.Wallet.ledger(profile);wallet.text="380灵石 / 已有%d"%int(bal.get("balance",0))
	show_item(primary,chosen,system.forge.label(chosen) if chosen!="" else "装备");show_item(preview,dest,system.forge.label(dest) if dest!="" else "等级预览")
	show_item(stone,Service.Source.ID if system.stock(profile)>0 else "","石×%d"%maxi(0,system.stock(profile)))
	item_list.clear();item_list.add_item("选择背包中的实际物品");item_list.set_item_metadata(0,"");ids=[]
	for k in profile.get("inventory",{}):
		if k is String and system.forge.goods.has(k) and system.stock(profile)>=0:ids.append(k)
	ids.sort()
	for id in ids:
		item_list.add_item(system.forge.label(id));var ix=item_list.item_count-1;item_list.set_item_metadata(ix,id)
		if id==chosen:item_list.select(ix)
	var q=system.quote_data(profile,"lower",chosen);var purchase=system.quote_data(profile,"buy","")
	use.disabled=token!=0 or not q.ok;buy.disabled=token!=0 or not purchase.ok;item_list.disabled=token!=0
	detail.text="满耐久 · 消耗1枚 · 必成" if q.ok else str(q.message)
	confirm.visible=token!=0;cancel.visible=token!=0
	if token!=0:confirm.text="确认采购" if system.pending.q.op=="buy" else "确认降一档"
