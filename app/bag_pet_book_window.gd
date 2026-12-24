extends Window
## The bag selects a real item and recipient; the same transactional study service handles the only commit.
signal changed(message)
const B=preload("res://game/pet_book_study.gd")
const Card=preload("res://app/source_slot_button.gd")
const Policy=preload("res://app/interaction_policy.gd")
const Reader=preload("res://world/source_reader.gd")
var model=B.new();var reader=Reader.new();var looks={};var faces={};var tex={}
var revision=0;var busy=false
var p={};var ledger;var core;var writer:Callable;var root_path="";var sku="";var src
var cardbox:GridContainer;var cards={};var caption:Label;var hint:Label;var accept:Button;var cancel_btn:Button;var token=0;var choice="";var closed=false
func _cancel():
	token=0;choice="";model.cancel()
	if is_instance_valid(accept):accept.hide();accept.disabled=true
func close():
	_cancel();closed=true;hide();queue_free()
func line(parent,text_="")->Label:
	var l=Label.new();l.text=text_;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func populate_faces():
	reader.open(root_path);faces=reader._ani("ani/EudemonFace.ani");var dup={}
	for line_ in reader._bytes("ini/EudemonType.ini",4194304).get_string_from_ascii().split("\n",false):
		var fields=line_.strip_edges().split("\t",true);if fields.size()<81 or not fields[0].is_valid_int() or not fields[79].is_valid_int():continue
		if looks.has(fields[0]) or dup.has(fields[0]):dup[fields[0]]=true;looks.erase(fields[0])
		else:looks[fields[0]]=str(int(fields[79]))
func portrait(pet:Dictionary)->Texture2D:
	var path_=str(faces.get("face"+str(looks.get(str(pet.get("type_id","")),"")),""))
	if path_.get_base_dir()!="data/eudemonface" or path_.get_extension().to_lower()!="dds" or not path_.get_file().get_basename().is_valid_int():return null
	if not tex.has(path_):tex[path_]=reader.texture(reader.locate(path_))
	return tex[path_]
func open(profile:Dictionary,bid:String,path:String,birth,pet_core,write:Callable):
	title="选择学习兽诀的幻兽";name="ChoosePetForBagBook";transient=true;exclusive=true;size=Vector2i(476,405);p=profile;sku=bid;root_path=path;ledger=birth;core=pet_core;writer=write;src=B.source(path)
	var m=MarginContainer.new();add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:m.add_theme_constant_override("margin_"+edge,12)
	var v=VBoxContainer.new();m.add_child(v);caption=line(v)
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(sc);cardbox=GridContainer.new();cardbox.columns=2;cardbox.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(cardbox)
	hint=line(v,"选择明确写有「学习给」的本人头像；普通书一次消耗，稀有书另确认一次。");hint.custom_minimum_size.y=48
	var bar=HBoxContainer.new();v.add_child(bar);accept=Button.new();accept.name="ConfirmBagBookStudy";accept.text="确认消耗一本并学习";bar.add_child(accept);accept.disabled=true;accept.hide();accept.pressed.connect(submit)
	cancel_btn=Button.new();cancel_btn.text="取消";bar.add_child(cancel_btn);cancel_btn.pressed.connect(close);close_requested.connect(close);focus_exited.connect(func():
		if not closed and token!=0:_cancel();hint.text="已失去窗口焦点，未消费。")
	populate_faces();refresh();popup_centered(size)
func refresh():
	revision+=1;_cancel();cards.clear()
	for ch in cardbox.get_children():cardbox.remove_child(ch);ch.queue_free()
	var wallet=B.wallet(p);var available=src!=null and src.facts.has(sku) and not wallet.is_empty() and p.get("inventory",{}).get(sku,0)>0 and writer.is_valid()
	caption.text=("%s  ×%d  ·  选择随身幻兽"%[src.facts[sku].name,int(p.inventory.get(sku,0))]) if src!=null and src.facts.has(sku) else "本机原书映射不完整"
	if not available:hint.text="背包和实际购买来源不符、已消耗、或存档不可写。";return
	var allkeys=p.get("pets",{}).keys();allkeys.sort()
	for k in allkeys:
		var pet=p.pets[k];if not pet is Dictionary:continue
		var who=B.N.subject(p,k,ledger);var b=Card.new();cardbox.add_child(b);cards[k]=b;b.name="PetChoice"+str(cards.size());b.custom_minimum_size=Vector2(200,49);b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var title_=B.N.display(pet,str(pet.get("name","未知物种")));var uid=str(pet.get("birth6",{}).get("uid",""))
		b.text="学习给 %s  Lv.%d\n%s · %s"%[title_,int(pet.get("level",0)),str(pet.get("name","?")),uid.right(10) if uid!="" else "无已核出生号"]
		b.set_meta("pet_key",k);b.set_meta("birth_uid",uid);b.icon=portrait(pet);b.add_theme_constant_override("icon_max_width",36)
		var reason=str(who.get("message","")) if not who.ok else "";var eligible=false
		if who.ok:
			var v=model.quote(p,k,sku,root_path,ledger,core);eligible=v.ok;reason=str(v.get("message",""));model.cancel()
		b.disabled=not eligible
		b.bind_slot({"title":"学习给 "+title_,"icon":b.icon,"subtitle":str(pet.get("name","?"))+" · "+uid.right(10),"rows":[{"label":"当前物品","value":src.facts[sku].name+" ×1"},{"label":"物种原技能","value":src.facts[sku].desc}],"reason":reason,"description":"普通书选择即学习；高值书再确认一次。不会另扣灵石。"},{"key":k,"uid":uid,"revision":revision})
		b.pressed.connect(select.bind(k,uid,revision))
func needs_review()->bool:
	var risk=["deterministic_learning"]
	if src==null or not src.facts.has(sku):risk=["unknown"]
	elif int(src.facts[sku].price)>=270:risk=["rare_item"]
	return Policy.review("none",0,risk).confirm
func select(k:String,uid:String,shown_revision:int=-1):
	if closed or busy or (shown_revision>=0 and shown_revision!=revision):return
	_cancel()
	if not cards.has(k) or cards[k].disabled or not p.get("pets",{}).has(k) or not p.pets[k] is Dictionary or p.pets[k].get("birth6",{}).get("uid")!=uid:hint.text="个体已变或不可学习；未扣书。";return
	var q=model.quote(p,k,sku,root_path,ledger,core);hint.text=q.message
	if not q.ok:return
	choice=k;token=q.token;hint.text+="\n出生号："+uid.right(10)
	if needs_review():accept.show();accept.disabled=false;return
	submit()
func submit():
	if closed or busy or token==0:return
	busy=true;var t=token
	token=0;accept.disabled=true;accept.hide()
	var r=model.commit(p,t,ledger,writer);_cancel();busy=false
	if not r.ok:refresh();hint.text=r.message;return
	closed=true # set before dispatch; no duplicate window/cell callbacks can submit again
	changed.emit(r.message);close()
