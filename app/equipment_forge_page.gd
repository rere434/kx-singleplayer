extends VBoxContainer
signal back_requested
const Forge=preload("res://game/equipment_forge.gd")
# Reuse the existing art-only readers, not shop actions or inventory mutations.
const Art=preload("res://app/jewelry_shop_page.gd")
const WorkshopAction=preload("res://app/workshop_interactions.gd")
var system=Forge.new()
var art
var onsite:=false
var profile:Dictionary={}
var persist_profile:=Callable()
var chosen=""
var latest=""
var token=0
var ids=[]
var page=0
var bag_buttons=[]
var badges=[]
var source_item:Button
var dest_item:Button
var fee_note:Label
var name_note:Label
var detail:Label
var status:Label
var wallet:Label
var pager:Label
var upgrade:Button
var confirm:Button
var cancel:Button
var regular_button:Button
var regular=false
var buy_stone:Button
var prior:Button
var next:Button
var diagnostics={}
const SCALE=1.38
func label(host:Node,value:String,pt:int=15,color:=Color("#4b2b1b"))->Label:
	var l=Label.new();l.text=value;l.add_theme_font_size_override("font_size",pt);l.add_theme_color_override("font_color",color);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;host.add_child(l);return l
func button(host:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.pressed.connect(cb);host.add_child(b);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;return b
func place(c:Control,x:float,y:float,w:float,h:float)->void:
	c.position=Vector2(x,y)*SCALE;c.size=Vector2(w,h)*SCALE
func centered(host:Node,line:String,x:float,y:float,w:float,h:float,pt:int=13)->Label:
	var c=label(host,line,pt);c.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;c.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;place(c,x,y,w,h);return c
func panel_art(host:Control,key:String,dim:Vector2,fallback:String)->void:
	art.picture(host,key,dim*SCALE,fallback);diagnostics[key]=art.diagnostics[key]
func setup(p:Dictionary,source:String,book=null)->Dictionary:
	system.ordinary.setup(book,source)
	profile=p;name="EquipmentForge";size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	art=Art.new();art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	var loaded=system.load_local(source,book)
	var head=HBoxContainer.new();add_child(head)
	label(head,"等级锻造大师 · 本机",24,Color("#f6e4bd")).size_flags_horizontal=SIZE_EXPAND_FILL
	button(head,"返回师傅" if onsite else "返回人物背包",close)
	var info=label(self,"低级：金币必成；目标≥70：普通斑斓石概率成功，强化石必成。同品不降级；采购与低段银两费为单机规则。",14,Color("#cce5d7"))
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var scroll=ScrollContainer.new();scroll.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.size_flags_vertical=SIZE_EXPAND_FILL;add_child(scroll)
	var col=VBoxContainer.new();col.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(col)
	var center=CenterContainer.new();col.add_child(center)
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",18);center.add_child(row)
	var left=Control.new();left.custom_minimum_size=Vector2(287,317)*SCALE;row.add_child(left)
	panel_art(left,"Equip_UpgradeBG",Vector2(287,317),"装备升级")
	source_item=button(left,"",func():clear_choice());place(source_item,43,65,81,50);source_item.tooltip_text="当前放置的源装备（点击取回）"
	dest_item=button(left,"",func():pass);place(dest_item,157,84,82,48);dest_item.disabled=true
	if not diagnostics.Equip_UpgradeBG.loaded:
		centered(left,"物品放置",41,130,85,16);centered(left,"等级预览",155,152,84,15)
	name_note=centered(left,"本段免石",52,159,85,26)
	fee_note=label(left,"先选背包装备",12);place(fee_note,134,179,111,78);fee_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	upgrade=button(left,"升级",begin);place(upgrade,58,274,68,29)
	var native_button=art._tex(art._frame0(art.art_text,"Equip_UpgradeBtn","data/interface/"),true)
	if native_button!=null:
		upgrade.icon=native_button;upgrade.text="";upgrade.expand_icon=true;upgrade.accessibility_name="升级";upgrade.tooltip_text="原升级按钮：先核对，不直接扣款"
	button(left,"取消",clear_choice);place(left.get_child(left.get_child_count()-1),157,274,68,29)
	var right=Control.new();right.custom_minimum_size=Vector2(344,317)*SCALE;row.add_child(right);panel_art(right,"Pack_BG",Vector2(344,312),"背包")
	for i in 40:
		var b=button(right,"",select_slot.bind(i));place(b,32+(i%8)*35,43+floori(i/8.)*35,33,33)
		b.expand_icon=true;bag_buttons.append(b)
		var badge=label(b,"",11,Color("#fff5cb"));badge.add_theme_color_override("font_outline_color",Color("#583323"));badge.add_theme_constant_override("outline_size",4);place(badge,1,18,30,13);badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;badges.append(badge)
	wallet=label(right,"",12);place(wallet,52,223,115,20)
	for i in 3:place(label(right,"—",12),52,242+i*17,75,16)
	var nav=HBoxContainer.new();nav.alignment=BoxContainer.ALIGNMENT_END;col.add_child(nav);prior=button(nav,"‹",move.bind(-1));pager=label(nav,"",14,Color("#e9ddc3"));next=button(nav,"›",move.bind(1))
	detail=label(col,"",15,Color("#f4e4be"));detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var controls=HBoxContainer.new();col.add_child(controls)
	regular_button=button(controls,"改用普通斑斓石",toggle_material)
	buy_stone=button(controls,"采购强化斑斓石",begin_stone);confirm=button(controls,"确认交易",pay);cancel=button(controls,"取消确认",discard)
	status=label(col,str(loaded.message),14,Color("#ace6d3"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label(col,"装备升级窗用本机原 Equip_UpgradeBG，背包原 Pack_BG。图标缺失以原品名标注，不借其他装备。",12,Color("#c5cbc1"))
	refresh();return loaded
func _exit_tree():
	if is_instance_valid(art):art.free();art=null
func clear_choice()->void:
	system.cancel();token=0;chosen="";status.text="已撤回放置；背包、银两和穿戴不变。";refresh()
func move(n:int)->void:page=clampi(page+n,0,maxi(0,ceili(ids.size()/40.)-1));refresh()
func select_slot(i:int)->void:
	var at=page*40+i
	if at>=ids.size():return
	system.cancel();token=0;chosen=ids[at];status.text="已选择实际背包装备；尚未支付。";refresh()
func toggle_material()->void:
	if token!=0:return
	regular=not regular;refresh()
func begin()->void:
	if token!=0 or (onsite and chosen==Forge.STONE):return
	var r=system.quote(profile,chosen,regular and system.needs_stone(chosen));if r.ok:token=r.token
	if WorkshopAction.direct("forge",r):pay();return
	status.text=str(r.message);refresh()
func begin_stone()->void:
	if token!=0 or onsite:return
	var r=system.quote(profile,Forge.STONE)
	if r.ok:token=r.token
	if WorkshopAction.direct("forge",r):pay();return
	status.text=str(r.message);refresh()
func discard()->void:
	system.cancel();token=0;status.text="取消确认：没有扣除任何物品。";refresh()
func pay()->void:
	if token==0:return
	if onsite and system.pending.get("op","")=="buy_stone":discard();return
	var saved=token;token=0;var r=system.commit(profile,saved,persist_profile)
	if r.ok and r.code!="stone_bought":latest=r.dest;chosen=r.dest
	status.text=str(r.message);refresh()
func close()->void:
	system.cancel();token=0;back_requested.emit()
func equipment_icon(b:Button,id:String)->void:
	b.icon=art.icon(id) if id!="" else null;b.expand_icon=true
	b.text=("强化" if id==Forge.STONE else ("斑斓" if id==system.ordinary.MATERIAL else str(system.goods.get(id,{}).get("name",id)).left(2))) if b.icon==null and id!="" else ""
	art.slotstyle(b,false)
func refresh():
	ids=[]
	for k in profile.get("inventory",{}):
		if k is String and Forge.uint(profile.inventory[k]) and profile.inventory[k]>0:ids.append(k)
	ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	for i in 40:
		var id=ids[page*40+i] if page*40+i<ids.size() else "";var b=bag_buttons[i]
		equipment_icon(b,id);b.disabled=id=="";art.slotstyle(b,id==chosen,id!="" and system.target(id)=="")
		b.tooltip_text=("原料 "+system.label(id)+" · "+system.stats(id) if system.target(id)!="" else system.label(id)+" · 本阶段无可升级谱") if id!="" else "空位"
		badges[i].text=str(int(profile.inventory[id])) if id!="" else ""
	wallet.text=str(int(profile.get("gold",0)));prior.disabled=page==0;next.disabled=(page+1)*40>=ids.size();pager.text="背包 %d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	var dest=system.target(chosen);var advanced=system.needs_stone(chosen)
	equipment_icon(source_item,chosen);source_item.disabled=chosen=="";equipment_icon(dest_item,dest)
	var use_regular=regular and advanced
	regular_button.visible=advanced and system.ordinary.ready();regular_button.disabled=token!=0
	regular_button.text="改用强化斑斓石（必成）" if use_regular else "改用普通斑斓石（概率）"
	var reason=system.preview(profile,chosen,use_regular) if chosen!=Forge.STONE else {"ok":false,"message":"等级锻造用原强化斑斓石。"}
	upgrade.disabled=token!=0 or not reason.ok;confirm.visible=token!=0;cancel.visible=token!=0
	buy_stone.visible=not onsite and system.stone_ready();buy_stone.disabled=token!=0 or not system.preview_stone(profile).ok
	buy_stone.text="采购强化斑斓石 ×1 · %d银（现有%d）"%[int(system.policy.get("advanced_stone_silver",0)),maxi(0,system.stone_stock(profile))]
	name_note.text=("普通斑斓石" if use_regular else "强化斑斓石") if advanced else "本段免石"
	fee_note.text=("用强化斑斓石×1\n100%必成" if advanced else "免宝石\n%d 银两\n100%%必成"%system.fee(chosen)) if dest!="" else "请选择背包中的装备。"
	if use_regular:fee_note.text="普通斑斓石×1\n成功率%.2f%%\n现有 %d"%( [system.ordinary.chance(system.goods[chosen].kind)/100.0,maxi(0,system.ordinary.stock(profile))] )
	if chosen=="":detail.text="从右侧背包选已经持有的装备。普通斑斓石可在千锤百炼·附灵采购，两处共用同一枚石头。"
	elif dest=="":detail.text=system.label(chosen)+" · 本阶段没有核实的下一件，未开放锻造。"
	else:
		detail.text="%s　%s\n升级为 %s　%s\n%s"%[system.label(chosen),system.stats(chosen),system.label(dest),system.stats(dest),str(reason.message)]
		if reason.ok:
			detail.text+="\n"+("当前佩戴：确认为同槽替换。" if reason.wear_replaced else "当前未佩戴：新装备留在背包。")
	if token!=0:detail.text+="\n请再确认："+str(system.pending.message)
