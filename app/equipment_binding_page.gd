extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_binding_smith.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const Avatar=preload("res://units/unit_avatar.gd")
var art=Art.new()
var system=Smith.new()
var profile={}
var book
var persist_profile:=Callable()
var chosen=""
var page=0
var token=0
var ids=[]
var cells=[]
var worn_buttons={}
var detail:Label
var status:Label
var inventory_note:Label
var caption:Label
var prompt:Label
var bind_btn:Button
var unbind_btn:Button
var complete_btn:Button
var confirm:Button
var reject:Button
var selected_pic:TextureRect
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):
	n.position=Vector2(x,y);n.size=Vector2(w,h)
func label(host:Control,s:String,x,y,w,h,sz:=15)->Label:
	var l=art.txt(host,s,sz,Color("#fae7c4"));place(l,x,y,w,h);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func slot(host:Control,x,y,w,h,cb:Callable)->Button:
	var b=art.action(host,"",cb);place(b,x,y,w,h);art.slotstyle(b,false);return b
func setup(p:Dictionary,source:String,b,symbol:="")->void:
	name="EquipmentBinding";profile=p;book=b;system.setup(source,b)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"装备绑定 · 永恒之符 / 解封之符",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"返回人物背包",func():system.cancel();back_requested.emit())
	prompt=art.txt(self,"请选择实际装备，确认后使用一枚原符。",16)
	if symbol==Smith.BIND:prompt.text="已选择永恒之符，请选要绑定的装备。"
	elif symbol==Smith.UNBIND:prompt.text="已选择解封之符，请选要解除绑定的装备。"
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();content.add_child(center);var row=HBoxContainer.new();center.add_child(row);row.add_theme_constant_override("separation",16)
	var equip=Control.new();equip.custom_minimum_size=Vector2(399,499);row.add_child(equip);art.picture(equip,"Equip_BG",equip.custom_minimum_size,"人物装备")
	var bag=Control.new();bag.custom_minimum_size=Vector2(344,499);row.add_child(bag);art.picture(bag,"Pack_BG",Vector2(344,312),"背包")
	var r=Role.get_role(profile)
	if not r.is_empty():
		var avatar=Avatar.new();equip.add_child(avatar);avatar.position=Vector2(158,230);avatar.set_height_px(155)
		avatar.configure(source,str(r.avatar),"idle",Iron.actor_visual(profile,book.iron_weapon_facts,str(r.avatar)))
	for s in ["robe","belt","boots","weapon","charm","wrist","ring","ear"]:
		var pos={"robe":Vector2(40,97),"belt":Vector2(40,143),"boots":Vector2(40,189),"weapon":Vector2(242,97),"charm":Vector2(242,143),"wrist":Vector2(242,189),"ring":Vector2(289,51),"ear":Vector2(289,97)}[s]
		worn_buttons[s]=slot(equip,pos.x,pos.y,39,39,pick_worn.bind(s))
	selected_pic=TextureRect.new();equip.add_child(selected_pic);place(selected_pic,150,270,58,58);selected_pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;selected_pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail=label(equip,"",22,338,355,150,15)
	for i in 40:
		var cell=slot(bag,32+(i%8)*35,43+(i/8)*35,33,33,pick.bind(i));cells.append(cell)
	art.action(content,"刷新审核状态",func():cancel_pending();refresh())
	var nav=HBoxContainer.new();content.add_child(nav);art.action(nav,"上一页",func():page=maxi(0,page-1);cancel_pending();refresh());caption=art.txt(nav,"",15);art.action(nav,"下一页",func():page=mini(maxi(0,ceili(ids.size()/40.)-1),page+1);cancel_pending();refresh())
	inventory_note=art.txt(content,"",16)
	var actions=HBoxContainer.new();content.add_child(actions)
	bind_btn=art.action(actions,"签订 / 重新绑定",ask.bind("bind"))
	unbind_btn=art.action(actions,"申请解除绑定",ask.bind("unbind"))
	complete_btn=art.action(actions,"到期完成解除",ask.bind("complete"))
	var confirm_panel=PanelContainer.new();content.add_child(confirm_panel);var warm=StyleBoxFlat.new();warm.bg_color=Color("#b77c45");warm.border_color=Color("#f4cc8a");warm.set_border_width_all(2);warm.set_corner_radius_all(6);confirm_panel.add_theme_stylebox_override("panel",warm)
	var conf=VBoxContainer.new();confirm_panel.add_child(conf);status=art.txt(conf,"",16,Color("#fff1d2"));status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var cs=HBoxContainer.new();conf.add_child(cs);confirm=art.action(cs,"确定",accept);reject=art.action(cs,"取消",func():cancel_pending();status.text="取消，原物件和绑定状态保留。";refresh())
	art.txt(content,"原杂货商第8、9格可购实际两符。原历史审核5天；此为单机可配绝对时间保护，非账号防盗或联网交易，不转移已经绑定的装备。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func worn_id(s:String)->String:
	if s=="weapon":return Iron.hand(profile) if Iron.hand(profile)!="invalid" else ""
	if s in Gear.SLOTS:return Gear.worn(profile,s)
	return book.armor.worn(profile,s)
func pick_worn(s:String):
	var id=worn_id(s)
	if id!="" and id in ids:chosen=id;page=ids.find(id)/40;cancel_pending();refresh()
func pick(i:int):
	if page*40+i<ids.size():
		chosen=ids[page*40+i];cancel_pending();refresh()
func cancel_pending():system.cancel();token=0
func refresh():
	ids=[]
	for k in profile.get("inventory",{}):
		if not system.item(k).is_empty():ids.append(k)
	ids.sort();page=clampi(page,0,maxi(0,ceili(ids.size()/40.)-1))
	caption.text="实际装备页 %d/%d"%[page+1,maxi(1,ceili(ids.size()/40.))]
	for i in 40:
		var cell=cells[i];var id=ids[page*40+i] if page*40+i<ids.size() else ""
		cell.disabled=id=="";cell.icon=art.icon(id) if id!="" else null;cell.text=str(system.item(id).get("name","")).left(1) if id!="" and cell.icon==null else ""
		art.slotstyle(cell,id==chosen and id!="");cell.tooltip_text=str(system.item(id).get("name","")) if id!="" else ""
	for s in worn_buttons:
		var id=worn_id(s);var b=worn_buttons[s];b.disabled=id=="" or not id in ids;b.icon=art.icon(id) if id!="" else null;b.text=str(system.item(id).get("name","")).left(1) if id!="" and b.icon==null else ""
		art.slotstyle(b,id==chosen and id!="")
	var mark=State.record(profile,chosen);var item=system.item(chosen);var t=Smith.now()
	selected_pic.texture=art.icon(chosen) if chosen!="" else null
	detail.text="请选择装备" if item.is_empty() else ("%s ×%d（%s）\n%s\n%s"%[item.name,profile.inventory[chosen],"原图标缺件" if selected_pic.texture==null else "原装备图标",Smith.state_text(mark,t),State.display(profile,chosen)])
	detail.add_theme_color_override("font_color",Color("#eeca6a") if mark.has("binding") else Color("#fae7c4"))
	inventory_note.text="原符实物持有：永恒之符 %d · 解封之符 %d"%[profile.get("inventory",{}).get(Smith.BIND,0),profile.get("inventory",{}).get(Smith.UNBIND,0)]
	for pair in [[bind_btn,"bind"],[unbind_btn,"unbind"],[complete_btn,"complete"]]:
		var q=system.preview(profile,pair[1],chosen,t);pair[0].disabled=not q.ok or token!=0;pair[0].tooltip_text=q.message
	confirm.visible=token>0;reject.visible=token>0
func ask(op:String):
	var q=system.quote(profile,op,chosen);status.text=q.message;token=int(q.get("token",0));refresh()
func accept():
	var res=system.commit(profile,token,persist_profile);token=0;status.text=res.message;refresh()
