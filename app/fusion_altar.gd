extends PanelContainer
## Observable layout reference (official): /guide/pet/huanhua.shtml screenshot huanhua04.jpg.
## No downloaded reference image, source texture or private client table is embedded.
const Reader=preload("res://world/source_reader.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const GOLD=Color("#ffdf94")
const METAL=Color("#938992")
const DARK=Color("#322634")
const LIGHT=Color("#e9dcc8")
const ROSE=Color("#ebbbbb")
const BLUE=Color("#82cbea")
var host
var reader=Reader.new()
var mains:Array=[]
var auxiliaries:Array=[]
var focus:String=""
var chosen:Array=[]
var armed:=false
var note:String=""
var visual:Dictionary={}
var faces:Dictionary={}
var appearance:Dictionary={}
var has_source_frame:=false
var stage_art
var confirmation
var chooser
var portrait:Control
func setup(h)->void:
	host=h;reader.open(host.source)
	for u in host.book.encounter.get("units",[]):
		var t=str(u.get("source_type",""));var a=str(u.get("source_appearance",""))
		if a.begins_with("monster_"):appearance[t]=a
	for k in host.profile.get("pets",{}):
		if host.profile.pets[k].get("deployed",false):mains.append(str(k))
		else:auxiliaries.append(str(k))
	focus=str(mains[0]) if not mains.is_empty() else ""
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	rebuild()
func box(bg:Color,border:Color,bevel:int=1)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=bg;b.border_color=border;b.set_border_width_all(bevel);b.set_corner_radius_all(2)
	b.content_margin_left=6;b.content_margin_top=3;b.content_margin_right=6;b.content_margin_bottom=3;return b
func pad(node:Node,h:bool,sep:int=5):
	var v=HBoxContainer.new() if h else VBoxContainer.new();v.add_theme_constant_override("separation",sep);node.add_child(v);return v
func txt(node:Node,msg:String,sz:int=15,col:Color=LIGHT):
	var l=Label.new();l.text=msg;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",col)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;node.add_child(l);return l
func act(node:Node,title:String,cb:Callable,primary:=false)->Button:
	var b=Button.new();b.text=title;b.custom_minimum_size.y=30;b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",GOLD if primary else LIGHT);b.add_theme_color_override("font_disabled_color",Color("#a59a9c"))
	b.add_theme_stylebox_override("normal",box(Color("#69483c") if primary else DARK,GOLD if primary else METAL))
	b.add_theme_stylebox_override("hover",box(Color("#62485a"),GOLD));b.add_theme_stylebox_override("disabled",box(Color("#2e2731"),Color("#59515a")))
	b.pressed.connect(cb);node.add_child(b);return b
func panel(node:Node,bg:Color=DARK):
	var p=PanelContainer.new();p.add_theme_stylebox_override("panel",box(bg,METAL));p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;node.add_child(p);return p
func src(ani:String,id:String,prefix:String)->Texture2D:
	if host.source.is_empty():return null
	var table:Dictionary=reader._ani(ani);var rel:String=str(table.get(id.to_lower(),""))
	if not rel.begins_with(prefix) or rel.get_extension()!="dds":return null
	return reader.texture(reader.locate(rel))
func face(id:String)->Texture2D:
	var a:String=appearance.get(str(host.profile.pets.get(id,{}).get("type_id","")),"")
	if not a.begins_with("monster_"):return null
	if not faces.has(a):faces[a]=src("ani/eudemonface.ani","face"+str(int(a.trim_prefix("monster_"))),"data/eudemonface/")
	return faces[a]
func skin(id:String)->Texture2D:
	if not visual.has(id):visual[id]=src("ani/control.ani","AttributeM_"+id,"data/interface/attributemetamorphosed/")
	return visual[id]
func frame(id:String)->StyleBox:
	var tex=skin(id)
	if tex==null:return box(Color("#302334"),METAL,2)
	var s=StyleBoxTexture.new();s.texture=tex;s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=6;s.content_margin_bottom=5
	has_source_frame=true;return s
func rebuild():
	for c in get_children():remove_child(c);c.queue_free()
	add_theme_stylebox_override("panel",frame("BackGroundBG"))
	var sc=ScrollContainer.new();sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var col=pad(sc,false,5);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var title=pad(col,true,5);txt(title,"◆  幻化炉　／　属性幻化",22,GOLD)
	act(title,"装备与战利品",show_bag);act(title,"返回探索",func():host.enter_world())
	var under=pad(col,true,6);under.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var lead=pad(panel(under,Color("#20253b")),false,4);lead.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var row=pad(lead,true);txt(row,"主幻兽",17,GOLD)
	chooser=OptionButton.new();chooser.custom_minimum_size.x=134;row.add_child(chooser)
	for k in mains:
		chooser.add_item(str(host.profile.pets[k].name));chooser.set_item_metadata(chooser.item_count-1,k)
		if k==focus:chooser.select(chooser.item_count-1)
	chooser.item_selected.connect(func(i):focus=str(chooser.get_item_metadata(i));chosen=[];armed=false;note="";rebuild())
	portrait=Control.new();portrait.clip_contents=true;portrait.custom_minimum_size=Vector2(170,154);portrait.size_flags_vertical=Control.SIZE_EXPAND_FILL;lead.add_child(portrait)
	var base_tex=skin("MainPetPreviewBG")
	if base_tex!=null:
		var backdrop=TextureRect.new();backdrop.texture=base_tex;backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;portrait.add_child(backdrop);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		var stand=Control.new();portrait.add_child(stand);stand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stand.mouse_filter=Control.MOUSE_FILTER_IGNORE;stand.resized.connect(stand.queue_redraw)
		stand.draw.connect(func():
			var w=stand.size;var c=Vector2(w.x*.5,w.y*.75)
			for r in [1.0,.92,.72,.56]:
				var pts=PackedVector2Array()
				for j in 65:
					var a=TAU*j/64.;pts.append(c+Vector2(cos(a)*minf(116,w.x*.39)*r,sin(a)*23*r))
				stand.draw_polyline(pts,Color("#5687b2") if r==1. else Color("#508b9c"),2.,true))
	var pet:Dictionary=host.profile.get("pets",{}).get(focus,{})
	var a=appearance.get(str(pet.get("type_id","")),"")
	if a!="" and host.source!="":
		var avatar=Avatar.new();portrait.add_child(avatar)
		if avatar.configure(host.source,a):
			stage_art=avatar;avatar.set_height_px(148);avatar.set_facing(-1)
			var center=func():
				avatar.set_height_px(clampf(portrait.size.y*.65,16.,220.))
				avatar.position=Vector2(portrait.size.x*.5,portrait.size.y*.75)
			portrait.resized.connect(center);center.call()
		else:avatar.queue_free();txt(portrait,"本机缺少匹配的模型或待机动作",14,ROSE)
	else:txt(portrait,"尚无可验证的本机模型",14,ROSE)
	txt(lead,"%s　Lv.%s　★ %s"%[pet.get("name","未选"),pet.get("level","?"),pet.get("total_stars","?")],16,GOLD)
	txt(lead,"总星级见上　／　原版评分：未接入",13)
	var side=pad(panel(under),false,4)
	var base:Dictionary=host.growth.fusion_preview(host.profile,focus,[])
	var cap:int=clampi(int(base.get("slots",0)),0,16);txt(side,"副幻兽　 %d / %d"%[chosen.size(),cap],17,GOLD)
	var grid=GridContainer.new();grid.columns=2;side.add_child(grid)
	for i in maxi(4,cap):
		var filled=i<chosen.size();var key:String=str(chosen[i]) if filled else ""
		var t:String=str(host.profile.pets[key].name) if filled else ("未放入" if i<cap else "星级未解锁")
		var slot=act(grid,"%d  %s"%[i+1,t],func():if key in chosen:chosen.erase(key);armed=false;note="";rebuild())
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slot.custom_minimum_size=Vector2(117,37);slot.disabled=not filled
		if filled:slot.icon=face(key);slot.expand_icon=true
	txt(side,"本次幻化效果",16,GOLD)
	var r:Dictionary=host.growth.fusion_preview(host.profile,focus,chosen)
	if r.get("ok",false):
		txt(side,"生命 +%s　攻击 +%s　防御 +%s　敏捷 +%s"%[r.gains.get("hp",0),r.gains.get("atk",0),r.gains.get("def",0),r.gains.get("spd",0)],15,BLUE)
	else:txt(side,str(r.get("message","从下方选择副幻兽。")),14,ROSE)
	txt(side,"今日已用 %d 次　／　需草 %d（持有 %d）"%[int(r.get("daily_used",0)),int(r.get("grass_cost",0)),int(host.profile.get("fusion_grass",0))],13)
	var btn=act(side,"幻化",func():armed=true;note="";rebuild(),true);btn.disabled=not r.get("ok",false)
	if armed and r.get("ok",false):
		txt(side,"将消耗 "+str(chosen.size())+" 只副幻兽，主宠保留。",14,ROSE)
		confirmation=act(side,"确认消耗副宠并幻化",perform,true);act(side,"取消",func():armed=false;rebuild())
	if not note.is_empty():txt(col,note,15,BLUE)
	var tray=pad(panel(col),false,2);txt(tray,"幻兽栏　｜　点头像放入，再点已放入的格子可撤下",14,GOLD)
	var scroll=ScrollContainer.new();scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.custom_minimum_size.y=48;tray.add_child(scroll)
	var strip=pad(scroll,true,4)
	for key in auxiliaries:
		var k:String=str(key);var q=act(strip,"选择 "+str(host.profile.pets[k].name),func():
			if k in chosen:chosen.erase(k)
			elif chosen.size()<cap:chosen.append(k)
			else:note="副幻兽栏已满，先取下一只。"
			armed=false;rebuild())
		q.icon=face(k);q.expand_icon=true;q.custom_minimum_size.y=40;q.tooltip_text=str(host.profile.pets[k].name)+"  Lv."+str(host.profile.pets[k].level)
	if auxiliaries.is_empty():txt(strip,"未出阵的副幻兽为空。",15)
	var inv=pad(panel(col),true,5);txt(inv,"道具栏　　幻化草 ×"+str(int(host.profile.get("fusion_grass",0))),14)
	txt(inv,"吸收比例 %d%%　／　按正差计算为单机公式"%roundi(100. * float(host.book.values.fusion_rate)),13,BLUE)
func perform():
	if not armed:return
	armed=false;var result=host.growth.fuse(host.profile,focus,chosen)
	if result.get("ok",false):host.save()
	host.tell(str(result.message));host.pet_page()
func show_bag():
	host.equipment_page()
