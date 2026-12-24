extends Control
## Optional guidance for the real local character, not a second progression or reward system.
const Interaction=preload("res://app/interaction_policy.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Role=preload("res://game/role_creation.gd")
const FirstPet=preload("res://game/first_pet_path.gd")
const Field=preload("res://game/field_taming.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
var app
var world
var journal
var p:Dictionary
var src:String
var slot:String
var toggle:Button
var win:Window
var confirm_box:ConfirmationDialog
var source_note:Label
var fight_note:Label
var tame_note:Label
var chapter_note:Label
var chapter:Button
var go:Button
var fight:Button
var tame:Button
var cages:Button
var say:Label
var proof
var proof_key:String=""
var pending:Dictionary={}
var clock=0.
var pet_path
var natural=false
var first_pet_note:Label
var wild_note:Label
var egg_note:Label
var wild_route:Button
var egg_route:Button
var first_individual={}
var current_wild={}

func _label(par:Control,title:String,px:int,color:Color)->Label:
	var l=Label.new();l.text=title;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",color);par.add_child(l);return l
func _button(par:Control,title:String,id:String,cb:Callable)->Button:
	var b=Button.new();b.text=title;b.name=id;b.focus_mode=Control.FOCUS_NONE;b.pressed.connect(cb);par.add_child(b)
	for it in [["normal","#40332d","#94764d"],["hover","#574236","#cdab77"],["pressed","#735540","#e4c58b"],["disabled","#2c2724","#554b40"]]:
		var skin=StyleBoxFlat.new();skin.bg_color=Color(it[1]);skin.border_color=Color(it[2]);skin.set_border_width_all(1);skin.set_corner_radius_all(5)
		for side in [SIDE_LEFT,SIDE_RIGHT]:skin.set_content_margin(side,8)
		skin.set_content_margin(SIDE_TOP,4);skin.set_content_margin(SIDE_BOTTOM,4);b.add_theme_stylebox_override(it[0],skin)
	b.add_theme_color_override("font_color",Color("#f5e6cd"));b.add_theme_color_override("font_disabled_color",Color("#a49a8a"));return b
func setup(a,w,j)->void:
	name="ArrivalGuide";mouse_filter=MOUSE_FILTER_IGNORE;app=a;world=w;journal=j;src=a.source;p=a.profile;slot=a.SLOT
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	natural=FirstPet.is_adventure(p)
	if not _valid():hide();set_process(false);return
	toggle=_button(self,"◇ 本机首程","OpenArrivalGuide",open)
	toggle.tooltip_text="看本机可以玩的第一步；不自动转图，不影响存档。"
	toggle.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT);toggle.offset_left=-196;toggle.offset_right=-10;toggle.offset_top=267;toggle.offset_bottom=299
	win=Window.new();win.title="本机首程 · 单机指引";win.name="ArrivalWindow";win.visible=false;win.transient=true;win.exclusive=true;add_child(win);win.close_requested.connect(close)
	var bg=ColorRect.new();bg.color=Color("#28241e");win.add_child(bg);bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scroll=ScrollContainer.new();bg.add_child(scroll);scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var m=MarginContainer.new();scroll.add_child(m);m.size_flags_horizontal=SIZE_EXPAND_FILL
	for side in ["left","right","top","bottom"]:m.add_theme_constant_override("margin_"+side,14)
	var box=VBoxContainer.new();box.add_theme_constant_override("separation",6);m.add_child(box)
	_label(box,"原作接引 ｜ 仙隐城",20,Color("#ffe5aa"));source_note=_label(box,"",14,Color("#efdfc5"))
	go=_button(box,"前往原作新手接引点","ApproachOriginal",request_city)
	box.add_child(HSeparator.new());_label(box,"在现有地图上开始",20,Color("#ace4c3"))
	fight_note=_label(box,"",14,Color("#efdfc5"));fight=_button(box,"步行至试炼并开战","ApproachFirstBattle",to_battle)
	tame_note=_label(box,"",14,Color("#efdfc5"));tame=_button(box,"步行至竹林驯宠处","ApproachFieldTaming",to_animal)
	cages=_button(box,"查看牢笼，手动放出","OpenFirstCage",to_cage)
	if natural:
		box.add_child(HSeparator.new());_label(box,"自己取得可见幻兽",20,Color("#ace4c3"))
		first_pet_note=_label(box,"",14,Color("#efdfc5"));box.move_child(cages,box.get_child_count()-1)
		wild_note=_label(box,"",14,Color("#efdfc5"));wild_route=_button(box,"查看可捕地图","FirstWildRoute",to_wild)
		egg_note=_label(box,"",14,Color("#efdfc5"));egg_route=_button(box,"查看孵化所","FirstEggRoute",to_egg)
	box.add_child(HSeparator.new());_label(box,"③ 单机·竹境试炼",20,Color("#ffe5aa"))
	chapter_note=_label(box,"",14,Color("#efdfc5"));chapter=_button(box,"查看竹境试炼手记","OpenChapterJournal",to_chapter)
	say=_label(box,"没有任务强制顺序。可随时收起，继续自由探索。",14,Color("#a8c8cc"))
	_button(box,"收起指引，继续探索","CloseArrivalGuide",close)
	confirm_box=ConfirmationDialog.new();confirm_box.title="要前往仙隐城吗？";confirm_box.get_ok_button().text="确认前往并步行";confirm_box.get_cancel_button().text="留在这里";win.add_child(confirm_box);confirm_box.confirmed.connect(travel);confirm_box.canceled.connect(func():pending={})
	world.map_changed.connect(func(_id):pending={};if is_instance_valid(confirm_box):confirm_box.hide())
func _valid()->bool:
	return is_instance_valid(app) and is_instance_valid(world) and not world.is_queued_for_deletion() and app.world_view==world and app.screen=="world" and not app.training and not app.block_save and src==app.source and slot==app.SLOT and is_same(app.profile,p) and not Role.get_role(p).is_empty() and world.state().get("external",false) and not world.state().get("tour",false)
func open()->void:
	if not _valid():return
	win.popup_centered(Vector2i(mini(586,int(size.x)-24),mini(445,int(size.y)-26)))
	var a=journal.newplayer
	if not a.loaded and not a.scanning:a.rescan()
	if natural:
		pet_path=FirstPet.new();pet_path.prepare(src,p,app.growth.initials,app.field_catalog,app.book.egg_catalog)
		first_individual=pet_path.earned(p)
		if app.field_catalog==null and pet_path.field_ready:
			app.field_catalog=pet_path.field_catalog
	refresh()
func close()->void:
	pending={}
	if is_instance_valid(confirm_box):confirm_box.hide()
	if is_instance_valid(win):win.hide()
func _process(dt:float)->void:
	if not is_instance_valid(win):return
	clock+=dt
	if not win.visible:return
	if not _valid():close();return
	if proof!=null and proof.phase=="checking":proof.step(4,3200)
	if clock>=.25:clock=0.;refresh()
func _city()->Dictionary:
	var a=journal.newplayer
	if not a.loaded:return {"why":"正在从本机任务、地点和地图文件核对。"}
	var r:Dictionary=a.data.records.get("3752",{})
	if r.is_empty():return {"why":"本机缺少可识别的新手原任务3752。"}
	if r.read_only:return {"why":str(r.why)}
	if a.flow.phase(p,r)!=0:return {"why":"已经当面走访或本机记录已变。可从任务册查看，不再重复引导。"}
	var n:Dictionary=r.end
	if not app.journey.can_enter(r.physical):return {"why":"人物暂时不能前往该地图。"}
	var stamp=str(r.stamp)
	if proof==null or proof_key!=stamp:
		proof_key=stamp;proof=Terrain.new();proof.begin(world._s,r.physical)
	if proof.phase!="ready":return {"why":str(proof.why) if proof.phase=="failed" else "正在逐块实解仙隐城地表 %d/%d。"%[proof.decoded,proof.files.size()]}
	var now:Dictionary=world.state()
	if now.map==r.physical:
		if now.known_travel_domain not in ["",n.map]:return {"why":"当前是共用地形的另一个逻辑图域，不用同一张图冒充NPC地点。"}
		if not world.is_reachable_cell(Vector2i(n.cell[0],n.cell[1])):return {"why":"当前所在连通区走不到接引人。"}
	elif not a.data.source._linked(r.physical,[proof.start.x,proof.start.y],n.cell):return {"why":"原图已找到，但进入点与接引人的脚格不相通。"}
	return {"why":"","row":r}
func _field():
	return world.get_node_or_null("FieldTamingMarker") if is_instance_valid(world) else null
func _captured()->String:
	var result=p.get(Field.Key)
	if not result is Dictionary or result.get("v")!=1 or result.get("event")!=Field.Event:return ""
	var id=str(result.get("pet_id",""))
	if not id.begins_with("captured_"):return ""
	var pet=p.get("pets",{}).get(id,{})
	if not pet is Dictionary or pet.is_empty():pet=p.get("capture",{}).get("cages",{}).get(id,{}).get("pet",{})
	if not pet is Dictionary or pet.get("type_id")!="200110" or pet.get("birth6",{}).get("acquired",{}).get("route")!=Field.Kind:return ""
	return id
func _at_field()->bool:
	var f=_field()
	return f!=null and f.formal and f.cfg_done and f.logic.source_ready and f.logic.eligible(p) and f.logic.map_ok(world.state()) and world.is_reachable_cell(Field.Cell) and world.is_reachable_cell(Field.Animal) and is_instance_valid(f.actor) and not f.actor.is_queued_for_deletion()
func refresh()->void:
	if not _valid() or not win.visible:return
	_refresh_chapter()
	var city=_city();go.disabled=not city.has("row")
	if go.disabled:source_note.text=city.why
	else:
		var r:Dictionary=city.row
		source_note.text="原任务 %s · %s（%d,%d）。地表已实解且位置可走。仅支持当面走访；不写原服进度、不发原奖。"%[r.id,r.end.name,r.end.cell[0],r.end.cell[1]]
	var st:Dictionary=world.state()
	fight.disabled=not st.encounter_available or st.engaged or int(st.steps_left)!=0
	if int(p.get("wins",0))>0:fight_note.text="✓ 已有正式胜场；再战仍按普通战的原有结算。";fight.text="再次步行至普通试炼"
	else:fight_note.text="① 首战：走到绿色试炼点开战，胜利按现有规则结算。";fight.text="步行至试炼并开战"
	if not st.encounter_available:fight_note.text+=" 当前地图没有单机试炼点。"
	var id=_captured();var caged=id!="" and p.get("capture",{}).get("cages",{}).has(id)
	cages.disabled=not caged;tame.disabled=not _at_field() or st.engaged or int(st.steps_left)!=0
	if caged:tame_note.text="② 火云老道已入牢笼。选择个体并手动放出，不重新生成。"
	elif id!="":tame_note.text="✓ 火云老道已从牢笼放出，可在幻兽队伍中查看。"
	elif st.map!="bamboo":tame_note.text="② 驯宠在竹林（25,22）；此处不能捕捉，也不会替你切图。"
	elif not tame.disabled:tame_note.text="② 竹林（25,22）：到格后点火云老道，按需安抚并捕捉。这是单机布点，不是原服刷新点。"
	else:
		var f=_field()
		var why=str(f.logic.reason) if f!=null else ""
		tame_note.text="② 竹林驯宠尚不可用。"+(why if why!="" else "需停步、原个体及动作可用，并且本档符合条件。")
	if natural:_refresh_first_pet(st)
func request_city()->void:
	if not _valid() or not win.visible:return
	var q=_city();var st:Dictionary=world.state()
	if not q.has("row") or st.engaged or int(st.steps_left)!=0:return
	pending={"map":st.map,"cell":st.cell.duplicate(),"stamp":q.row.stamp,"domain":st.get("known_travel_domain",""),"profile":p.duplicate(true)}
	var review=Interaction.review("none",0,["ordinary_transfer"])
	if review.confirm:
		confirm_box.dialog_text="将从当前场景前往仙隐城，再步行到实际接引点。此行是单机导航，不是原服传送，也不会代为对话或领取奖励。 "+review.reason
		confirm_box.popup_centered(Vector2i(430,165))
	else:travel()
func travel()->void:
	var token=pending;pending={}
	if token.is_empty() or not _valid() or not win.visible:return
	var q=_city();var st:Dictionary=world.state()
	if not q.has("row") or q.row.stamp!=token.stamp or st.map!=token.map or st.cell!=token.cell or st.get("known_travel_domain","")!=token.domain or not Compare.same_data(p,token.profile) or st.engaged or int(st.steps_left)!=0:return
	var a=journal.newplayer;var r:Dictionary=q.row
	if not proof.unchanged() or not a.data.fresh(r):
		say.text="原文件已变，未移动。重新打开本机首程后核对。";proof=null;a.rescan();return
	var prior:Dictionary=world.save_state()
	if st.map!=r.physical and not app.select_world_map(r.physical):
		say.text="目标原地表没有通过实际地图校验，没有切图。";return
	close();a.selected="3752";a.open_guide();a.mode.button_pressed=true;a.render();a.walk()
	if a.route_pending:
		close();world.notice.emit("已开始步行。到接引人身边按 F，再选择是否记录本次走访。");return
	a.page.hide()
	if st.map!=r.physical and app.select_world_map(st.map):world.restore_state(prior);app.capture_world()
	open();say.text="未能绑定实际NPC路径。没有记录任务、没有发放奖励。"
func to_battle()->void:
	if not _valid() or not win.visible:return
	var st:Dictionary=world.state()
	if st.engaged or int(st.steps_left)!=0 or not world.has_local_encounter():return
	close();world.approach_encounter()
func to_animal()->void:
	if not _valid() or not win.visible or not _at_field():return
	var st:Dictionary=world.state()
	if st.engaged or int(st.steps_left)!=0:return
	close();world.move_to_cell(Field.Cell)
	world.notice.emit("到竹林（25,22）后亲自点火云老道。步行不等于捕捉。")
func to_cage()->void:
	if not _valid() or not win.visible:return
	if natural:
		if pet_path==null:return
		first_individual=pet_path.earned(p);_refresh_first_pet(world.state())
		if first_individual.is_empty() or cages.disabled:return
		var target=first_individual.key;var tab=1 if first_individual.state=="cage" else 2
		close();app.capture_page(tab,target);return
	var id=_captured()
	if id=="" or not p.get("capture",{}).get("cages",{}).has(id):return
	close();app.capture_page(1)

# Actual journal owns its receipt/progress and its freshly validated configuration.
# Reading this hint never starts combat, opens a save transaction, or sends the player anywhere.
func _chapter_board():
	if not is_instance_valid(world):return null
	return world.get_node_or_null("BambooTrialJournal")
func _refresh_chapter()->void:
	var board=_chapter_board()
	chapter.disabled=true
	if board==null or not board.has_method("guide_state") or not board.has_method("open"):
		chapter_note.text="此处没有可用的竹境试炼手记。";return
	var q:Dictionary=board.guide_state()
	if not q.get("ok",false):chapter_note.text=str(q.get("message","试炼资料暂不可用。"));return
	if not q.has("stage") or not q.has("wins") or not q.has("min_wins") or not q.has("eligible"):
		chapter_note.text="试炼手记未返回完整进度。";return
	var st:Dictionary=world.state()
	chapter.disabled=st.get("engaged",false) or int(st.get("steps_left",0))!=0
	var stage=int(q.stage)
	match stage:
		0:
			if q.eligible:chapter_note.text="可挑战前阵。打开手记查看目标，走到竹林指定地点才会开战。"
			else:chapter_note.text="先赢普通斗法：%d/%d 场。可趁这几场学本门法术、挑装备，再来打前阵。"%[int(q.wins),int(q.min_wins)]
		1:chapter_note.text="前阵已过，下一站是树妖。现在可以换宠、整备，回来接着打。"
		2:chapter_note.text="✓ 已通关，两段试炼均有记录。可回看手记，首通奖励不再发放。"
		_:chapter.disabled=true;chapter_note.text="试炼进度不识别，不按首通重置。";return
	if stage<2 and st.get("map","")!="bamboo":chapter_note.text+=" 试炼在竹林；看手记不会替你切图。"
func to_chapter()->void:
	if not _valid() or not win.visible:return
	_refresh_chapter()
	if chapter.disabled:return
	var board=_chapter_board()
	close();board.open()

func _refresh_first_pet(st:Dictionary)->void:
	if pet_path==null:return
	var starter_note="本门原生宠：已核原模型和必需动作。" if pet_path.native_body else ("本门原生宠缺完整原模型；战斗暂用已核头像，不用别宠替代。" if pet_path.native_face else "本门原生宠的原身体／头像尚待核对。")
	cages.disabled=first_individual.is_empty()
	if first_individual.is_empty():
		first_pet_note.text=starter_note+" 自己捕捉或孵化一只具有原模型的幻兽。"
		cages.text="获得后可查看牢笼／出征"
	else:
		var r=first_individual;var text=str(r.name)+" · "+str(r.route)
		match r.state:
			"cage":first_pet_note.text=text+"｜已保存入笼，未占出征位。";cages.text="定位牢笼 · 手动放出"
			"reserve":
				first_pet_note.text=text+"｜已放出，当前储备。"+str(r.preview.get("message","检查原出征条件。"))
				cages.text="定位该宠 · 出征"
			"deployed":first_pet_note.text=text+"｜已编入出征位，尚无已结算实战记录。去普通斗法验证。";cages.text="查看该宠出征"
			"entered":first_pet_note.text=text+"｜已记实际出阵，经验累计 +"+str(r.earned)+"。";cages.text="查看该宠出征"
		first_pet_note.text+=" "+starter_note
	if st.map!="bamboo":tame_note.text="另有竹林(25,22)安抚路线（本机布点）；请选择竹林再查看。普通战捕捉资格见下方。"
	current_wild=pet_path.capture_route(p,world.list_maps(),Callable(app.journey,"can_enter"),str(st.map))
	wild_route.disabled=not current_wild.ok or st.engaged or int(st.steps_left)!=0
	if current_wild.ok:
		var q=current_wild
		wild_note.text="%s · 普通斗法许可：%s（本机固定编队）。主人红箭头回合点捕捉（或Alt+G），选择亮圈目标；失败只占回合，不扣钱。满血基础%s%%，受伤至多再加%s个百分点（本机规则；以战场实时概率为准）。"%[q.name," / ".join(q.names),str(q.base_bp/100.0),str(q.injury_bonus_bp/100.0)]
		wild_route.text="步行至"+q.name+"斗法点" if q.map==st.map else "选择"+q.name+" · 再步行斗法"
	else:
		wild_note.text="普通战捕捉： "+str(current_wild.message);wild_route.text="当前没有已核可捕地图"
	var egg=pet_path.incubation(p)
	egg_route.disabled=st.engaged or int(st.steps_left)!=0
	if egg.ok and egg.pending:egg_note.text="%s蛋已购买，剩余%d秒；回孵化所手动领取。"%[egg.name,egg.remaining]
	elif egg.ok:
		egg_note.text="%s蛋 · %d银两 / %d秒（本机配置）。%s"%[egg.name,egg.price,egg.seconds,("还缺%d银；先赢普通斗法。"%egg.short) if egg.short>0 else "银两已足，前往孵化所自行核价。"]
	else:egg_note.text=str(egg.message)
func to_wild()->void:
	if not natural or not _valid() or not win.visible:return
	_refresh_first_pet(world.state())
	if wild_route.disabled:return
	var mid=str(current_wild.map)
	if world.state().map!=mid:
		if not app.select_world_map(mid):say.text="目标地图未通过实际加载，不切图。";return
		close();world.notice.emit("已选"+str(current_wild.name)+"。现在可走到试炼点；再次打开首程选步行斗法。");return
	close();world.approach_encounter()
func to_egg()->void:
	if not natural or not _valid() or not win.visible or egg_route.disabled:return
	close();app.capture_page(4)
