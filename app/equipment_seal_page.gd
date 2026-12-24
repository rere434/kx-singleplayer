extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_seal_smith.gd")
const State=preload("res://game/addition_state.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Star=preload("res://game/local_star_assessment.gd")
var art=Art.new()
var smith=Smith.new()
var profile={}
var persist_profile:=Callable()
var source=""
var picked_pet=""
var picked_gear=""
var gear_ids=[]
var pet_keys=[]
var token=0
var pets:OptionButton
var gears:OptionButton
var equip_pic:TextureRect
var pet_pic:TextureRect
var icon_note:Label
var stage:Control
var info:Label
var hint:Label
var wallet:Label
var ask:Label
var seal_button:Button
var release_button:Button
var confirm:Button
var reject:Button
var face_text=""
var diagnostics={}
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x:float,y:float,w:float,h:float):
	n.position=Vector2(x,y);n.size=Vector2(w,h)
func lab(host:Control,words:String,x,y,w,h,sz:=16,col:=Color("#fae7c4"))->Label:
	var l=art.txt(host,words,sz,col);place(l,x,y,w,h);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func icon_box(host:Control,x,y,w,h)->TextureRect:
	var v=TextureRect.new();host.add_child(v);place(v,x,y,w,h);v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;v.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;v.mouse_filter=MOUSE_FILTER_IGNORE;return v
func setup(p:Dictionary,path:String,book,births)->void:
	name="EquipmentSeal";profile=p;source=path;smith.setup(path,book,births)
	art.resolver.root_path=path;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true);face_text=art._file(["ani","EudemonFace.ani"],4194304,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);art.txt(top,"封印幻兽 · 装备",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(top,"查封印材料",open_fieldguide)
	art.action(top,"返回背包",func():smith.cancel();back_requested.emit())
	wallet=art.txt(self,"",16)
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var body=VBoxContainer.new();sc.add_child(body);body.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new();body.add_child(center);var side=HBoxContainer.new();center.add_child(side);side.add_theme_constant_override("separation",16)
	stage=Control.new();stage.custom_minimum_size=Vector2(390,532);side.add_child(stage)
	var seal_skin=art._frame0(art.art_text,"Seal_SealBG","data/interface/")
	var native=art._tex(seal_skin,true)
	# Do not borrow Equip_EquipZfPetBG: it is visually labeled 结阵附神,
	# a different PetSeal system. Reproduce the observed 2011 purple structure
	# when the complete original Seal_SealBG is missing from this sample.
	if native!=null:art.picture(stage,"Seal_SealBG",stage.custom_minimum_size,"封印幻兽")
	else:
		var panel=Panel.new();stage.add_child(panel);panel.size=stage.custom_minimum_size
		var style=StyleBoxFlat.new();style.bg_color=Color("#454478");style.border_color=Color("#d99c63");style.set_border_width_all(5);style.set_corner_radius_all(14);panel.add_theme_stylebox_override("panel",style)
		var title=lab(stage,"封印幻兽",20,6,350,30,21,Color("#ffe2b5"))
	diagnostics.seal_skin="Seal_SealBG" if native!=null else "2011_official_layout_reconstruction"
	lab(stage,"本机实物 · 一件一宠",30,30,330,25,14)
	pet_pic=icon_box(stage,40,62,138,120);equip_pic=icon_box(stage,213,62,138,120)
	icon_note=lab(stage,"幻兽原头像 / 装备原图标",20,182,350,38,14)
	info=lab(stage,"",30,225,330,210,16)
	var release=Control.new();release.custom_minimum_size=Vector2(390,532);side.add_child(release)
	art.picture(release,"Equip_EquipZf2BG",release.custom_minimum_size,"释放阵法位")
	lab(release,"真实持有幻兽",27,32,335,28,16)
	pets=OptionButton.new();release.add_child(pets);place(pets,28,64,335,42);pets.item_selected.connect(select_pet)
	lab(release,"真实装备（原可核部位）",27,112,335,28,16)
	gears=OptionButton.new();release.add_child(gears);place(gears,28,143,335,42);gears.item_selected.connect(select_gear)
	hint=lab(release,"",27,190,335,210,14,Color("#fff0dc"))
	seal_button=art.action(stage,"封印",request.bind("seal"));place(seal_button,37,460,150,45)
	release_button=art.action(release,"释魂",request.bind("release"));place(release_button,122,460,144,45)
	ask=art.txt(body,"",16);ask.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var actions=HBoxContainer.new();body.add_child(actions)
	confirm=art.action(actions,"确认支付并保存",accept)
	reject=art.action(actions,"取消",func():smith.cancel();token=0;ask.text="未支付，原档未变。";refresh())
	art.txt(body,"参考原客户端封印/释魂窗口。原资料未齐只显示原因；实际费用为原金币折算本机银，普通胜场积累本机师门贡献，不是原服贡献账本。",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func select_pet(i:int):
	picked_pet=pet_keys[i] if i>=0 and i<pet_keys.size() else "";smith.cancel();token=0;ask.text="";refresh()
func select_gear(i:int):
	picked_gear=gear_ids[i] if i>=0 and i<gear_ids.size() else "";smith.cancel();token=0;ask.text="";refresh()
func face(id:String)->Texture2D:
	var row=smith.facts.species.get(id,{})
	if row.is_empty():return null
	var rel=art._frame0(face_text,"Face"+str(row.look),"data/")
	return art._tex(rel,true)
func refresh():
	var x=Credit.ledger(profile)
	wallet.text="银两：%d　 本机师门贡献：%d"%[profile.get("gold",0),Credit.balance(x)]
	pet_keys=[];pets.clear();pets.add_item("请选择储备幻兽");pet_keys.append("")
	for k in profile.get("pets",{}):
		var q=profile.pets[k]
		if not smith.facts.species.has(str(q.get("type_id",""))):continue
		pet_keys.append(k);pets.add_item(str(q.name)+" "+str(Star.effective(q))+"★"+(" · 出征" if q.get("deployed",false) else ""))
	pets.select(maxi(0,pet_keys.find(picked_pet)))
	gear_ids=[];gears.clear();gears.add_item("请选择装备");gear_ids.append("")
	for id in profile.get("inventory",{}):
		if smith.addition==null or smith.addition.row(id).is_empty() or smith.facts.slot(id)=="":continue
		var row=smith.addition.row(id);var record=State.record(profile,id)
		gear_ids.append(id);gears.add_item(str(row.name)+(" · 已封印 "+str(record.seal.pet.name) if record.has("seal") else ""))
	gears.select(maxi(0,gear_ids.find(picked_gear)))
	var q=State.record(profile,picked_gear).get("seal",{})
	var pet=q.get("pet",profile.get("pets",{}).get(picked_pet,{}))
	pet_pic.texture=face(str(pet.get("type_id","")));equip_pic.texture=art.icon(picked_gear) if not picked_gear.is_empty() else null
	icon_note.text=("原头像" if pet_pic.texture!=null else "原头像缺件")+" / "+("原装备图标" if equip_pic.texture!=null else "原装备图标缺件 "+picked_gear)
	var a=smith.preview(profile,"seal",picked_gear,picked_pet);var b=smith.preview(profile,"release",picked_gear)
	seal_button.disabled=not a.ok;release_button.disabled=not b.ok
	info.text=str(a.message if q.is_empty() else b.message)
	hint.text=("已封：%s %d★ · %s +%d\n原出生UID不变；不可作为普通装备回收。"%[q.pet.name,q.stars,Smith.STAT_NAME[q.stat],q.value]) if not q.is_empty() else "样本已核%d个原封印物种；只列自己实际持有且出生可核的幻兽。不足30星、未撤出战斗、无真源均不开放。\n当前资料选项：%d只。"%[smith.facts.species.size(),pet_keys.size()-1]
	if is_instance_valid(ask):confirm.visible=token>0;reject.visible=token>0
func request(op:String):
	var q=smith.quote(profile,op,picked_gear,picked_pet)
	ask.text=str(q.message);token=int(q.get("token",0));refresh()
func accept():
	var r=smith.commit(profile,token,persist_profile);token=0;ask.text=r.message;refresh()

func open_fieldguide():
	var dialog=preload("res://app/gear_seal_fieldguide.gd").new()
	dialog.name="SealMaterialsGuide";add_child(dialog)
	dialog.open_for(profile,smith.facts,smith.births,picked_gear)
