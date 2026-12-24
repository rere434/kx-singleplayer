extends VBoxContainer
## Original 2335 synthesis layout: four source slots and one output preview;
## original 2336 ascent preview; no unsupported high-star result is created.
const Workshop=preload("res://game/pet_stone_workshop.gd")
const Ledger=preload("res://game/pet_stone_ledger.gd")
const Reader=preload("res://world/source_reader.gd")
signal back_requested
var profile:Dictionary
var hub
var logic
var reader=Reader.new()
var persist:Callable
var board:Control
var verify:ConfirmationDialog
var pending={}
var selected=0
var qty=2
var feedback=""
var mode="merge"
var pet_id=""
var textures={}
func box(bg:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=Color("#b77a4e");s.set_border_width_all(2);s.set_corner_radius_all(5);return s
func place(host:Control,n:Control,x:float,y:float,w:float,h:float)->void:host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,col:Color)->Panel:
	var n=Panel.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",box(col));place(host,n,x,y,w,h);return n
func label(host:Control,t:String,x:float,y:float,w:float,h:float,font:int=14)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#754521"));n.add_theme_font_size_override("font_size",font);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func button(host:Control,t:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var n=Button.new();n.text=t;n.add_theme_color_override("font_color",Color("#754521"));n.add_theme_color_override("font_hover_color",Color("#754521"));n.add_theme_stylebox_override("normal",box(Color("#ffdd9f")));n.add_theme_stylebox_override("hover",box(Color("#fff3bf")));n.pressed.connect(cb);place(host,n,x,y,w,h);return n
func setup(p:Dictionary,source:String,authority,writer:Callable)->void:
	name="PetStonePage";profile=p;hub=authority;logic=hub.stone_source;persist=writer;reader.open(source)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(scroll)
	var mid=CenterContainer.new();mid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;mid.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.add_child(mid)
	board=Control.new();board.custom_minimum_size=Vector2(940,560);mid.add_child(board)
	verify=ConfirmationDialog.new();verify.title="飞升物品本人确认";verify.ok_button_text="确认";verify.cancel_button_text="取消";add_child(verify)
	verify.confirmed.connect(commit);verify.canceled.connect(func():pending={});verify.close_requested.connect(func():pending={})
	rebuild()
func permitted(p:Dictionary)->bool:return hub.can_open(p,"3").ok
func icon(grade:int)->Texture2D:
	if textures.has(grade):return textures[grade]
	var path=str(reader._ani("ani/control.ani").get(("FlyGodStone"+str(grade)).to_lower(),""))
	if path!="data/interface/petscenario/ico/flygodstone"+str(grade)+".dds":return null
	var f=reader.locate(path)
	if f=="" or FileAccess.get_size(f)>8388608:return null
	var im=reader.decode_image(f)
	if im==null or im.get_width()>512 or im.get_height()>512:return null
	var tex=ImageTexture.create_from_image(im);textures[grade]=tex;return tex
func picture(host:Control,tex:Texture2D,x:float,y:float,w:float,h:float)->void:
	if tex==null:return
	var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h)
func tab(m:String)->void:mode=m;pending={};rebuild()
func choose(i:int)->void:selected=i;rebuild()
func count(n:int)->void:qty=clampi(n,2,4);rebuild()
func pick_all()->void:
	var d=logic.ledger(profile)
	if not d.is_empty():qty=clampi(int(d.money.stones.get(str(selected),0)),2,4);rebuild()
func select_pet(id:String)->void:pet_id=id;rebuild()
func rebuild()->void:
	for c in board.get_children():board.remove_child(c);c.queue_free()
	panel(board,0,0,940,560,Color("#efc098"));panel(board,7,7,926,37,Color("#ecb47d"))
	var t=label(board,"幻兽飞升台 / "+("飞升物品合成" if mode=="merge" else "幻兽飞升（只预览）"),18,9,898,33,21);t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(board,"×",900,10,28,27,func():back_requested.emit())
	button(board,"飞升物品合成",14,50,224,32,tab.bind("merge"))
	button(board,"幻兽飞升原条件",247,50,232,32,tab.bind("pet"))
	label(board,"原四格与独立物品仓，原DDS缺失只标文字。",490,50,431,32,13)
	var d=logic.ledger(profile)
	if d.is_empty():label(board,"原源/石账未核实，保留旧晶石，不消费。"+logic.error,18,98,902,120,16);return
	if mode=="pet":_pet(d);return
	panel(board,11,89,568,451,Color("#f6dcb6"));panel(board,587,89,342,451,Color("#f3d6ab"))
	label(board,"本机合成（非已恢复原服概率）：选同阶2～4枚；原合成价列0，本机无币费。",22,98,546,50,15)
	for i in 4:
		var x=32+i*93
		panel(board,x,156,78,74,Color("#d6a47c"))
		if i<qty:
			var tex=icon(selected);picture(board,tex,x+9,160,60,55)
			label(board,str(selected)+"阶石" if tex==null else str(selected)+"阶",x+6,209,66,23,13)
		else:label(board,"空格",x+10,181,60,22,14)
	panel(board,441,151,116,84,Color("#e4b57f"))
	label(board,"预览："+(str(selected+1)+"阶×1" if selected<8 else "最高阶"),448,207,103,24,13)
	if selected<8:picture(board,icon(selected+1),462,156,70,50)
	var cur=int(d.money.stones.get(str(selected),0));var possible=selected<8 and cur>=qty
	label(board,"本机成功率 %.2f%%　已持%d枚　%s"%[float(mini(10000,qty*int(logic.settings.merge_bp_per_stone)))/100.,cur,"失败消耗" if logic.settings.merge_fail_consumes else "失败保留原石"],24,239,542,39,15)
	for i in range(2,5):
		var b=button(board,str(i)+"枚",25+(i-2)*100,280,89,33,count.bind(i));b.name="StoneQty"+str(i)
	button(board,"一键放入",329,280,111,33,pick_all)
	var merge=button(board,"合成",450,280,110,33,ask_merge);merge.name="StoneMerge";merge.disabled=not possible or not logic.settings.enabled
	label(board,"原九种石等级库存（原价仅作源信息，未证购买币种，不能购买）",23,316,545,37,13)
	for i in 9:
		var x=23+(i%3)*179;var y=357+int(i/3)*56
		var b=button(board,str(i)+"阶 ×"+str(int(d.money.stones.get(str(i),0)))+"　原购价"+str(logic.prices[str(i)].purchase_raw),x,y,170,48,choose.bind(i));b.name="StoneGrade"+str(i)
		if selected==i:b.modulate=Color("#ffc183")
	label(board,"真实原神石结晶（秘境奖励仓）",601,100,311,45,16)
	var sc=ScrollContainer.new();place(board,sc,598,146,320,335)
	var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(list)
	var any=false
	for parcel in logic.crystals:
		if int(d.money.parcels.get(parcel,0))<=0:continue
		any=true;var f=logic.crystals[parcel]
		var b=Button.new();b.name="StoneRefine_"+parcel;b.text=f.name+" ×"+str(int(d.money.parcels[parcel]))+"\n提炼一枚→"+str(f.grade)+"阶×"+str(logic.settings.refine_yield)+"（本机）"
		b.custom_minimum_size=Vector2(310,51);b.pressed.connect(ask_refine.bind(parcel));list.add_child(b);b.disabled=not logic.settings.enabled
	if not any:label(board,"尚无已获得的真实原晶石。到原秘境实际探索领取；未凭空增加高阶石。",603,151,300,100,15)
	label(board,feedback,602,485,312,48,14)
func _pet(d:Dictionary)->void:
	panel(board,11,89,568,451,Color("#f6dcb6"));panel(board,587,89,342,451,Color("#f3d6ab"))
	label(board,"原幻兽90★以上才可飞升；以下只预览确切原物种的0阶每石概率和最大四枚。本机评星不计入原90★，真实成长/总星公式未证，不能直接给予仙兽。",23,102,544,98,15)
	if pet_id=="" and not profile.pets.is_empty():pet_id=str(profile.pets.keys()[0])
	var q=logic.pet_preview(profile,pet_id)
	if q.ok:
		label(board,q.name+"　档内普通"+str(q.ordinary_stars)+"★／本机初值"+(str(q.local_score)+"分" if q.local_assessed else "未评"),25,211,527,40,18)
		label(board,"0阶原每石量纲 "+str(q.raw_per)+"／10000；按本机相加预览2石 "+str(mini(10000,2*q.raw_per)/100.)+"%，4石 "+str(mini(10000,4*q.raw_per)/100.)+"%。原四格截图证一个示例，不冒称最终成功/能力。",25,260,527,105,15)
		label(board,q.message,25,390,527,60,17)
	else:label(board,q.message,25,211,527,70,16)
	var b=button(board,"飞升（未开放完整仙兽结算）",25,481,520,37,func():pass);b.disabled=true;b.name="PetAscentLocked"
	label(board,"本人随身幻兽，兵营/封印等不会自动取回",601,100,315,55,16)
	var sc=ScrollContainer.new();place(board,sc,598,159,320,355)
	var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(list)
	for key in profile.pets:
		var pt=logic.pet_preview(profile,key)
		if not pt.ok:continue
		var b2=Button.new();b2.name="StonePet_"+key;b2.text=pt.name+" 普通"+str(pt.ordinary_stars)+"★ "+("档内达90" if pt.gate else "未达90")+" / 初值"+(str(pt.local_score)+"分" if pt.local_assessed else "未评")
		b2.pressed.connect(select_pet.bind(key));list.add_child(b2)
func ask_refine(id:String)->void:ask("refine",id,1)
func ask_merge()->void:ask("merge",str(selected),qty)
func ask(kind:String,key:String,n:int)->void:
	var q=logic.quote(profile,kind,key,n,permitted)
	if not q.ok:feedback=q.message;rebuild();return
	pending=q
	verify.dialog_text=("真实原晶石一枚→对应%d阶本机%d枚。原提炼数量未知，可配；无人物银、灵石或乐园币支付。"%[q.grade,q.policy.refine_yield]) if kind=="refine" else ("本机合成：投入同阶%d枚，成功得下一阶1枚。本机成功率%.2f%%；失败%s，原服公式未证。"%( [q.qty,float(q.chance)/100.,"消耗" if q.policy.merge_fail_consumes else "保留"] ))
	verify.popup_centered(Vector2i(530,180))
func commit()->void:
	var q=pending;pending={}
	var r=logic.apply(profile,q,permitted,persist,int(Time.get_unix_time_from_system()))
	feedback=str(r.message);rebuild()
