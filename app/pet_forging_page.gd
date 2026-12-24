extends VBoxContainer
## Original 2015 forge reference: two rows of pending gear, five priced anvils,
## pick-all and distinct equipment storage. Missing original DDS explicitly marked.
const Forge=preload("res://game/pet_forging.gd")
const Reader=preload("res://world/source_reader.gd")
signal back_requested
var profile:Dictionary
var hub
var logic
var reader=Reader.new()
var persist:Callable
var verify:ConfirmationDialog
var pending={}
var board:Control
var state="forge"
var feedback=""
var textures={}
var offset=0
func box(bg:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=Color("#b77a4e");s.set_border_width_all(2);s.set_corner_radius_all(5);return s
func place(host:Control,n:Control,x:float,y:float,w:float,h:float)->void:host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,col:Color)->Panel:
	var n=Panel.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",box(col));place(host,n,x,y,w,h);return n
func label(host:Control,t:String,x:float,y:float,w:float,h:float,font:int=14)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#724527"));n.add_theme_font_size_override("font_size",font);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func button(host:Control,t:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var n=Button.new();n.text=t;n.add_theme_color_override("font_color",Color("#724527"));n.add_theme_color_override("font_hover_color",Color("#724527"));n.add_theme_stylebox_override("normal",box(Color("#ffdd9b")));n.add_theme_stylebox_override("hover",box(Color("#fff2bd")));n.pressed.connect(cb);place(host,n,x,y,w,h);return n
func art(ani:String,section:String,exact:String)->Texture2D:
	var key=ani+"/"+section
	if textures.has(key):return textures[key]
	var rel=str(reader._ani(ani).get(section.to_lower(),""))
	if rel!=exact:return null
	var p=reader.locate(rel)
	if p.is_empty() or FileAccess.get_size(p)>8388608:return null
	var im=reader.decode_image(p)
	if im==null or im.get_width()>2048 or im.get_height()>2048:return null
	var tex=ImageTexture.create_from_image(im);textures[key]=tex;return tex
func picture(host:Control,tex:Texture2D,x:float,y:float,w:float,h:float)->void:
	if tex==null:return
	var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h)
func setup(p:Dictionary,source:String,authority,writer:Callable)->void:
	name="PetForgingPage";profile=p;hub=authority;persist=writer;logic=hub.forge_source;reader.open(source)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(scroll)
	var mid=CenterContainer.new();mid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;mid.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.add_child(mid)
	board=Control.new();board.custom_minimum_size=Vector2(900,520);mid.add_child(board)
	verify=ConfirmationDialog.new();verify.title="确认原锻造台消费";verify.ok_button_text="确认锻造";verify.cancel_button_text="取消";add_child(verify)
	verify.confirmed.connect(commit);verify.canceled.connect(func():pending={});verify.close_requested.connect(func():pending={})
	rebuild()
func permitted(p:Dictionary)->bool:return hub.can_open(p,"5").ok
func mode(to:String)->void:state=to;offset=0;rebuild()
func now()->int:return int(Time.get_unix_time_from_system())
func describe(a:Dictionary)->String:
	var it=logic.equip.get(a.item,{})
	if it.is_empty():return "原物品源改变"
	return "%s · %s\n原初始属性列: %s\n+0 原强化曲线: %s\n本机锻造编号 %s"%[it.name,it.id,str(it.attrs_raw),str(logic.rows[a.item]["0"]),str(a.uid).left(12)]
func rebuild()->void:
	for c in board.get_children():board.remove_child(c);c.queue_free()
	panel(board,0,0,900,520,Color("#f1c29a"));panel(board,7,7,886,37,Color("#eeb583"))
	var title=label(board,"幻兽锻造坊 · "+("待拾取" if state=="forge" else "幻兽装备仓"),14,8,848,32,21);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(board,"×",862,10,26,27,func():back_requested.emit())
	var d=logic.ledger(profile)
	if d.is_empty():label(board,"原币/装备账本未核实；不提供交易或领取。"+logic.error,18,60,862,128,16);return
	var allowed=permitted(profile)
	label(board,"乐园币 %d　已赚 %d　已用 %d　待拾取 %d/%d　装备仓 %d/%d"%[d.money.coins,d.money.earned,d.money.spent,d.pending.size(),logic.settings.result_slots,d.held.size(),logic.settings.storage_slots],17,49,862,32,16)
	label(board,"原表480装备及五价；抽取档、逐次1件与升级机会是本机可配置。原DDS缺失用文字标识。",17,82,862,34,14)
	var grid=panel(board,13,120,874,157,Color("#f9dfbd"))
	var records=d.pending if state=="forge" else d.held
	for i in 20:
		var x=17.0+85.0*(i%10);var y=9.0+71.0*int(i/10)
		panel(grid,x,y,79,64,Color("#d59d75"))
		if i+offset>=records.size():continue
		var a=records[i+offset];var it=logic.equip[a.item]
		var b=button(grid, str(it.id),x,y,79,64,collect.bind(a.uid) if state=="forge" else show_item.bind(a))
		b.name="ForgeItem_"+a.uid;b.tooltip_text=describe(a)
		if state=="forge":b.disabled=not allowed
		var tex=art("ani/itemminicon.ani","Item"+a.item,"data/itemminicon/"+a.item+".dds")
		if tex!=null:
			b.text="";picture(grid,tex,x+14,y+5,52,52)
		else:b.text=it.id+"\n"+it.name.get_slice("·",1)
	var all=button(board,"全部拾取",18,287,180,35,collect.bind("all"));all.name="ForgePickAll";all.disabled=not allowed or d.pending.is_empty() or state!="forge"
	button(board,"查看锻造",208,287,126,35,mode.bind("forge"))
	button(board,"装备仓",344,287,126,35,mode.bind("storage"))
	var prev=button(board,"上一页",488,287,90,35,turn.bind(-20));prev.disabled=offset==0
	var nxt=button(board,"下一页",586,287,90,35,turn.bind(20));nxt.disabled=offset+20>=records.size()
	label(board,"装备追加 / 穿戴：需真仙兽与规则，尚未开放；未扣附加灵石。",18,324,864,34,14)
	if state=="forge":
		for i in range(1,6):
			var x=20.0+(i-1)*173.0
			var b=button(board,Forge.TIERS[i-1]+"\n币 "+str(logic.prices[str(i)].coins)+"\n"+("始终可选" if i==1 else "机会 "+str(d.tickets.get(str(i),0))),x,363,160,100,ask.bind(i))
			b.name="ForgeTier"+str(i);b.disabled=not allowed or not logic.settings.enabled or int(d.money.coins)<logic.prices[str(i)].coins or (i>1 and int(d.tickets.get(str(i),0))==0) or d.pending.size()>=int(logic.settings.result_slots) or d.held.size()+d.pending.size()>=int(logic.settings.storage_slots)
			var img=art("ani/control.ani","PetScenario_Forging"+str(i)+"Btn","data/interface/petscenario/forging"+str(i)+"btnnormal.dds")
			if img!=null:b.text="币 "+str(logic.prices[str(i)].coins);picture(board,img,x+25,369,110,56)
	label(board,feedback,20,468,860,44,14)
func turn(delta:int)->void:offset=maxi(0,offset+delta);rebuild()
func show_item(a:Dictionary)->void:feedback=describe(a);rebuild()
func ask(tier:int)->void:
	var q=logic.quote(profile,tier,permitted)
	if not q.ok:feedback=q.message;rebuild();return
	pending=q;verify.dialog_text="本机明确的锻造抽取规则：按原5670价格消费%d乐园币（%d→%d），获得1件原装备。件数/分布与下一台机会不是已核原服公式。"%[q.cost,q.balance,q.balance-q.cost]
	verify.popup_centered(Vector2i(510,210))
func commit()->void:
	var q=pending;pending={}
	var r=logic.apply(profile,q,permitted,persist,now())
	feedback=str(r.message);rebuild()
func collect(uid:String)->void:
	var r=logic.collect(profile,uid,permitted,persist)
	feedback=str(r.message);offset=0;rebuild()
