extends SceneTree
## Actual 5670 original lesson and sprite source, lightweight dialog with
## controlled battle bodies. No natural battle or pre-existing player save.
const Page=preload("res://app/auto_orders_page.gd")
const Orders=preload("res://game/auto_orders.gd")
const Detail=preload("res://app/auto_order_detail.gd")
const Battle=preload("res://game/battle_sim.gd")
const Book=preload("res://rules/rule_book.gd")
const School=preload("res://game/martial_school.gd")
const Text=preload("res://app/battle_skill_detail.gd")
var checks={}
var apply_count=0
var capture_count=0
func _initialize():call_deferred("run")
func ck(k:String,ok:bool)->bool:
	checks[k]=ok
	if not ok:printerr("AUTO_DETAIL_FAIL ",k)
	return ok
func finish():
	print("AUTO_ORDER_DETAIL_GUARD ",JSON.stringify({"passed":checks.values().count(true),"failed":checks.keys().filter(func(k):return not checks[k]),"checks":checks}))
	quit(0 if not false in checks.values() else 1)
func motion(d:Window,p:Vector2):
	var q=p+Vector2(d.position);var e=InputEventMouseMotion.new();e.position=q;e.global_position=q;root.push_input(e,true)
func mouse(d:Window,b:Control,button:int=MOUSE_BUTTON_LEFT):
	var p=b.get_global_rect().get_center();motion(d,p)
	for down in [true,false]:
		var q=p+Vector2(d.position);var e=InputEventMouseButton.new();e.position=q;e.global_position=q;e.button_index=button;e.pressed=down;root.push_input(e,true)
func choose(p:OptionButton,id:String):
	for i in p.item_count:
		if p.get_item_metadata(i)==id:p.select(i);p.item_selected.emit(i);return
func unit(id:String,body:String,name_:String,skills:Array)->Dictionary:
	return {"id":id,"name":name_,"side":"ally","source_appearance":body,"source_type":"fixture","source_pet_id":"","assist_uid":"","hp":723,"max_hp":900,"mp":72,"max_mp":120,"atk":175,"def":40,"spd":33,"skills":skills}
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not ck("isolated no player file",OS.get_environment("HOME").get_file().begins_with("kx-auto-detail-") and not FileAccess.file_exists("user://slot-01.json")):finish();return
	var m=School.new().setup_school(6)
	if not ck("actual source 5670 lesson",m.load_source(source,"").get("ok",false)):finish();return
	var row=m.rank_row("600008",12)
	if not ck("exact original XII not a generated level",row.get("rank")==12 and row.get("route_proof") is Dictionary):finish();return
	var book=Book.new();book.setup();var s=Battle.new().setup(book)
	var hero=unit("hero1","player_0003","本人验证",["600008"]);hero.god_power=320;hero.max_god_power=1000
	var other=unit("hero2","player_0001","第二人物",["300077"])
	var pet=unit("pet1","monster_101","同名宠",["6102319"]);pet.source_pet_id="fixture-one";pet.assist_uid="test-unit-A"
	var pet2=unit("pet2","monster_101","同名宠",["6100320"]);pet2.source_pet_id="fixture-two";pet2.assist_uid="test-unit-B";pet2.hp=0
	var enemy=unit("enemy1","monster_469","敌方验证",[]);enemy.side="enemy"
	s.units={"hero1":hero,"hero2":other,"pet1":pet,"pet2":pet2,"enemy1":enemy};s.actor="hero1";s.round_no=3;s._school_rows={"600008":row}
	var original=Orders.options(s,hero);var display={}
	var seen=Orders.options(s,hero,display)
	ck("parallel display rows leave original order options identical",original==seen and display["600008"]==row and original.size()==1)
	display["600008"].cost=999
	ck("display snapshot cannot mutate actual skill row",s._school_rows["600008"].cost==row.cost and row.cost!=999)
	var state=s.snapshot();var rng=s.rng.state
	var previous={Orders.actor_key(other):{"mode":"defend","skill":""}};s.auto_orders=previous.duplicate(true)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	# A real embedded dialog must keep the actual accept/cancel inside viewport.
	var d=Page.new();root.add_child(d);d.setup(source,s,previous);d.popup_centered(Vector2i(620,560))
	await process_frame;await process_frame
	ck("source original automatic setting background",d.original_skin and d.background.texture!=null and d.background.texture.get_size()==Vector2(193,458))
	var h=d.actor_pickers.hero;var sp=d.skill_pickers.hero;var i=sp.selected;var p=sp.detail_snapshot(i);var text=sp.tooltip_text
	ck("hero real HP/MP/GP body and skill XII/MP target facts",h.tooltip_text.contains("本人验证") and h.tooltip_text.contains("723/900") and h.tooltip_text.contains("72/120") and h.tooltip_text.contains("320/1000") and text.contains("绝命之刃") and text.contains("来源阶：12") and text.contains("列示法力费："+str(row.cost)) and text.contains("在场敌方") and text.contains("预设非施放"))
	ck("exact actual ANI icon and popup plain text",p.icon!=null and p.icon==d.command_art.lookup("600008",0) and sp.get_popup().get_item_tooltip(i)==text)
	var count=[0];sp.mouse_entered.connect(func():count[0]+=1)
	var started=d.draft.duplicate(true);motion(d,Vector2(5,5));await process_frame;motion(d,sp.get_global_rect().get_center());await process_frame
	var card=sp._make_custom_tooltip(text);card.free()
	ck("actual dialog viewport hover does not mutate draft/actual sim/RNG",count[0]==1 and d.draft==started and s.snapshot()==state and s.rng.state==rng and s.auto_orders==previous)
	mouse(d,sp,MOUSE_BUTTON_RIGHT);await process_frame
	ck("right click no hidden auto order or cast",d.draft==started and s.auto_orders==previous and s.snapshot()==state)
	choose(h,"hero2");await process_frame
	ck("switch body replaces exact source row not previous grade",d.actor_pickers.hero.tooltip_text.contains("第二人物") and not d.skill_pickers.hero.tooltip_text.contains("绝命之刃") and d.skill_pickers.hero.tooltip_text.contains("未列实际阶"))
	var pp=d.actor_pickers.pet;choose(pp,"pet2");await process_frame
	ck("same-name pet distinct actual identity and fallen reason",pp.tooltip_text.contains("fixture-two") and pp.tooltip_text.contains("test-unit-B") and not pp.tooltip_text.contains("fixture-one") and pp.tooltip_text.contains("当前已倒下"))
	ck("pet skill cache changed to own candidate",d.skill_pickers.pet.get_item_metadata(0)=="6100320" and not d.skill_pickers.pet.tooltip_text.contains("6102319"))
	choose(h,"hero1");await process_frame
	choose(sp,"600008");await process_frame
	ck("explicit choice modifies only draft not running preference",d.draft.get(Orders.actor_key(hero),{}).get("skill")=="600008" and s.auto_orders==previous and s.snapshot()==state and s.rng.state==rng)
	d.canceled.emit();d.hide();d.free()
	ck("cancel retains previous runtime preference",s.auto_orders==previous and s.snapshot()==state)
	# Smaller real viewport and several controlled capture-list entries; no
	# capture permissions or business effects are granted by this fixture.
	root.size=Vector2i(890,570);await process_frame
	var filter_choices={}
	for id in range(12):filter_choices[str(100000+id)]="长列表验证项"+str(id)
	var fresh=Page.new();root.add_child(fresh);fresh.setup(source,s,previous,filter_choices,[])
	fresh.applied.connect(func(value):apply_count+=1;s.auto_orders=Orders.clean(s,value))
	fresh.capture_applied.connect(func(types):capture_count+=1;ck("no capture silently selected",types.is_empty()))
	fresh.popup_centered(Vector2i(500,480));await process_frame;await process_frame
	var hero_pick=fresh.actor_pickers.hero;choose(hero_pick,"hero1")
	var skill_pick=fresh.skill_pickers.hero;choose(skill_pick,"600008")
	var pet_pick=fresh.actor_pickers.pet;choose(pet_pick,"pet1")
	await process_frame
	mouse(fresh,fresh.mode_btns.pet[1]);await process_frame
	ck("actual mode click configures individual body only in draft",fresh.draft.get(Orders.actor_key(pet))=={"mode":"attack","skill":""} and not fresh.draft.has(Orders.actor_key(pet2)) and s.auto_orders==previous)
	var okpos=fresh.get_ok_button().get_global_rect().get_center()+Vector2(fresh.position)
	var scroll=fresh.find_child("AutoOrderChoicesScroll",true,false)
	ck("actual right settings panel scrolls when many entries",scroll is ScrollContainer and scroll.get_v_scroll_bar().max_value>scroll.get_v_scroll_bar().page)
	ck("actual confirm inside small displayed viewport after long settings layout",Rect2(Vector2.ZERO,Vector2(root.size)).has_point(okpos) and fresh.size.y<=root.size.y)
	print("AUTO_ORDER_LAYOUT ",JSON.stringify({"root":[root.size.x,root.size.y],"dialog":[fresh.size.x,fresh.size.y],"confirm":[okpos.x,okpos.y],"scroll_range":scroll.get_v_scroll_bar().max_value-scroll.get_v_scroll_bar().page}))
	mouse(fresh,fresh.get_ok_button());await process_frame
	if not ck("one explicit actual confirm applies draft only, once",apply_count==1 and capture_count==1 and s.auto_orders[Orders.actor_key(hero)].skill=="600008" and s.auto_orders[Orders.actor_key(pet)].mode=="attack" and s.auto_orders[Orders.actor_key(other)].mode=="defend" and s.snapshot()==state and s.rng.state==rng):finish();return
	hero.mp=0
	var fallback=Orders.selected(s)
	ck("existing actual dynamic fallback still uses own legal attack",fallback.get("skill")=="attack" and fallback.get("fallback",false) and hero.mp==0 and enemy.hp==723)
	var not_active=Text.as_text(Detail.skill({"name":"受控被动","passive":true,"description":"C:/private/anything"},"600001",hero))
	ck("passive source marker not misrepresented as AI trigger; path hidden",not_active.contains("不能据此认作实际主动自动施法") and not not_active.contains("C:/") and not_active.contains("未列实际阶"))
	fresh.free();finish()
