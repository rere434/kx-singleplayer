extends Window
const Policy=preload("res://app/interaction_policy.gd")
var bound_uid="";var committing=false;var closing=false
signal changed(msg:String)
const B=preload("res://game/pet_book_study.gd")
const Forget=preload("res://game/pet_book_forget.gd")
var forgetting=Forget.new();var ftoken=0;var fdialog:ConfirmationDialog;var strip:HBoxContainer;var forget_buttons={};var forget_look=""
const RankWin=preload("res://app/pet_book_rank_window.gd")
var ranks:Button;var rank_window
const N=preload("res://game/pet_nickname.gd")
const Reader=preload("res://world/source_reader.gd")
var p={};var key="";var ledger;var root_path="";var writer:Callable;var api=B.new();var source;var reader=Reader.new()
var native_core;var gear={};var imgs={};var picked="";var ticket=0;var header:Label;var info:Label;var result:Label;var study:Button;var row:GridContainer;var opts={};var own_slots:Label
func new_label(t:String,parent)->Label:
	var n=Label.new();n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.text=t;parent.add_child(n);return n
func close():
	closing=true;forgetting.cancel();ftoken=0;api.cancel();hide();queue_free()
func open(profile:Dictionary,id:String,birth,path:String,save:Callable,core=null):
	native_core=core;p=profile;key=id;ledger=birth;root_path=path;writer=save;source=B.source(path)
	bound_uid=str(N.subject(p,key,ledger).get("uid",""))
	title="学习技能 · 幻兽兽诀";exclusive=true;transient=true;size=Vector2i(590,545)
	var m=MarginContainer.new();add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:m.add_theme_constant_override("margin_"+edge,12)
	var v=VBoxContainer.new();m.add_child(v);header=new_label("",v);own_slots=new_label("",v);strip=HBoxContainer.new();strip.name="OwnLearnedSixSlots";v.add_child(strip)
	fdialog=ConfirmationDialog.new();fdialog.name="ConfirmForgetPetBook";fdialog.title="确认遗忘";fdialog.ok_button_text="遗忘这一个技能";fdialog.cancel_button_text="保留";add_child(fdialog)
	fdialog.confirmed.connect(finish_forget);fdialog.canceled.connect(cancel_forget)
	new_label("可学兽诀（一级）",v);row=GridContainer.new();row.columns=3;v.add_child(row);info=new_label("",v);info.custom_minimum_size.y=70;result=new_label("装备、星级和内丹不因浏览本窗改变。",v);result.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var bar=HBoxContainer.new();v.add_child(bar);study=Button.new();study.name="ConfirmPetBook";bar.add_child(study);study.pressed.connect(confirm)
	ranks=Button.new();ranks.name="OpenBookRanks";ranks.text="提升技能 ↑";bar.add_child(ranks);ranks.pressed.connect(open_rank)
	var close_=Button.new();close_.text="关闭";bar.add_child(close_);close_.pressed.connect(close);close_requested.connect(close);focus_exited.connect(func():
		if not closing and ticket!=0:api.cancel();ticket=0;select_book(picked))
	if source!=null:
		reader.open(path);imgs=reader._ani("ani/Magic.Ani");forget_look=str(reader._ani("ani/Control.Ani").get("eud_forgetbtn",""))
		for bid in source.facts:
			var r=source.facts[bid];var opt=Button.new();opt.name="PetBook"+bid;opt.text=r.title
			var original=str(imgs.get(r.skill,""));if original.begins_with("data/magic/"):opt.icon=reader.texture(reader.locate(original))
			opt.tooltip_text="原5670指向："+original if original!="" else "本机缺原图标映射"
			row.add_child(opt);opts[bid]=opt;opt.pressed.connect(select_book.bind(bid))
		select_book("2000017" if source.facts.has("2000017") else source.facts.keys()[0])
	else:header.text="原书、技能与学习条件无有效对应";study.disabled=true;ranks.disabled=true
	popup_centered(size)
func select_book(bid:String):
	if source==null or not source.facts.has(bid):return
	cancel_forget();picked=bid;ticket=0;api.cancel();var r=source.facts[bid];var who=N.subject(p,key,ledger);var pet=p.get("pets",{}).get(key,{});var known=B.learned(p,pet,source)
	header.text="%s（%s）· 学习技能" % [who.get("name","未核个体"),who.get("species","未知物种")]
	ranks.disabled=not known.get("ok") or not known.get("rows",{}).has(bid) or bid in [B.Double.SKU,B.React.SKU,B.PaidGuard.SKU]
	var names=[]
	for k in known.get("rows",{}):
		var st=preload("res://game/pet_book_ranks.gd").rank_effect(p,who.get("uid",""),source,k)
		names.append(known.rows[k].title+("（%s级）"%str(st.id).substr(1,1) if not st.is_empty() else "（1级）"))
	draw_slots(known,pet);own_slots.text="本宠已学兽诀："+("尚无" if names.is_empty() else "、".join(names))
	info.text="一级%s\n%s\n所需：%s ×1　当前拥有：%d\n原商店：幻兽 → 技能书，%d 灵石；学习窗口不会代购。"%[r.title,r.desc,r.name,int(p.get("inventory",{}).get(bid,0)),r.price]
	study.text="学习（耗一本）" if not review_book(bid) else "学习（需确认）";var q=api.quote(p,key,bid,root_path,ledger,native_core) if who.get("ok",false) else who;api.cancel()
	study.disabled=not q.get("ok",false);result.text=("高值书需确认一次，成功只扣已有一本。" if review_book(bid) else "选定原书后点击学习，只消耗已有一本。") if not study.disabled else str(q.message)
func review_book(id:String)->bool:
	var risks=["deterministic_learning"]
	if source==null or not source.facts.has(id):risks=["unknown"]
	elif int(source.facts[id].price)>=270:risks=["rare_item"]
	return Policy.review("none",0,risks).confirm
func confirm():
	if closing or committing or study.disabled or bound_uid=="" or N.subject(p,key,ledger).get("uid")!=bound_uid:return
	if ticket==0:
		var q=api.quote(p,key,picked,root_path,ledger,native_core);result.text=q.message
		if not q.ok:return
		ticket=q.token
		if review_book(picked):study.text="确认消耗并学习";return
	committing=true;var t=ticket;ticket=0
	var r=api.commit(p,t,ledger,writer);committing=false;select_book(picked);result.text=r.message
	if r.ok:changed.emit(r.message)

func open_rank():
	if ranks.disabled:return
	if is_instance_valid(rank_window):rank_window.grab_focus();return
	ticket=0;api.cancel();rank_window=RankWin.new();add_child(rank_window)
	rank_window.changed.connect(func(msg):select_book(picked);result.text=msg;changed.emit(msg))
	rank_window.open(p,key,picked,root_path,ledger,writer)

func draw_slots(known:Dictionary,pet:Dictionary):
	for child in strip.get_children():strip.remove_child(child);child.queue_free()
	forget_buttons={};var a=known.get("rows",{}).keys();var stock=B.wallet(p)
	if not stock.is_empty():a.sort_custom(func(x,y):return int(stock.tickets[pet[B.MARK][x]].purchase)<int(stock.tickets[pet[B.MARK][y]].purchase))
	var cap=int(B.settings().get("book_slots",0))
	for n in 6:
		var frame=Control.new();frame.name="SkillSlot"+str(n+1);frame.custom_minimum_size=Vector2(66,54);strip.add_child(frame)
		var bg=Panel.new();bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if n>=a.size():
			var no=Label.new();no.text="空" if n<cap else "锁";no.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;no.modulate=Color("#948c84");frame.add_child(no);no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);continue
		var bid=str(a[n]);var r=known.rows[bid];var item=Button.new();item.name="Learned"+bid;item.flat=true;item.tooltip_text=r.title;frame.add_child(item);item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var image=str(imgs.get(r.skill,""));item.icon=reader.texture(reader.locate(image)) if not image.is_empty() else null
		if item.icon==null:item.text=r.title
		item.pressed.connect(select_book.bind(bid))
		var del=Button.new();del.name="Forget"+bid;del.custom_minimum_size=Vector2(18,18);del.flat=true;del.focus_mode=Control.FOCUS_ALL;frame.add_child(del)
		del.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);del.offset_left=-23;del.offset_top=-23;del.offset_right=-2;del.offset_bottom=-2
		del.icon=reader.texture(reader.locate(forget_look)) if not forget_look.is_empty() else null
		if del.icon==null:del.text="⊘";del.add_theme_font_size_override("font_size",13)
		del.tooltip_text="技能忘记 · "+r.title+("（本机缺原按钮贴图）" if del.icon==null else "");del.pressed.connect(start_forget.bind(bid));forget_buttons[bid]=del
func cancel_forget():
	forgetting.cancel();ftoken=0
	if is_instance_valid(fdialog):fdialog.hide()
func start_forget(bid:String):
	api.cancel();ticket=0;cancel_forget();var ask=forgetting.quote(p,key,bid,ledger,root_path)
	result.text=ask.message
	if ask.ok:
		ftoken=ask.token;fdialog.dialog_text=ask.message;fdialog.popup_centered(Vector2i(425,170))
func finish_forget():
	if ftoken==0:return
	var got=forgetting.commit(p,ftoken,ledger,writer);ftoken=0;fdialog.hide();select_book(picked)
	result.text=got.message
	if got.ok:changed.emit(got.message)
