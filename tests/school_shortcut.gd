extends "res://tests/created_school_route.gd"
## Exercise just the exploration→own-school→same-cell round trip, without granting money or introducing a lesson.
const SCHOOLS={1:"蜀山",2:"蓬莱",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
func visible_button(title:String):
	for b in ui.body.find_children("*","Button",true,false):
		if b.text==title and b.is_visible_in_tree():return b
	return null
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	var sid=int(OS.get_environment("KX_SHORTCUT_SCHOOL"))
	if not ck(SCHOOLS.has(sid) and h.get_file().begins_with("kx-shortcut-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not D.slot_artifacts(SLOT),"isolated blank slot for this school"):done();return
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽"),"live ready source and birth form"):done();return
	var f=scan_view(ui.body,"creation_page")
	if f==null:ck(false,"missing creation form");done();return
	if f.chosen!=sid:click(SCHOOLS[sid])
	if not ck(f.chosen==sid and click("男修 · 0003") and f.model_ok,"actual named school and matching body"):done();return
	f.name_input.text="试路"+SCHOOLS[sid];f.name_input.text_changed.emit(f.name_input.text)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world","confirmed saved role"):done();return
	var p=ui.world_view.save_state().cell;var start=Vector2i(int(p[0]),int(p[1]));var goal=start
	for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		if ui.world_view.move_to_cell(start+dir):goal=start+dir;break
	var deadline=Time.get_ticks_msec()+12000
	while ui.world_view.state().cell==p and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(goal!=start and ui.world_view.state().cell==[goal.x,goal.y],"walked to a different legal grid cell; not a teleport or edited save"):done();return
	var real_icon=false;var button=visible_button("本门修习")
	if button:
		for c in button.get_children():
			if c is TextureRect and c.texture!=null and c.texture.get_size().x>1:real_icon=true
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(real_icon and click("本门修习") and ui.screen=="school" and ui.header_tag.text.contains(SCHOOLS[sid]+"法术"),"one visible button with original icon opens own school directly"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").page(ui)!=null and preload("res://tests/school_ui_actions.gd").page(ui).btn.is_visible_in_tree() and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and visible_button("返回背包")==null and disk().profile.gold==0,"no free lesson at zero silver and no wrong return context"):done();return
	if not ck(click("返回探索") and ui.screen=="world" and ui.world_view.state().cell==[goal.x,goal.y],"back to explored cell, not menu or spawn"):done();return
	var after=FileAccess.get_file_as_bytes(SLOT);var saved=disk().profile
	ck(before==after and not saved.has("martial_lessons") and not saved.has("penglai_lessons") and int(saved.gold)==0,"inspection does not change the saved slot or currency")
	mode="own_school_shortcut";proof={"school":SCHOOLS[sid],"start":p,"return_cell":ui.world_view.state().cell,"gold":saved.gold,"saved_bytes_unchanged":before==after};done()
