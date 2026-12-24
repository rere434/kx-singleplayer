extends SceneTree
## Use real loaded 15k production tool slot and true old empty cart as source.
## The deliberately malformed/no-cart variants below are memory-only guard
## probes, not new resources or player actions. No actual purchase/scroll.
const Cargo=preload("res://game/cargo_movement.gd")
const T=preload("res://game/production_tools.gd")
const Scroll=preload("res://game/return_scroll.gd")
const Flight=preload("res://world/sword_flight_catalog.gd")
const World=preload("res://world/kx_world.gd")
class HostProbe extends RefCounted:
	var profile={}
var passed=0;var failures=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String)->bool:
	if v:passed+=1
	else:failures.append(label)
	return v
func done():
	print("CARGO_MOVEMENT_GUARD ",JSON.stringify({"passed":passed,"failed":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var before="";var loaded=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--before="):before=a.trim_prefix("--before=")
		elif a.begins_with("--loaded="):loaded=a.trim_prefix("--loaded=")
	if not ck(FileAccess.file_exists(before) and FileAccess.file_exists(loaded),"actual empty and actual 15000 load slots"):done();return
	var sha0=FileAccess.get_sha256(before);var sha1=FileAccess.get_sha256(loaded)
	var p0=JSON.parse_string(FileAccess.get_file_as_string(before)).profile;var p1=JSON.parse_string(FileAccess.get_file_as_string(loaded)).profile
	var a=Cargo.status(p0);var b=Cargo.status(p1)
	if not ck(a.ok and not a.blocked and a.vehicle=="840010" and a.cargo==0 and b.ok and b.loaded and b.blocked and b.vehicle=="840021" and b.cargo==15000,"real old empty cart permits, real advanced cart 15000 restricts"):print(a,b);done();return
	var before_record=p1.duplicate(true)
	var sc=Scroll.new();var q=sc.candidate(p1,Scroll.SHOP_ID)
	ck(not q.ok and q.message==b.message and not sc.dispatch(null,p1,Scroll.SHOP_ID,Callable()) and p1==before_record,"actual scroll source entry and transaction reject loaded cargo before expense/warp")
	var host=HostProbe.new();host.profile=p1
	var fly=Flight.new().ready(host,null)
	ck(not fly.ok and fly.why==b.message,"actual original sword flight eligibility refuses real loaded cart")
	var w=World.new();var got=[]
	w.notice.connect(func(s):got.append(s))
	w.set_auxiliary_move_guard(func(_kind):return Cargo.reason(p1))
	ck(not w.jump_to_cell(Vector2i(23,22)) and w.jump_status().message==b.message and got==[b.message] and not w.is_jumping(),"actual jump public entry rejected before motion")
	ck(w.auxiliary_move_reason("ride")==b.message and w.auxiliary_move_reason("cloud")==b.message,"same shared guard available to future gameplay mount/cloud, no diagnostic viewer disabled")
	w.set_auxiliary_move_guard(func(_kind):return Cargo.reason(p0))
	ck(w.auxiliary_move_reason("jump")=="" and not w.jump_to_cell(Vector2i(23,22)) and w.jump_status().message!=b.message,"unloaded guard does not block existing native conditions")
	w.free()
	# Known official no-cart case: raw one unit carried by bag; no new actual
	# gain here, just isolated probes of policy.
	var one=p0.duplicate(true);one.inventory.erase("840010");one[Cargo.RAW].cargo={"121":1}
	ck(Cargo.status(one).ok and Cargo.status(one).cargo==1 and not Cargo.status(one).loaded and not Cargo.status(one).blocked,"legal no-cart single unit does not count as car load by default")
	var bad=one.duplicate(true);bad[Cargo.RAW].cargo={"121":2}
	ck(not Cargo.status(bad).ok and Cargo.status(bad).blocked,"no-cart >1 invalid fail-closed")
	bad=p1.duplicate(true);bad.inventory["840010"]=1
	ck(not Cargo.status(bad).ok and Cargo.status(bad).blocked,"duplicate cart invalid")
	bad=p1.duplicate(true);bad[T.KEY].families["840"].steps[0].fee=0
	ck(not Cargo.status(bad).ok and Cargo.status(bad).blocked,"tampered existing cart receipt denies auxiliary")
	bad=p1.duplicate(true);bad[Cargo.RAW].cargo={"121":15001}
	ck(not Cargo.status(bad).ok and Cargo.status(bad).blocked,"over actual supported cart capacity invalid")
	bad=p0.duplicate(true);bad[Cargo.RAW].cargo={"fake":1}
	ck(not Cargo.status(bad).ok and Cargo.status(bad).blocked,"unknown cargo type fail-closed")
	bad=p1.duplicate(true);bad[Cargo.RAW].cargo={}
	ck(Cargo.status(bad).ok and not Cargo.status(bad).blocked,"same valid advanced empty cart no restriction (dry candidate)")
	var dir=OS.get_environment("HOME");var isolated=dir.get_file().begins_with("kx-cargo-guard-") and ProjectSettings.globalize_path(Cargo.LOCAL).begins_with(dir+"/") and not FileAccess.file_exists(Cargo.LOCAL)
	if not ck(isolated,"explicit isolated optional policy override directory"):done();return
	var f=FileAccess.open(Cargo.LOCAL,FileAccess.WRITE);f.store_string('{"block_single_without_cart":true}');f.close()
	ck(Cargo.status(one).blocked and Cargo.status(one).ok and not Cargo.status(one).loaded and Cargo.status(p1).loaded,"optional stricter personal single-unit policy distinctly labelled")
	ck(FileAccess.get_sha256(before)==sha0 and FileAccess.get_sha256(loaded)==sha1,"both actual test inputs unchanged")
	done()
