extends Window
## Source-backed speech panel; missing portrait is intentionally not replaced with other NPC artwork.
const Bath=preload("res://game/roster_bath.gd")
const Art=preload("res://app/npc_dialog_art.gd")
var api=Bath.new();var art=Art.new();var p={};var entry="";var save_:Callable;var token=0;var hint:Label;var body_text:Label;var action:Button;var no_:Button;var live:Label
func text_(parent,t:String,n:int)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",Color("#643d34"));l.add_theme_font_size_override("font_size",n);parent.add_child(l);return l
func btn_(parent,t:String,f:Callable)->Button:
	var b=Button.new();b.text=t;b.pressed.connect(f);parent.add_child(b);var pic=art.tex("choice");if pic!=null:b.icon=pic;b.expand_icon=true;b.add_theme_constant_override("icon_max_width",21)
	return b
func setup(profile:Dictionary,source:String,ledger,kind:String,state:Dictionary,talk:bool,writer:Callable):
	name="RosterBathDialog";title="陶莎莎 · 幻兽保洁员";transient=true;exclusive=true;wrap_controls=false
	p=profile;entry=kind;save_=writer;api.open(source,ledger,state,talk);art.setup(source)
	var frame=Panel.new();frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(frame)
	var box=StyleBoxFlat.new();box.bg_color=Color("#ffedc9");box.border_color=Color("#da9b90");box.set_border_width_all(3);box.set_corner_radius_all(12);frame.add_theme_stylebox_override("panel",box)
	var original=art.tex("bg")
	if original!=null:
		var pic=TextureRect.new();pic.texture=original;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.add_child(pic);pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new();frame.add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left","margin_right","margin_top","margin_bottom"]:margin.add_theme_constant_override(k,13)
	var v=VBoxContainer.new();margin.add_child(v);var top=HBoxContainer.new();v.add_child(top);var ttl=text_(top,"陶莎莎　/　幻兽保洁员",20);ttl.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var x=btn_(top,"×",dismiss);var close=art.tex("close");if close!=null:x.icon=close
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(sc);var inside=VBoxContainer.new();inside.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(inside)
	live=text_(inside,"",13);hint=text_(inside,"",14);body_text=text_(inside,"",15)
	var bottom=HBoxContainer.new();v.add_child(bottom);action=btn_(bottom,"给幻兽洗澡",interact);no_=btn_(bottom,"还是算了",dismiss)
	var vw=get_parent().get_window();var visible_area=vw.size;if visible_area.x<100 or visible_area.y<100:visible_area=Vector2i(1280,760)
	var s=Vector2i(mini(690,maxi(280,visible_area.x-20)),mini(270,maxi(175,visible_area.y-20)));var o=Vector2i((visible_area.x-s.x)/2,visible_area.y-s.y-12)
	if not vw.gui_embed_subwindows:o+=vw.position
	size=s;close_requested.connect(dismiss);refresh();popup(Rect2i(o,s))
func label_for(a:Dictionary)->String:
	return "%s · %s"%[str(a.name),str(a.uid).right(8)]
func refresh():
	var q=api.batch(p);var names=[];if q.ok:
		for a in q.rows:names.append(label_for(a)+"（"+("焕然一新" if a.known else "未记录")+"）")
	live.text=("原城当面" if entry=="npc" else "本机异地代办" if api.access(entry) else "只读向导（未在原保洁员处）")+"　·　普通币 "+str(int(p.get("gold",0)))
	var conf=api.config();hint.text="仙隐城 1000：导航(256,218)，保洁员图标(253,218)。原价1万金币；" + ("本次实扣%d普通币（%d:1，向上取整）。"%[Bath.local_cost(int(conf.original_coins_per_local_coin)),int(conf.original_coins_per_local_coin)] if not conf.is_empty() else "本机费用配置无效，未报价。")
	body_text.text="随身："+("、".join(names) if q.ok else str(q.message))+"。不处理房仓、市仓、课堂、兵营和牢笼中的幻兽。"
	action.disabled=not api.access(entry) or not q.ok or not q.get("change",false);action.text="给幻兽洗澡"
func interact():
	if token==0:
		var q=api.quote(p,entry);if not q.ok:hint.text=q.message;return
		token=q.token;body_text.text=q.message+"\n"+"、".join(q.rows.map(func(a):return label_for(a)));action.text="没问题，开始洗吧！";return
	var r=api.commit(p,token,save_);token=0;refresh();hint.text=r.message
func dismiss():token=0;api.cancel();hide();queue_free()
