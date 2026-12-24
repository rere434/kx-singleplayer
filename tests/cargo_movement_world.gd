extends SceneTree
## Actual map + actual loaded-cart slot, renderer-independent walking. No
## full player, map entry rewrite, item purchase, or original stored slot write.
const Cargo=preload("res://game/cargo_movement.gd")
const World=preload("res://world/kx_world.gd")
var pass_=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String)->bool:
	if v:pass_+=1
	else:failed.append(label)
	return v
func done():
	print("CARGO_ACTUAL_WALK ",JSON.stringify({"passed":pass_,"failed":failed}));quit(0 if failed.is_empty() else 1)
func run():
	var root_="";var extra="";var slot=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):root_=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
		elif a.begins_with("--loaded="):slot=a.trim_prefix("--loaded=")
	if not ck(FileAccess.file_exists(slot),"actual post-work 15000 cargo private slot"):done();return
	var sha=FileAccess.get_sha256(slot);var d=JSON.parse_string(FileAccess.get_file_as_string(slot));var p=d.profile
	var reason=Cargo.reason(p)
	if not ck(Cargo.status(p).loaded and Cargo.status(p).cargo==15000 and reason!="","actual loaded advanced cart not a fixture"):done();return
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w)
	w.set_supplement_root(extra);w.set_auxiliary_move_guard(func(_kind):return Cargo.reason(p))
	if not ck(w.setup(root_,str(d.world.map)) and w.state().external and w.state().tile_references==120 and w.state().tile_present==120 and w.restore_state(d.world),"actual complete original bamboo ground and restore original saved physical point"):w.free();done();return
	var s=w.state();var at=Vector2i(s.cell[0],s.cell[1]);var target=Vector2i(-1,-1)
	for step in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		var n=at+step
		if w.is_reachable_cell(n) and [n.x,n.y]!=s.portal:target=n;break
	if not ck(target.x>=0,"actual legal neighbour on original collision grid"):w.free();done();return
	ck(not w.jump_to_cell(target) and w.jump_status().message==reason and w.state().cell==s.cell,"real loaded map refuses actual auxiliary jump request without moving")
	if not ck(w.move_to_cell(target,false,true),"normal walking still accepts actual reachable destination"):w.free();done();return
	for i in 100:
		w._process(.1)
		if w.state().steps_left==0:break
	ck(w.state().cell==[target.x,target.y] and not w.state().engaged and Cargo.status(p).cargo==15000,"ordinary original grid walking completes; all real cargo retained")
	ck(FileAccess.get_sha256(slot)==sha,"actual player's old input unchanged")
	w.free();done()
