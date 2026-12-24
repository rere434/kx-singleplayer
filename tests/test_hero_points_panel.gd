extends SceneTree
## UI transaction test; a scoped fake commit callback records requests in memory, never on disk.
const Page=preload("res://app/hero_points_page.gd")
const Growth=preload("res://game/hero_growth.gd")
var failures:Array=[]
var checks=0
var commits:Array=[]
var allow_write=true
var signals_seen=0
var pg
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures.append(label);printerr("FAIL ",label)
	return ok
func persist(p:Dictionary)->Dictionary:
	commits.append(p.duplicate(true));return {"ok":allow_write}
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var m=Growth.new()
	var rr=m.prepare(path,13)
	if not ck(not path.is_empty() and rr.ok,"four genuine local source tables: "+str(rr)):finish();return
	var p={"level":16,"gold":17,"nonce":"keep"};var untouched=p.duplicate(true)
	pg=Page.new();root.add_child(pg);pg.setup(m,p,persist,path);pg.applied.connect(func():signals_seen+=1);await process_frame
	ck(pg.school.item_count==6 and not pg.school.disabled and not pg.advance.disabled and pg.op=="enable" and not pg.quoted.is_empty(),"first entry, six actual templates and automatic read-only preview")
	ck(pg.buttons_plus[0].icon!=null and pg.buttons_minus[0].icon!=null and pg.values[0].get_parent().get_node("Frame").texture!=null and pg.paper.texture!=null,"source ANI maps four readable real textures")
	pg.school.select(1);pg.school.item_selected.emit(1);pg.modes.select(1);pg.modes.item_selected.emit(1)
	ck(pg.op=="enable" and pg.quoted.view.reserve==6 and p==untouched and commits.is_empty(),"preview, no mutation or commit")
	pg.undo.pressed.emit();ck(p==untouched and commits.is_empty(),"cancel leaves original intact and no write; preview stays read-only")
	pg.modes.select(1);pg.modes.item_selected.emit(1);allow_write=false;pg.advance.pressed.emit()
	ck(untouched==p and commits.size()==1 and signals_seen==0 and pg.result_note.text.contains("失败"),"rejected persistence is harmless")
	allow_write=true;pg.advance.pressed.emit()
	if not ck(p.has("hero_training") and signals_seen==1 and pg.school.disabled and pg.live.reserve==6,"successful enable manual + immutable chosen school"):finish();return
	pg.buttons_plus[0].pressed.emit();pg.buttons_plus[0].pressed.emit();pg.buttons_minus[0].pressed.emit();pg.buttons_plus[2].pressed.emit()
	ck(pg.quoted.view.alloc==[1,0,1,0,0] and pg.live.reserve==6,"two points preview")
	p.gold=18;pg.advance.pressed.emit();ck(p.hero_training.reserve==6 and signals_seen==1 and p.gold==18,"stale preview cannot overwrite unrelated change")
	pg.buttons_fill[1].pressed.emit();ck(pg._sum_delta()==6 and pg.quoted.view.alloc==[0,6,0,0,0] and p.hero_training.reserve==6,"all-add is one editable draft without spending")
	pg.undo.pressed.emit()
	var recipes=m.plans_for(2)
	if not recipes.is_empty():
		var want=m.preview(p,"preset",{"scheme":int(recipes[0].id)})
		pg.preset_grid.get_child(0).pressed.emit()
		ck(pg.quoted.next_profile==want.next_profile and pg.op=="assign" and p.hero_training.reserve==6,"actual recommendation prefills same original split; no automatic write")
		pg.undo.pressed.emit()
	pg.buttons_plus[0].pressed.emit();pg.buttons_plus[2].pressed.emit();pg.advance.pressed.emit();pg.advance.pressed.emit()
	ck(p.hero_training.reserve==4 and p.hero_training.alloc==[1,0,1,0,0] and signals_seen==2,"commit exact two points, one signal")
	pg.reset.pressed.emit();ck(pg.quoted.view.reserve==6 and p.hero_training.reserve==4,"reset preview, free but not committed");pg.undo.pressed.emit();ck(not m.status(p).reset_today,"cancel did not consume daily reset")
	pg.reset.pressed.emit();pg.advance.pressed.emit();ck(pg.reset.disabled and m.status(p).reset_today and p.gold==18 and m.status(p).reserve==6,"one free daily reset, no paid route")
	pg.modes.select(0);pg.modes.item_selected.emit(0);ck(pg.quoted.view.reserve==0 and p.hero_training.reserve==6,"automatic preview consumes outstanding pool only after confirm")
	pg.advance.pressed.emit();ck(m.status(p).mode=="auto" and pg.buttons_plus[0].disabled and m.status(p).reserve==0,"auto committed; manual controls locked")
	var before=p.duplicate(true);p.hero_training=null;pg.setup(m,p,persist,path);ck(not pg.live.ok and pg.advance.disabled and pg.reset.disabled and p.hero_training==null,"damaged ledger fails closed")
	ck(p.nonce==before.nonce and p.gold==18,"other fields preserved")
	finish()
func finish():
	print("HERO_POINTS_PANEL_TEST ",JSON.stringify({"checks":checks,"failed":failures,"commit_attempts":commits.size(),"signals":signals_seen}))
	quit(0 if failures.is_empty() else 1)
