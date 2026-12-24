extends Window
signal changed(msg:String)
const B=preload("res://game/pet_book_study.gd")
const RankWin=preload("res://app/pet_book_rank_window.gd")
var ranks:Button;var rank_window
const N=preload("res://game/pet_nickname.gd")
const Reader=preload("res://world/source_reader.gd")
var p={};var key="";var ledger;var root_path="";var writer:Callable;var api=B.new();var source;var reader=Reader.new()
var native_core;var gear={};var imgs={};var picked="";var ticket=0;var header:Label;var info:Label;var result:Label;var study:Button;var row:GridContainer;var opts={};var own_slots:Label
func new_label(t:String,parent)->Label:
	var n=Label.new();n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.text=t;parent.add_child(n);return n
func close():
	api.cancel();hide();queue_free()
func open(profile:Dictionary,id:String,birth,path:String,save:Callable,core=null):
	native_core=core;p=profile;key=id;ledger=birth;root_path=path;writer=save;source=B.source(path)
	title="学习技能 · 幻兽兽诀";exclusive=true;transient=true;size=Vector2i(575,440)
	var m=MarginContainer.new();add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:m.add_theme_constant_override("margin_"+edge,12)
	var v=VBoxContainer.new();m.add_child(v);header=new_label("",v);own_slots=new_label("",v)
	new_label("可学兽诀（一级）",v);row=GridContainer.new();row.columns=3;v.add_child(row);info=new_label("",v);info.custom_minimum_size.y=70;result=new_label("装备、星级和内丹不因浏览本窗改变。",v);result.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var bar=HBoxContainer.new();v.add_child(bar);study=Button.new();study.name="ConfirmPetBook";bar.add_child(study);study.pressed.connect(confirm)
	ranks=Button.new();ranks.name="OpenBookRanks";ranks.text="提升技能 ↑";bar.add_child(ranks);ranks.pressed.connect(open_rank)
	var close_=Button.new();close_.text="关闭";bar.add_child(close_);close_.pressed.connect(close);close_requested.connect(close)
	if source!=null:
		reader.open(path);imgs=reader._ani("ani/Magic.Ani")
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
	picked=bid;ticket=0;api.cancel();var r=source.facts[bid];var who=N.subject(p,key,ledger);var pet=p.get("pets",{}).get(key,{});var known=B.learned(p,pet,source)
	header.text="%s（%s）· 学习技能" % [who.get("name","未核个体"),who.get("species","未知物种")]
	ranks.disabled=not known.get("ok") or not known.get("rows",{}).has(bid) or bid in [B.Double.SKU,B.React.SKU]
	var names=[]
	for k in known.get("rows",{}):
		var st=preload("res://game/pet_book_ranks.gd").rank_effect(p,who.get("uid",""),source,k)
		names.append(known.rows[k].title+("（%s级）"%str(st.id).substr(1,1) if not st.is_empty() else "（1级）"))
	own_slots.text="本宠已学兽诀："+("尚无" if names.is_empty() else "、".join(names))
	info.text="一级%s\n%s\n所需：%s ×1　当前拥有：%d\n原商店：幻兽 → 技能书，%d 灵石；学习窗口不会代购。"%[r.title,r.desc,r.name,int(p.get("inventory",{}).get(bid,0)),r.price]
	study.text="预览学习";var q=api.quote(p,key,bid,root_path,ledger,native_core) if who.get("ok",false) else who;api.cancel()
	study.disabled=not q.get("ok",false);result.text="查看后需再次确认，成功只扣书。" if not study.disabled else str(q.message)
func confirm():
	if ticket==0:
		var q=api.quote(p,key,picked,root_path,ledger,native_core);result.text=q.message
		if q.ok:ticket=q.token;study.text="确认消耗并学习"
		return
	var r=api.commit(p,ticket,ledger,writer);ticket=0;select_book(picked);result.text=r.message
	if r.ok:changed.emit(r.message)

func open_rank():
	if ranks.disabled:return
	if is_instance_valid(rank_window):rank_window.grab_focus();return
	ticket=0;api.cancel();rank_window=RankWin.new();add_child(rank_window)
	rank_window.changed.connect(func(msg):select_book(picked);result.text=msg;changed.emit(msg))
	rank_window.open(p,key,picked,root_path,ledger,writer)
