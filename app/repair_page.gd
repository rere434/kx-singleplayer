extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
const WorkshopDetail=preload("res://app/workshop_slot_detail.gd")
const Service=preload("res://game/durability_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var art=Art.new()
var system=Service.new()
var profile:Dictionary
var persist_profile:=Callable()
var ordinary_shop:=false
var special_site:=false
var counter_name:="杂货商"
var chosen=""
var page:=0
var ids:Array=[]
var cells:Array=[]
var badges:Array=[]
var gear_slot:Button
var ore_slot:Button
var ore_button:Button
var ore_picker:OptionButton
var selected_mineral=""
var normal_button:Button
var special_button:Button
var confirm:Button
var cancel:Button
var status:Label
var detail:Label
var inset:Label
var wallet:Label
var page_text:Label
var prev:Button
var next:Button
var token:=0
const SCALE=1.20
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y)*SCALE;n.size=Vector2(w,h)*SCALE
func words(n:Control,s:String,x,y,w,h,sz:=14,color:=Color("#5e351d"))->Label:
	var l=art.txt(n,s,sz,color);place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func button(n:Control,s:String,cb:Callable,x,y,w,h)->Button:
	var b=WorkshopDetail.button(n,s,cb);place(b,x,y,w,h);return b
func solid(n:Control,x,y,w,h,bg:Color,edge:Color,stroke:=2)->void:
	var p=Panel.new();n.add_child(p);place(p,x,y,w,h);p.mouse_filter=MOUSE_FILTER_IGNORE
	var skin=StyleBoxFlat.new();skin.bg_color=bg;skin.border_color=edge;skin.set_border_width_all(stroke);skin.set_corner_radius_all(5);p.add_theme_stylebox_override("panel",skin)
func setup(p:Dictionary,source:String)->void:
	name="RepairSmith";profile=p;system.setup(source)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var header=HBoxContainer.new();add_child(header);art.txt(header,counter_name+"　·　普通修理" if ordinary_shop else (counter_name+"　·　特殊修理" if special_site else "人物背包　·　修理代办"),23).size_flags_horizontal=SIZE_EXPAND_FILL;art.action(header,"返回"+counter_name if ordinary_shop else ("返回原地" if special_site else "返回人物背包"),close)
	var scroll=ScrollContainer.new();add_child(scroll);scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var col=VBoxContainer.new();scroll.add_child(col);col.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();col.add_child(center);var row=HBoxContainer.new();center.add_child(row);row.add_theme_constant_override("separation",16)
	var left=Control.new();left.custom_minimum_size=Vector2(284,222)*SCALE;row.add_child(left)
	var path=art._frame0(art.art_text,"Repair_RepairBG","data/interface/")
	var skin=art._tex(path,true)
	art.diagnostics.Repair_RepairBG={"loaded":skin!=null,"path":path}
	if skin!=null:
		var pic=TextureRect.new();left.add_child(pic);pic.texture=skin;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.mouse_filter=MOUSE_FILTER_IGNORE;pic.size=left.custom_minimum_size
	else:
		solid(left,0,0,284,222,Color("#ad6a3b"),Color("#754426"),3)
		solid(left,7,6,270,31,Color("#beda8b"),Color("#e5bb77"))
		words(left,"装备修理",43,6,198,30,18)
		solid(left,12,40,260,133,Color("#d1a972"),Color("#efd39d"))
	words(left,"待修装备",19,42,105,20,12)
	if not ordinary_shop:words(left,"特修材料" if system.mineral.cfg.get("enabled",false) else "品质10金矿",159,42,105,20,12)
	gear_slot=button(left,"放入装备",clear,20,63,101,68)
	ore_slot=button(left,"未持有",func():pass,161,63,101,68);ore_slot.disabled=true;ore_slot.visible=not ordinary_shop
	inset=words(left,"",18,133,248,40,13)
	normal_button=button(left,"普通修理",request.bind("normal"),16,182,119,31);normal_button.visible=not special_site
	special_button=button(left,"特殊修理",request.bind("special"),147,182,121,31);special_button.visible=not ordinary_shop
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,312)*SCALE;row.add_child(bag);art.picture(bag,"Pack_BG",bag.custom_minimum_size,"背包")
	for i in 40:
		var b=button(bag,"",pick.bind(i),32+(i%8)*35,43+(i/8)*35,33,33);cells.append(b)
		var l=words(b,"",0,17,30,13,11,Color.WHITE);l.add_theme_color_override("font_outline_color",Color.BLACK);l.add_theme_constant_override("outline_size",4);badges.append(l)
	wallet=words(bag,"",52,225,95,22,12)
	var nav=HBoxContainer.new();bag.add_child(nav);place(nav,164,264,172,29)
	prev=art.action(nav,"‹",turn.bind(-1));page_text=art.txt(nav,"",13,Color("#5e351d"));next=art.action(nav,"›",turn.bind(1))
	var ops=HFlowContainer.new();col.add_child(ops)
	ore_picker=OptionButton.new();ore_picker.name="RepairMineralChoice";ops.add_child(ore_picker);ore_picker.visible=not ordinary_shop and system.mineral.cfg.get("enabled",false)
	ore_picker.item_selected.connect(func(i):selected_mineral=str(ore_picker.get_item_metadata(i));refresh())
	ore_button=art.action(ops,"采购品质10金矿",request.bind("buy"));ore_button.visible=not ordinary_shop and not special_site;confirm=art.action(ops,"确认",accept);cancel=art.action(ops,"取消确认",discard)
	detail=art.txt(col,"",15);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status=art.txt(col,"",14,Color("#c6eccd"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.text=("此店只修尚有剩余耐久的装备，按既有本机银价逐件收费。零耐久请另行特修。" if ordinary_shop else "这里是本机代办，不是补天仙的现场柜台。耐久为零请特修：凡品只收工钱；良品以上已接品质10金矿必成。银费和磨损速度为本机可调。")
	if not ordinary_shop and system.mineral.cfg.get("enabled",false):status.text+=" 本机已提纯的对应矿可选；成功及失败用料规则不是官服公式。"
	if special_site:status.text="神匠只接零耐久原物：凡品付工钱；良品及以上可用旧品质10金矿。" + (" 本机可选对应真实提纯矿，概率与失败扣料为单机规则。" if system.mineral.cfg.get("enabled",false) else "")+" 此处不售矿；工钱为本机可配置。"
	refresh()
func close():system.cancel();back_requested.emit()
func clear():chosen="";selected_mineral="";discard()
func discard():
	token=0;system.cancel();status.text="已取消，未消耗银两或材料。";refresh()
func turn(n:int):page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func pick(i:int):
	if page*40+i>=ids.size():return
	system.cancel();token=0;chosen=ids[page*40+i];selected_mineral="";status.text="";refresh()
func icon(b:Button,id:String,txt:String):
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true;b.text=txt if b.icon==null else "";b.tooltip_text=txt;art.slotstyle(b,false)
func refresh():
	var f=system.facts;var state=State.inspect(profile)
	var ore=int(state.get(State.REPAIR_SUPPLY,0))
	ids=profile.get("inventory",{}).keys().filter(func(k):return k is String and Gear.owned(profile,k));ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=str(ids[page*40+i]) if page*40+i<ids.size() else "";var b=cells[i]
		var nm=str(f.row(id).get("name",f.ore.get("name",id) if id==State.GOLD_ORE else id))
		icon(b,id,nm.left(2));b.disabled=id=="" or not f.has(id);art.slotstyle(b,id!="" and id==chosen)
		b.tooltip_text=nm+State.display(profile,id)+" "+State.durability_text(profile,id,f.row(id));badges[i].text=str(profile.inventory[id]) if id!="" else "";WorkshopDetail.paint(b,profile,id,nm,f.row(id),f.quality)
	wallet.text=str(profile.get("gold",0));prev.disabled=page==0;next.disabled=(page+1)*40>=ids.size();page_text.text="%d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var name_=str(f.row(chosen).get("name","放入装备"));icon(gear_slot,chosen,name_);gear_slot.disabled=chosen==""
	var opts=system.mineral_choices(profile,chosen) if ore_picker.visible else []
	ore_picker.clear();ore_picker.add_item("品质10金矿（旧必成路径）");ore_picker.set_item_metadata(0,"")
	var index=0
	for m in opts:
		ore_picker.add_item("%s ×%d（本机%d%%）"%[m.name,m.held,m.chance]);ore_picker.set_item_metadata(ore_picker.item_count-1,m.id)
		if m.id==selected_mineral:index=ore_picker.item_count-1
	ore_picker.select(index);ore_picker.disabled=token!=0
	if index==0:selected_mineral=""
	if selected_mineral!="":
		icon(ore_slot,selected_mineral,str(system.mineral.rows[selected_mineral].name)+" ×"+str(system.Mineral.owned(profile,selected_mineral)))
	else:icon(ore_slot,State.GOLD_ORE if ore>0 else "","持有×%d"%ore if ore>0 else "未持有")
	var durability=State.durability_text(profile,chosen,f.row(chosen));inset.text=durability if durability!="" else "请选择已核实的饰品、防具或主手武器"
	var n=system.preview(profile,"normal",chosen) if not special_site else {"ok":false,"message":""};var s={}
	normal_button.disabled=token!=0 or not n.ok;normal_button.tooltip_text=n.message
	if not ordinary_shop:
		s=system.preview(profile,"special",chosen,false,selected_mineral);var o=system.preview(profile,"buy",chosen) if not special_site else {"ok":false,"message":""}
		special_button.disabled=token!=0 or not s.ok;special_button.tooltip_text=s.message
		ore_button.disabled=token!=0 or not o.ok;ore_button.tooltip_text=o.message
	else:
		ore_button.disabled=true;special_button.disabled=true
	ore_button.text="采购品质10金矿 · %s银"%str(system.policy.get("ore_silver","—"))
	confirm.visible=token!=0;cancel.visible=token!=0
	if token!=0:confirm.text={"buy":"确认采购金矿","normal":"确认普通修理","special":"确认特殊修理"}[system.pending.quote.op]
	detail.text=name_+State.display(profile,chosen)+"\n"+(system.pending.quote.message if token!=0 else (n.message if ordinary_shop else (s.message if special_site else n.message+"\n"+s.message)))
func request(op:String):
	if token!=0 or (ordinary_shop and op!="normal") or (special_site and op!="special"):return
	var q=system.quote(profile,op,chosen,selected_mineral if op=="special" else "")
	if q.ok:token=q.token
	if WorkshopAction.direct("repair",q):accept();return
	status.text="" if q.ok else q.message;refresh()
func accept():
	if token==0:return
	var op=system.pending.get("quote",{}).get("op","")
	if (ordinary_shop and op!="normal") or (special_site and op!="special"):discard();return
	var t=token;token=0;var r=system.commit(profile,t,persist_profile);status.text=r.message;refresh()
