extends VBoxContainer
## Standalone offline tour. No access to a save object, economy, combat host or writable directory.
signal back_requested
const Catalog=preload("res://world/map_library.gd")
const World=preload("res://world/kx_world.gd")
var catalog=Catalog.new()
var check
var viewer
var selected:=""
var _all:=[]
var _page:=0
const PAGE_SIZE:=45
var search:LineEdit
var present:CheckButton
var listing:ItemList
var title_l:Label
var meta:Label
var domains:RichTextLabel
var note:RichTextLabel
var line:Label
var nav:Label
var prev:Button
var next:Button
var verify:Button
var preview:Button
var preview_box:AcceptDialog
var preview_select:OptionButton
var preview_image:TextureRect
var preview_text:Label
var enter:Button
var progress:ProgressBar
var work:HBoxContainer
var stage:Control
var bar:HBoxContainer
var return_list:Button
var _seen:Dictionary={}
var _line_time:=0.0
func _label(t:String,s:int=15)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",s);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func _btn(t:String,f:Callable)->Button:
	var b=Button.new();b.text=t;b.pressed.connect(f);return b
func _panel(c:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=c;s.border_color=Color("b88e57");s.set_border_width_all(1);s.set_corner_radius_all(6)
	s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=9;s.content_margin_bottom=9;return s
func _rich(h:int)->RichTextLabel:
	var r=RichTextLabel.new();r.custom_minimum_size.y=h;r.bbcode_enabled=false;r.selection_enabled=true;r.scroll_active=true;r.add_theme_font_size_override("normal_font_size",15);return r
func setup(resource_root:String,supplement:String="")->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL;add_theme_constant_override("separation",6)
	bar=HBoxContainer.new();add_child(bar)
	var back=_btn("← 返回资源台",func():back_requested.emit());back.name="BackToHome";bar.add_child(back)
	return_list=_btn("返回地图目录",_close_view);return_list.name="TourBack";return_list.hide();bar.add_child(return_list)
	var heading=_label("山河图鉴  /  本机原图游览",22);heading.name="TourHeading";heading.autowrap_mode=TextServer.AUTOWRAP_OFF;heading.add_theme_color_override("font_color",Color("f2d5a0"));bar.add_child(heading)
	line=_label("",14);line.autowrap_mode=TextServer.AUTOWRAP_OFF;line.clip_text=true;line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;line.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;bar.add_child(line)
	work=HBoxContainer.new();work.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(work)
	var panel=PanelContainer.new();panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;panel.add_theme_stylebox_override("panel",_panel(Color("252e32")));work.add_child(panel)
	var detail=VBoxContainer.new();panel.add_child(detail)
	title_l=_label("未选择地图",24);title_l.add_theme_color_override("font_color",Color("f3d59e"));detail.add_child(title_l)
	meta=_label("",14);detail.add_child(meta)
	domains=_rich(58);domains.size_flags_vertical=Control.SIZE_EXPAND_FILL;detail.add_child(domains)
	detail.add_child(HSeparator.new())
	note=_rich(84);note.size_flags_vertical=Control.SIZE_EXPAND_FILL;detail.add_child(note)
	progress=ProgressBar.new();progress.hide();detail.add_child(progress)
	var buttons=HBoxContainer.new();detail.add_child(buttons)
	verify=_btn("核验这张原图",_start_check);verify.name="TourVerify";buttons.add_child(verify)
	enter=_btn("进入游览",_enter);enter.name="TourEnter";enter.disabled=true;buttons.add_child(enter)
	preview=_btn("看原小地图",_open_preview);preview.name="TourOriginalMinimap";preview.tooltip_text="查看原图域明确指定的图；不载入地表，不写存档。";buttons.add_child(preview)
	preview_box=AcceptDialog.new();preview_box.name="OriginalMinimapDialog";preview_box.title="原小地图 · 只看";preview_box.exclusive=true;add_child(preview_box)
	var pv=VBoxContainer.new();pv.name="ImageAndSource";preview_box.add_child(pv)
	preview_select=OptionButton.new();pv.add_child(preview_select);preview_select.item_selected.connect(_preview_variant)
	preview_image=TextureRect.new();preview_image.custom_minimum_size=Vector2(240,136);preview_image.size_flags_vertical=Control.SIZE_EXPAND_FILL;preview_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;preview_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pv.add_child(preview_image)
	preview_text=_label("",14);preview_text.autowrap_mode=TextServer.AUTOWRAP_OFF;preview_text.clip_text=true;preview_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;pv.add_child(preview_text)
	var disclaimer=_label("游览是单机工具，不是原版传送：可走、可缩放，不触发敌人、训练、任务或奖励，也不写存档。",13);detail.add_child(disclaimer)
	var right=PanelContainer.new();right.custom_minimum_size.x=245;right.add_theme_stylebox_override("panel",_panel(Color("412d24")));work.add_child(right)
	var side=VBoxContainer.new();right.add_child(side)
	var caption=_label("地方与路线",17);caption.add_theme_color_override("font_color",Color("f3d59e"));side.add_child(caption)
	search=LineEdit.new();search.name="TourSearch";search.placeholder_text="地名、物理文件名或逻辑 ID";side.add_child(search);search.text_changed.connect(func(_s):_filter())
	present=CheckButton.new();present.name="TourFilesOnly";present.text="只看本机有地图文件的";present.button_pressed=true;side.add_child(present);present.toggled.connect(func(_b):_filter())
	listing=ItemList.new();listing.name="TourMaps";listing.custom_minimum_size.y=94;listing.size_flags_vertical=Control.SIZE_EXPAND_FILL;side.add_child(listing);listing.item_selected.connect(func(i):_choose(str(listing.get_item_metadata(i))))
	var pages=HBoxContainer.new();side.add_child(pages);prev=_btn("上一页",func():_page-=1;_fill());pages.add_child(prev);nav=_label("",13);nav.autowrap_mode=TextServer.AUTOWRAP_OFF;nav.size_flags_horizontal=Control.SIZE_EXPAND_FILL;nav.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pages.add_child(nav);next=_btn("下一页",func():_page+=1;_fill());pages.add_child(next)
	stage=Control.new();stage.name="TourStage";stage.size_flags_vertical=Control.SIZE_EXPAND_FILL;stage.hide();add_child(stage)
	catalog.build(resource_root,supplement);_filter()
# From the local home hint: select the exact physical row without verifying a different map.
func focus_physical_map(id:String)->void:
	var ix=_all.find(id)
	if ix<0:return
	_page=floori(float(ix)/PAGE_SIZE);_fill()
	var at=ix%PAGE_SIZE;listing.select(at);listing.ensure_current_is_visible();_choose(id)
func _filter()->void:
	_all=catalog.matches(search.text,present.button_pressed);_page=0;_fill()
func _fill()->void:
	listing.clear();var np=maxi(1,ceili(float(_all.size())/PAGE_SIZE));_page=clampi(_page,0,np-1)
	nav.text="%d / %d"%[_page+1,np];prev.disabled=(_page==0);next.disabled=(_page+1>=np)
	for i in range(_page*PAGE_SIZE,mini((_page+1)*PAGE_SIZE,_all.size())):
		var id=str(_all[i]);var row:Dictionary=catalog.rows[id];var label_=id
		for d in row.domains:
			if str(d.name)!="":label_=str(d.name);break
		var tag="待核" if row.present else "缺图";if _seen.has(id):tag=_seen[id]
		var ix=listing.add_item("%s　%s"%[tag,label_]);listing.set_item_metadata(ix,id);listing.set_item_tooltip(ix,row.file)
	line.text="物理地图 %d　有文件 %d　逻辑域 %d　匹配 %d"%[catalog.rows.size(),catalog.present_count,catalog.logical_count,_all.size()]
	if listing.item_count>0:listing.select(0);_choose(str(listing.get_item_metadata(0)))
	else:_choose("")
func _choose(id:String)->void:
	selected=id;preview.disabled=not catalog.rows.has(id) or catalog.rows[id].domains.is_empty();check=null;progress.hide();enter.disabled=true;verify.disabled=true;domains.text="";meta.text=""
	if not catalog.rows.has(id):
		title_l.text="未找到地图"
		note.text="勾选「只看本机有地图文件的」时只列实体原图。取消勾选可查只有原表记录的场景。"
		if not catalog.warnings.is_empty():note.text+="\n"+"；".join(catalog.warnings)
		return
	var row:Dictionary=catalog.rows[id];var names=[];var refs=[]
	for d in row.domains:
		var n=str(d.name);if n!="" and n not in names:names.append(n)
		refs.append(str(d.id)+" "+(n if n!="" else "（名称未提供）"))
	title_l.text=names[0] if names.size()>0 else id
	meta.text="实体文件  %s    /    逻辑域 %d 个"%[row.file,row.domains.size()]
	domains.text="原表对应："+"、".join(refs) if refs.size()>0 else "实体文件存在，但未找到可核对的原地图编号和中文名。不猜归属。"
	if not row.present:note.text="缺 "+row.file+"。只有表、图块索引或缩略图不能游览；放好本机原文件后，从资源台重新打开。"
	else:verify.disabled=false;note.text="有地图文件。点「核验」只检查这张图的格网、图块索引和图片，再决定能否进入。"
func _open_preview()->void:
	if not catalog.rows.has(selected):return
	var binder=catalog.reader.memo_minimap
	preview_select.clear();var variants:Dictionary={}
	# A map can back many instances. Group only identical declared frames, show a representative original logical ID.
	for d in catalog.rows[selected].domains:
		var id=str(d.id);var b:Dictionary=binder.binding(catalog.reader,selected,id);var ref=str(b.get("relative",""))
		var key=str(b.state)+"|"+ref
		if not variants.has(key):variants[key]={"id":id,"n":0,"title":str(d.name),"rel":ref}
		variants[key].n+=1
	for v in variants.values():
		var caption="%s · 图域 %s"%[v.title,v.id]
		if int(v.n)>1:caption+=" 等 %d 域"%int(v.n)
		preview_select.add_item(caption);preview_select.set_item_metadata(preview_select.item_count-1,str(v.id))
	if preview_select.item_count>0:preview_select.select(0);_preview_variant(0)
	else:preview_image.texture=null;preview_text.text="没有可核对的原图域。"
	var vs=get_viewport_rect().size;preview_box.popup_centered(Vector2i(minf(vs.x*.8,630),minf(vs.y*.76,430)))
func _preview_variant(at:int)->void:
	preview_image.texture=null
	if at<0 or at>=preview_select.item_count:return
	var id=str(preview_select.get_item_metadata(at));var b:Dictionary=catalog.reader.memo_minimap.binding(catalog.reader,selected,id)
	if b.path!="":preview_image.texture=catalog.reader.texture(str(b.path))
	var rel=str(b.get("relative",""))
	if preview_image.texture!=null:
		var dim=preview_image.texture.get_size();preview_text.text="%s · %d×%d；原图只读，不代替可走地表。"%[rel,int(dim.x),int(dim.y)]
	else:preview_text.text="未取得可用原小地图。"+(("%s · "%rel) if rel!="" else "")+"不拿同名图片顶替；游览另需原地表。"
func _start_check()->void:
	if selected=="" or not catalog.rows[selected].present:return
	check=catalog.begin_check(selected);verify.disabled=true;enter.disabled=true
	if check.phase=="checking":
		progress.value=0;progress.max_value=check.files.size();progress.show()
		note.text="正在逐张解码原地表 · %d 个不同图块；可换图取消。"%check.files.size()
	else:_checked()
func _process(_delta:float)->void:
	if is_instance_valid(viewer):
		_line_time-=_delta
		if _line_time>0:return
		_line_time=0.15
		var s:Dictionary=viewer.state();line.text="游览 · %s　脚格(%d,%d)　可达%d格"%[selected,s.cell[0],s.cell[1],s.reachable];return
	if check==null or check.phase!="checking":return
	check.step();progress.value=check.decoded
	if check.phase!="checking":_checked()
func _checked()->void:
	progress.hide();verify.disabled=false;enter.disabled=check.phase!="ready"
	if enter.disabled:note.text=check.why;_seen[selected]="缺件"
	else:
		var s:Dictionary=check.summary
		note.text="地表完整：%d/%d 次图块引用，%d 张不同图片均实际解码。\n格网 %d×%d；原表标为可走 %d 格，入图后显示当前连通区。%s。摆件与原版完整事件不在地表通过的范围内。"%[check.present,check.total,check.decoded,s.cells[0],s.cells[1],s.walkable,check.optional];_seen[selected]="已核"
	var ids=listing.get_selected_items()
	if not ids.is_empty():
		var ix=int(ids[0]);var txt=listing.get_item_text(ix).split("　",true,1);listing.set_item_text(ix,str(_seen[selected])+"　"+(txt[-1] if not txt.is_empty() else selected))
func _enter()->void:
	if check==null or check.phase!="ready" or check.id!=selected or enter.disabled:return
	viewer=World.new();viewer.name="TourWorld";stage.add_child(viewer);viewer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not viewer.install_tour(check):
		stage.remove_child(viewer);viewer.free();viewer=null;enter.disabled=true;note.text="本机文件核验后有变，未进入；请重新核验这张图。";return
	viewer.set_fullscreen_hud(false);work.hide();stage.show();return_list.show();viewer.grab_focus()
func _close_view()->void:
	if is_instance_valid(viewer):stage.remove_child(viewer);viewer.free()
	viewer=null;stage.hide();work.show();return_list.hide()
	line.text="只读游览已结束 · 本地游戏进度未改变"
