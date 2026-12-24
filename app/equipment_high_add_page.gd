extends VBoxContainer
signal back_requested
const Art=preload("res://app/jewelry_shop_page.gd")
const Smith=preload("res://game/equipment_high_add_smith.gd")
const Source=preload("res://game/equipment_high_add_source.gd")
const State=preload("res://game/addition_state.gd")
var art=Art.new()
var system=Smith.new()
var onsite:=false
var profile={}
var persist_profile:=Callable()
var ids=[]
var donor_keys=[]
var main_id=""
var donor_id=""
var token=0
var main_pick:OptionButton
var donor_pick:OptionButton
var main_pic:TextureRect
var donor_pic:TextureRect
var result_pic:TextureRect
var main_label:Label
var donor_label:Label
var result_label:Label
var prayer:Label
var rate:Label
var cost_info:Label
var cooldown:Label
var hint:Label
var status:Label
var set_info:Label
var fuse_btn:Button
var clear_btn:Button
var confirm:Button
var cancel:Button
var diagnostics={}
func _exit_tree():
	if is_instance_valid(art):art.free()
func place(n:Control,x,y,w,h):n.position=Vector2(x,y);n.size=Vector2(w,h)
func native_pos(n:Control,k:String):
	var r=system.source.layout.get(k,Source.LAYOUT[k]);place(n,r[0],r[1],r[2],r[3])
func label(host:Control,s:String,x,y,w,h,sz:=14)->Label:
	var n=art.txt(host,s,sz,Color("#8d0000"));place(n,x,y,w,h);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return n
func icon(host:Control,k:String)->TextureRect:
	var t=TextureRect.new();host.add_child(t);native_pos(t,k);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE;return t
func setup(p:Dictionary,source:String,book):
	name="EquipmentHighAdd";profile=p;system.setup(source,book)
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);art.item_text=art._file(["ani","ItemMinIcon.Ani"],8388608,true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var row=HBoxContainer.new();add_child(row);art.txt(row,"灰熊神工 · 高级追加",23).size_flags_horizontal=SIZE_EXPAND_FILL
	art.action(row,"返回师傅" if onsite else "返回人物背包",func():system.cancel();back_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL
	var content=VBoxContainer.new();sc.add_child(content);content.size_flags_horizontal=SIZE_EXPAND_FILL
	art.txt(content,"主件保留，副件同类型、同阶且须无关键独立增强。",16)
	main_pick=OptionButton.new();content.add_child(main_pick);main_pick.item_selected.connect(pick.bind(false))
	donor_pick=OptionButton.new();content.add_child(donor_pick);donor_pick.item_selected.connect(pick.bind(true))
	var center=CenterContainer.new();content.add_child(center)
	# Original 385px panel plus actual purification controls y=408..482.
	var pane=Control.new();pane.custom_minimum_size=Vector2(490,492);center.add_child(pane)
	var k="ExAdd_MainBG";var tex=art._tex(art._frame0(art.art_text,k,"data/interface/"),true)
	if tex!=null:
		art.picture(pane,k,Vector2(490,385),"高级追加");diagnostics.skin=k
	else:
		var b=Panel.new();pane.add_child(b);b.size=Vector2(490,385)
		var skin=StyleBoxFlat.new();skin.bg_color=Color("#dc9d72");skin.border_color=Color("#9a4e38");skin.set_border_width_all(7);skin.set_corner_radius_all(10);b.add_theme_stylebox_override("panel",skin);diagnostics.skin="native_exadd_coordinates_fallback"
	label(pane,"高追加的装备合成",150,9,210,37,21)
	main_pic=icon(pane,"1875-5420");donor_pic=icon(pane,"1875-5421");result_pic=icon(pane,"1875-5422")
	label(pane,"祈祷神仙",34,58,145,30,16);label(pane,"主装备",233,38,90,25);label(pane,"副装备",382,38,90,25);label(pane,"预览",324,158,72,24)
	main_label=label(pane,"",212,165,134,20,14);donor_label=label(pane,"",360,165,130,20,14)
	result_label=label(pane,"",290,280,188,22,13)
	var npc=label(pane,"原神仙模型位",32,111,152,58,15)
	prayer=label(pane,"",20,180,171,92,14);rate=label(pane,"",35,288,200,46,15)
	cost_info=label(pane,"",315,307,165,39,14)
	hint=label(pane,"",16,329,175,55,12)
	fuse_btn=art.action(pane,"合成",request.bind("fuse"));native_pos(fuse_btn,"1875-5424")
	cooldown=label(pane,"",20,398,453,45,15)
	clear_btn=art.action(pane,"清除净化",request.bind("clear"));native_pos(clear_btn,"1875-5423")
	var check=art.action(pane,"刷新净化时间",refresh);place(check,270,455,150,27)
	status=art.txt(content,"",15);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var buttons=HBoxContainer.new();content.add_child(buttons)
	confirm=art.action(buttons,"确认",accept);cancel=art.action(buttons,"取消确认",func():system.cancel();token=0;status.text="未确认；双装备与银两原样。";refresh())
	set_info=art.txt(content,"",16);set_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	art.txt(content,"原数据库现有限制+14（普通补天石+12）；原套装+13御风和+14镇海逐件叠加。基础成功率、等待秒、银费折算为本机配置，原祈祷增量照实。副件成功时才消耗。样本未核原神仙模型，保留原名/编号，不借其他模型。",13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	refresh()
func pick(i:int,donor:bool):
	if donor:donor_id=donor_keys[i] if i>=0 and i<donor_keys.size() else ""
	else:main_id=ids[i] if i>=0 and i<ids.size() else ""
	system.cancel();token=0;refresh()
func stats_text(a:Array)->String:
	return "生命%d 法力%d 攻击%d 防御%d 敏捷%d"%[a[0],a[1],a[2],a[3],a[4]] if a.size()==5 else ""
func refresh():
	main_pick.clear();donor_pick.clear();ids=[""];main_pick.add_item("选择原已+12/13/14主装备");donor_pick.add_item("选择同类型同阶实际副装备")
	for id in profile.get("inventory",{}):
		var item=system.item(id);var a=State.record(profile,id)
		if item.is_empty() or int(a.get("rank",0))<12:continue
		var t="%s #%d +%d%s"%[item.name,a.uid,a.rank," · 绑定" if a.has("binding") else ""]
		ids.append(id);main_pick.add_item(t);donor_pick.add_item(t)
	donor_keys=ids.duplicate()
	var side=preload("res://game/paired_reserve.gd").inspect(profile)
	for k in side.get("pieces",{}):
		var v=side.pieces[k]
		if not v.has("mark") or int(v.mark.rank)<12:continue
		var rec=system.item(v.id)
		if rec.is_empty():continue
		donor_keys.append("stored:"+k)
		donor_pick.add_item("独立格 · %s #%s +%d%s"%[rec.name,k,int(v.mark.rank)," · 须先卸下" if k in side.slots.values() else ""])
	main_pick.select(maxi(0,ids.find(main_id)));donor_pick.select(maxi(0,donor_keys.find(donor_id)))
	var selected=system.donor_info(profile,donor_id) if donor_id!="" else {}
	main_pic.texture=art.icon(main_id) if main_id!="" else null;donor_pic.texture=art.icon(selected.id) if not selected.is_empty() else null;result_pic.texture=main_pic.texture
	var a=State.record(profile,main_id);var b=selected.get("mark",{})
	var rank=int(a.get("rank",0));var raw=a.get("advanced_add",{});var n=int(raw.get("failures",0))
	var bond=system.source.bond(rank,n)
	prayer.text="当前祈祷：%s\n原模型号%d，脚本%d\n原额外+%d%%"%( [bond.name,bond.model,bond.script,bond.bonus_percent] ) if not bond.is_empty() else "请选择原高级主装备"
	main_label.text="+%d%s"%[rank," · 缺原图" if main_pic.texture==null and main_id!="" else ""]
	donor_label.text="+%d%s"%[b.get("rank",0)," · 缺原图" if donor_pic.texture==null and donor_id!="" else ""]
	var q=system.preview(profile,"fuse",main_id,donor_id);var cl=system.preview(profile,"clear",main_id)
	result_label.text="+%d（仅成功）"%int(rank+1) if q.ok else "无可执行合成"
	rate.text="本机概率 %.2f%%"%float(q.chance_bp/100.) if q.ok else "原规则未满足"
	cost_info.text="本机尝试 %d银\n原登记%d灵石"%[q.fee,q.raw_bond.original_spirit_fee] if q.ok else "本机余额%d银"%profile.get("gold",0)
	hint.text="失败留两件；副件只在成功时消耗。" if q.ok else q.message
	var until=int(raw.get("until",0))
	cooldown.text="净化截止："+Time.get_datetime_string_from_unix_time(until,true)+" UTC" if until>Smith.now() else "可自然等待净化；保留已得祈祷%d次。"%n
	clear_btn.disabled=not cl.ok or token!=0;fuse_btn.disabled=not q.ok or token!=0;confirm.visible=token>0;cancel.visible=token>0
	var fx=Smith.active_set(profile,system.book) if system.book!=null else {};var lines=PackedStringArray()
	for r in fx.get("sets",{}).values():lines.append("%s套装 %d/10：%s（原战力%d仅记录）"%[r.name,r.count,stats_text(r.stats),r.battle_power])
	set_info.text="真实已穿套装：\n"+"\n".join(lines) if not lines.is_empty() else "当前实际穿戴未激活高级追加套装。"
func request(op:String):
	var q=system.quote(profile,op,main_id,donor_id if op=="fuse" else "");token=int(q.get("token",0));status.text=q.message;refresh()
func accept():
	var q=system.commit(profile,token,persist_profile);token=0;status.text=q.message;refresh()
