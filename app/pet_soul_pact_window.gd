extends Window
## 5670 GUI.ini 0-410/410-1554..62/2685..93: 390×510, nine targets on a page.
signal updated(message:String)
const Pact=preload("res://game/pet_soul_pact.gd")
const Art=preload("res://app/breeder_art.gd")
const Eggs=preload("res://game/egg_package.gd")
var model=Pact.new();var profile={};var writer:Callable
var item="";var selected="";var page=0;var keys=[];var buttons=[];var faces={};var token=0
var note:Label;var pager:Label;var prev:Button;var next:Button;var request:Button;var review:ConfirmationDialog
func place(n:Control,x:int,y:int,w:int,h:int):add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func label(msg:String,x:int,y:int,w:int,h:int)->Label:
	var n=Label.new();n.text=msg;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",14);n.add_theme_color_override("font_color",Color("#4b2b1a"));place(n,x,y,w,h);return n
func button(msg:String,x:int,y:int,w:int,h:int,cb:Callable)->Button:
	var b=Button.new();b.text=msg;b.add_theme_font_size_override("font_size",14);b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.pressed.connect(cb);place(b,x,y,w,h);return b
func open(p:Dictionary,root_:String,birth,item_:String,w:Callable):
	name="PetSoulPact";title=Pact.NAMES.get(item_,"幻兽血契");size=Vector2i(390,510);min_size=size;unresizable=true;transient=true;exclusive=true
	profile=p;model.source=root_;model.birth=birth;item=item_;writer=w
	close_requested.connect(close);var bg=ColorRect.new();bg.color=Color("#e2c093");place(bg,0,0,390,510);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var raw=Art.frame(root_,"PetAnima_Sign1BG" if item==Pact.SIGN else "PetAnima_Unchain1BG",0,"data/interface/petanima/"+("petanimasign1bg.dds" if item==Pact.SIGN else "petanimaunchain1bg.dds"))
	if raw!=null:
		var image=TextureRect.new();image.texture=raw;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;place(image,0,0,390,510)
	label("幻兽灵魂血契" if item==Pact.SIGN else "血契解约书",138,16,194,25)
	note=label("选择自己的幻兽。买道具不等于签订；每次实际使用一份。",24,48,342,62)
	var h=Pact.ledger(p);var eggs=Eggs.source(root_,birth)
	for key in p.get("pets",{}):
		var pet=p.pets[key];var check=birth.inspect(pet)
		if not check.get("ok",false):continue
		keys.append(key)
		var acq=pet.birth6.get("acquired",{})
		if acq is Dictionary and acq.get("native_held")==true:
			if eggs.receipt_valid(p,{"id":key,"pet":pet,"fingerprint":acq.get("egg_binding","")}):faces[key]=eggs.portrait(str(acq.get("egg_item_id","")))
		elif not Pact.Role.unit_pet(pet).is_empty():faces[key]=Pact.Role.png_face(root_,str(Pact.Role.unit_pet(pet).look))
	selected=keys[0] if not keys.is_empty() else ""
	for i in 9:
		var b=button("",24+(i%3)*117,120+floori(i/3.)*116,108,100,pick.bind(i));b.toggle_mode=true;b.expand_icon=true;b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP;b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;buttons.append(b)
	request=button("预览",60,478,78,28,preview);prev=button("‹",158,478,31,28,turn.bind(-1));next=button("›",214,478,31,28,turn.bind(1));pager=label("",190,481,27,18);button("取消",265,478,75,28,close)
	review=ConfirmationDialog.new();review.title="确认使用原物品";review.ok_button_text="确认消耗一份";review.cancel_button_text="取消";review.confirmed.connect(finish);review.canceled.connect(discard);add_child(review);refresh();popup_centered()
func refresh():
	var h=Pact.ledger(profile)
	for i in 9:
		var n=page*9+i;var b=buttons[i];b.visible=n<keys.size()
		if not b.visible:continue
		var k=keys[n];var pet=profile.pets.get(k,{})
		if pet.is_empty():b.disabled=true;continue
		var state=h.get("states",{}).get(pet.birth6.uid,{});var status={"free":"未绑定","bound":"已签订","pending":"待解约"}.get(state.get("state","free"),"?")
		b.text=str(pet.name)+"\n"+str(status);b.tooltip_text="%s · Lv.%d\n%s\n%s"%[pet.name,pet.level,pet.birth6.uid,("本地到期UTC "+Time.get_datetime_string_from_unix_time(int(state.due),true) if state.get("state")=="pending" else str(status))]
		b.icon=faces.get(k);b.button_pressed=k==selected
	prev.disabled=page==0;next.disabled=(page+1)*9>=keys.size();pager.text=str(page+1)
	request.disabled=token!=0 or not model.check(profile,selected,item,false).ok
func turn(z:int):discard();page=clampi(page+z,0,maxi(0,ceili(keys.size()/9.)-1));refresh()
func pick(i:int):
	if page*9+i>=keys.size():return
	discard();selected=keys[page*9+i];var q=model.check(profile,selected,item,false);note.text=str(q.message);refresh()
func preview():
	var q=model.quote(profile,selected,item);note.text=q.message
	if not q.ok:refresh();return
	token=q.token;review.dialog_text="%s · %s\n%s\n%s"%[Pact.NAMES[item],profile.pets[selected].name,q.uid,q.message];review.popup_centered(Vector2i(440,200));refresh()
func discard():model.cancel();token=0;refresh()
func finish():
	var q=model.commit(profile,token,writer);token=0;note.text=q.message
	if q.ok:updated.emit(q.message)
	refresh()
func close():model.cancel();hide();queue_free()
