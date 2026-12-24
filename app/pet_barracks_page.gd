extends VBoxContainer
## Actual 2333 four tabs and 3x4 species cells; right side owned pet selector.
const Barracks=preload("res://game/pet_barracks.gd")
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Star=preload("res://game/local_star_assessment.gd")
signal back_requested
var persist_profile:Callable
var logic=Barracks.new()
var reader=Reader.new()
var profile:Dictionary
var family="海洋系"
var species=""
var selected={}
var page_index=0
var wrap:Control
var note:Label
var put:Button
var take:Button
var confirm:ConfirmationDialog
var pending={}
var message=""
var allow_station=true
func box(bg:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=Color("#b67848");s.set_border_width_all(2);s.set_corner_radius_all(5);return s
func place(host:Control,n:Control,x:float,y:float,w:float,h:float)->void:host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,c:Color)->Panel:
	var n=Panel.new();n.add_theme_stylebox_override("panel",box(c));n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func text(host:Control,t:String,x:float,y:float,w:float,h:float,f:int=14)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#754421"));n.add_theme_font_size_override("font_size",f);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func button(host:Control,t:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var n=Button.new();n.text=t;n.add_theme_color_override("font_color",Color("#754421"));n.add_theme_color_override("font_hover_color",Color("#754421"));n.add_theme_stylebox_override("normal",box(Color("#ffdd9b")));n.add_theme_stylebox_override("hover",box(Color("#ffeeb9")));n.add_theme_stylebox_override("pressed",box(Color("#efb975")));n.pressed.connect(cb);place(host,n,x,y,w,h);return n
func art(section:String)->Texture2D:
	var path=str(reader._ani("ani/control.ani").get(("PetScenario_"+section).to_lower(),""))
	if not path.begins_with("data/interface/petscenario/") or path.get_extension()!="dds":return null
	var f=reader.locate(path)
	if f.is_empty() or FileAccess.get_size(f)>8388608:return null
	return reader.texture(f)
func texture(host:Control,t:Texture2D,x:float,y:float,w:float,h:float,keep:=false)->void:
	if t==null:return
	var n=TextureRect.new();n.texture=t;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h)
func face(pet:Dictionary)->Texture2D:
	var native=Role.unit_pet(pet)
	if not native.is_empty():return Role.png_face(logic.source,str(native.look))
	var a=str(pet.get("avatar",""))
	if not a.begins_with("monster_") or not a.trim_prefix("monster_").is_valid_int():return null
	var path=str(reader._ani("ani/eudemonface.ani").get("face"+str(int(a.trim_prefix("monster_"))),""))
	return reader.texture(reader.locate(path)) if path.begins_with("data/eudemonface/") and path.get_extension()=="dds" else null
func setup(p:Dictionary,root:String,births=null,can_station:bool=true)->void:
	name="PetBarracksPage";profile=p;allow_station=can_station;logic.prepare(root,births);reader.open(root)
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(sc)
	var center=CenterContainer.new();center.size_flags_vertical=Control.SIZE_EXPAND_FILL;center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(center)
	wrap=Control.new();wrap.custom_minimum_size=Vector2(910,530);center.add_child(wrap)
	confirm=ConfirmationDialog.new();confirm.title="本人兵营保管确认";confirm.ok_button_text="确定";confirm.cancel_button_text="取消";add_child(confirm);confirm.confirmed.connect(_commit);confirm.canceled.connect(func():pending={});confirm.close_requested.connect(func():pending={})
	rebuild()
func rebuild()->void:
	for n in wrap.get_children():wrap.remove_child(n);n.queue_free()
	panel(wrap,0,0,910,530,Color("#ebbd93"));var bg=art("InsideBG1")
	texture(wrap,bg,0,0,910,530)
	var title=text(wrap,"幻兽兵营",17,8,874,31,21);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text(wrap,"本机仿原布局" if bg==null else "本机原底图",15,14,170,24,12)
	button(wrap,"×",873,9,30,31,func():back_requested.emit())
	var d=logic.ledger(profile)
	if d.is_empty() or logic.error!="":text(wrap,"原资料或保管记录无法验证；不移动、不扣费。"+logic.error,24,90,850,70);return
	for i in Barracks.CATS.size():
		var f=Barracks.CATS[i];var b=button(wrap,f,22+i*132,44,127,36,_choose_family.bind(f));b.name="CampFamily"+str(i)
		if family==f:b.modulate=Color("#ffc382")
	panel(wrap,13,85,593,407,Color("#f6d2a5"));panel(wrap,614,43,284,449,Color("#f2c8a1"))
	var held={}
	for key in d.stationed:held[d.stationed[key].pet.type_id]=d.stationed[key]
	var group={}
	for sid in logic.admitted:
		if logic.admitted[sid].family==family:group[sid]=logic.admitted[sid].name
	for sid in held:
		if held[sid].family==family:group[sid]=held[sid].pet.name
	var ids=group.keys();ids.sort();page_index=clampi(page_index,0,maxi(0,ceili(float(ids.size())/12.)-1))
	if not species in ids:species="";selected={}
	var card=art("SmallPic");var j=0
	for sid in ids.slice(page_index*12,page_index*12+12):
		var x=20+(j%3)*193;var y=91+int(j/3)*91
		var occupied=held.get(sid,{})
		panel(wrap,x,y,187,87,Color("#eab788"));texture(wrap,card,x,y,187,87)
		text(wrap,group[sid],x+8,y+4,160,22,14)
		text(wrap,"未驻扎" if occupied.is_empty() else "%d★ · %s"%[Star.effective(occupied.pet),"原随身" if occupied.from=="roster" else "原宠仓"],x+8,y+62,143,20,12)
		if not occupied.is_empty():texture(wrap,face(occupied.pet),x+8,y+27,47,32,true)
		var b=button(wrap,"选入" if occupied.is_empty() else "查看",x+111,y+27,69,32,_choose_species.bind(sid));b.name="CampSpecies"+str(sid)
		if species==sid:b.modulate=Color("#ffc178")
		j+=1
	if ids.is_empty():text(wrap,"本机宝典/原独立交易与出生表无该系可确证物种。",35,107,542,65,16)
	button(wrap,"‹",205,462,50,26,func():page_index-=1;selected={};rebuild())
	text(wrap,"%d/%d"%[page_index+1,maxi(1,ceili(float(ids.size())/12.))],263,462,77,26,14)
	button(wrap,"›",340,462,50,26,func():page_index+=1;selected={};rebuild())
	text(wrap,"幻兽选择",631,53,245,28,19)
	text(wrap,"同物种仅一只；只可选本人随身储备或已建私人房仓。原生/未核四系宠不猜。",625,85,262,55,13)
	var stored=held.get(species,{})
	if not stored.is_empty():
		texture(wrap,face(stored.pet),650,156,74,58,true)
		text(wrap,str(stored.pet.name)+"　"+str(stored.id)+"\n当前驻扎；取回原保管处",626,219,249,71,15)
		take=button(wrap,"取回原保管处",629,318,250,34,_take.bind(str(stored.id)));take.name="CampReturn";take.disabled=not logic.return_quote(profile,str(stored.id)).ok or not persist_profile.is_valid()
	else:
		var candidates=[]
		if species!="":
			var locations=logic._locations(profile)
			for where_ in locations:
				for key in locations[where_]:
					var q=locations[where_][key]
					if q.get("type_id")==species and q.get("deployed")==false and not q.has("relief_deputy") and not q.has("relief_first_echelon"):candidates.append({"from":where_,"key":key,"pet":q})
		var sc=ScrollContainer.new();place(wrap,sc,627,148,256,170);var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(list)
		for a in candidates:
			var b=Button.new();b.text="%s  %d★  %s"%[a.pet.name,Star.effective(a.pet),"原随身" if a.from=="roster" else "房仓"];b.name="CampPet_"+str(a.key);b.tooltip_text=str(a.key);b.icon=face(a.pet);b.expand_icon=true;b.custom_minimum_size.y=39;b.pressed.connect(_choose_pet.bind(a));list.add_child(b)
		if candidates.is_empty():text(wrap,"没有当前物种可候选的本人储备宠。",635,161,236,65)
		put=button(wrap,"派驻所选个体",629,327,250,34,_put);put.name="CampPut";put.disabled=not allow_station or selected.is_empty() or selected.pet.type_id!=species or not logic.station_quote(profile,str(selected.get("from","")),str(selected.get("key",""))).ok or not persist_profile.is_valid()
	text(wrap,"已驻扎 %d · 已核原四系%d种\n在已建秘境可实际派驻；此处不额外发奖。"%[d.stationed.size(),logic.admitted.size()],627,405,254,67,14)
	note=text(wrap,message,19,500,866,29,13)
func _choose_family(f:String)->void:family=f;species="";selected={};page_index=0;message="";rebuild()
func _choose_species(s:String)->void:species=s;selected={};message="";rebuild()
func _choose_pet(a:Dictionary)->void:selected=a;message=str(a.pet.name)+" · "+str(a.key);rebuild()
func _put()->void:
	if selected.is_empty() or put.disabled:return
	var q=logic.station_quote(profile,selected.from,selected.key)
	if not q.ok:message=q.message;rebuild();return
	pending={"op":"put","q":q};confirm.dialog_text="派驻同一完整个体；从原保管处移出，不出征、不发奖励。此物种仅一只，原保管处满时取回会等待。";confirm.popup_centered(Vector2i(423,150))
func _take(k:String)->void:
	var q=logic.return_quote(profile,k)
	if not q.ok:message=q.message;rebuild();return
	pending={"op":"take","q":q};confirm.dialog_text="把同一个体完整取回原保管处？不收费，不生成新个体。";confirm.popup_centered(Vector2i(421,145))
func _commit()->void:
	var q=pending;pending={}
	if q.is_empty():return
	var r=logic.station(profile,q.q,int(Time.get_unix_time_from_system()),persist_profile) if q.op=="put" else logic.return_pet(profile,q.q,int(Time.get_unix_time_from_system()),persist_profile)
	message=str(r.message);selected={};rebuild()
