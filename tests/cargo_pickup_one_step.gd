extends SceneTree
## True previous ordinary defeat backup, NOT a newly invented ground record.
## Source terrain and receipt from actual battle remain unchanged; the
## lightweight host commits only a private copy through real CAS.
const W=preload("res://world/kx_world.gd")
const Host=preload("res://world/cargo_drop_host.gd")
const Disk=preload("res://app/persistence.gd")
const Drop=preload("res://game/cargo_loss.gd")
const Move=preload("res://game/cargo_movement.gd")
const C=preload("res://quests/bamboo_trial/trial.gd")
var w
var a
var h
var panel
var errs=[]
var checks=0
class App extends Node:
	var world_view
	var profile={}
	var screen="world"
	var source=""
	var supplement=""
	var SLOT=Disk.slot_path(1)
	var training=false
	var block_save=false
	var scan_result={"ok":true}
	var file_sha=""
	var writes=0
	var last=""
	func tell(t):last=t
	func _wild_slot_current()->bool:return FileAccess.get_sha256(SLOT)==file_sha
	func _commit_world_shop(candidate,w,p,root_,slot):
		if w!=world_view or not is_same(p,profile) or root_!=source or slot!=SLOT:return {"ok":false}
		var r=Disk.write_json_if_sha(SLOT,Disk.pack_slot(candidate,w.save_state(),"5670"),file_sha)
		if r.ok:file_sha=r.sha256;writes+=1
		return r
class HUD extends Control:
	var radar=Control.new()
	func _ready():add_child(radar);radar.size=Vector2(100,100)
	func _bounds(n:Control,x:float,y:float,ww:float,hh:float):
		n.position=Vector2(x,y);n.size=Vector2(ww,hh)
func _initialize():call_deferred("run")
func ck(v:bool,msg:String)->bool:
	checks+=1;print("CARGO_PICKUP_UI_",("OK " if v else "FAIL "),msg)
	if not v:errs.append(msg)
	return v
func done():
	print("CARGO_PICKUP_ONE_STEP ",JSON.stringify({"checks":checks,"errors":errs,"real_prior_defeat_copy_writes":a.writes if is_instance_valid(a) else 0,"original_player_writes":0}))
	if is_instance_valid(w):w.free()
	if is_instance_valid(a):a.free()
	quit(0 if errs.is_empty() else 1)
func walk():
	for i in 12000:
		if w.state().steps_left==0:break
		w._process(.08)
	return w.state().steps_left==0
func run():
	var x=OS.get_cmdline_user_args()
	if not OS.get_environment("HOME").get_file().begins_with("kx-cargo-ui-one-") or x.size()!=3:quit(3);return
	a=App.new();root.add_child(a);a.source=x[0];a.supplement=x[1]
	var old_sha=FileAccess.get_sha256(x[2]);var raw=FileAccess.get_file_as_bytes(x[2]);var f=FileAccess.open(a.SLOT,FileAccess.WRITE);f.store_buffer(raw);f.close()
	a.file_sha=FileAccess.get_sha256(a.SLOT);a.profile=Disk.unpack_slot(Disk.read_json(a.SLOT).value).profile
	var old=a.profile.duplicate(true);var cargo=Drop.pending(old)
	if not ck(cargo.size()==1 and cargo[0].state=="ground" and Drop.cargo_units(cargo[0].cargo)==15000 and Move.status(old).cargo==0,"actual genuine prior defeat backup, 15000 on ground and actual cart empty"):done();return
	var d=cargo[0];var q=Vector2i(int(d.cell[0]),int(d.cell[1]))
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);root.add_child(w);w.set_supplement_root(a.supplement);a.world_view=w
	if not ck(w.setup(a.source,d.map) and w._install_map(d.map,q,d.domain) and Drop.world_proof(w,a.source,a.supplement).get("domain")==d.domain,"actual original terrain+logical domain and prior receipt foot restored"):done();return
	h=HUD.new();w.add_child(h);h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=Host.new();h.add_child(panel);panel.setup(h,w,a);panel.rebuild()
	if not ck(panel.markers.has(1) and panel.open_list_btn.visible,"actual live ground marker"):done();return
	var away=Vector2i(-1,-1)
	for delta in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		if w.is_reachable_cell(q+delta):away=q+delta;break
	if not ck(away.x>=0 and w.move_to_cell(away) and walk(),"actual ordinary walk away"):done();return
	panel.markers[1].pressed.emit()
	ck(w.state().steps_left>0 and not panel.confirm.visible and a.writes==0 and a.file_sha==old_sha,"distant marker only walks")
	ck(walk() and C.same_data(w.state().cell,d.cell) and a.writes==0,"arrival does not automatically pickup")
	var policy="user://interaction_policy.local.json";f=FileAccess.open(policy,FileAccess.WRITE);f.store_string('{"confirm_ordinary":true}');f.close()
	panel.markers[1].pressed.emit()
	ck(panel.confirm.visible and a.writes==0,"opt-in review still explicit")
	panel.confirm.canceled.emit();panel.confirm.hide()
	ck(a.file_sha==old_sha and Drop.pending(a.profile).size()==1,"cancel exact true dropped record unchanged")
	DirAccess.remove_absolute(policy)
	var lock=ProjectSettings.globalize_path(a.SLOT)+".writing"
	ck(DirAccess.make_dir_absolute(lock)==OK,"isolated real save lock")
	panel.markers[1].pressed.emit()
	ck(not panel.confirm.visible and a.writes==0 and a.file_sha==old_sha and C.same_data(a.profile,old),"default direct pickup fails closed under true write lock")
	DirAccess.remove_absolute(lock)
	panel.markers[1].pressed.emit()
	var saved=Disk.unpack_slot(Disk.read_json(a.SLOT).value).profile;var l=Drop.inspect(saved)
	ck(not panel.confirm.visible and a.writes==1 and l.entries[0].state=="picked" and l.entries[0].pickup_uid==d.vehicle_uid and C.same_data(l.entries[0].cargo,d.cargo) and Move.status(saved).cargo==15000 and Drop.pending(saved).is_empty(),"one direct real isolated CAS restores original same UID cart and exact 15000")
	panel.request(1)
	ck(a.writes==1 and C.same_data(saved,a.profile) and saved.gold==old.gold and saved.wins==old.wins and FileAccess.get_sha256(x[2])==old_sha,"cold result unchanged by repeated request; original true backup byte untouched")
	done()
