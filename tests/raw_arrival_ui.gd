extends SceneTree
## Real original bamboo terrain + true previously earned tools; practice
## worksite positions are local ordinary rules, not native original ore NPCs.
const W=preload("res://world/kx_world.gd")
const Raw=preload("res://world/raw_collection_host.gd")
const Disk=preload("res://app/persistence.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var errors=[]
var checks=0
var w
var h
var a
var p
class App extends Node:
	var world_view
	var profile={}
	var screen="world"
	var source=""
	var supplement=""
	var SLOT="user://no-write.json"
	var training=false
	var block_save=false
	var scan_result={"ok":true}
	var gather_session={}
	var notices=[]
	func tell(t):notices.append(t)
	func _wild_slot_current()->bool:return false
class Hud extends Control:
	func _button(t:String,f:Callable)->Button:
		var b=Button.new();b.text=t;b.pressed.connect(f);return b
	func _bounds(n:Control,x:float,y:float,ww:float,hh:float):
		n.position=Vector2(x,y);n.size=Vector2(ww,hh)
func _initialize():call_deferred("run")
func ck(v:bool,msg:String)->bool:
	checks+=1;print("RAW_ARRIVAL_",("OK " if v else "FAIL "),msg)
	if not v:errors.append(msg)
	return v
func done():
	if is_instance_valid(w):w.free()
	if is_instance_valid(a):a.free()
	print("RAW_ARRIVAL_UI ",JSON.stringify({"checks":checks,"errors":errors,"writes":0,"terrain":"original bamboo strict surface; explicitly local practice points"}))
	quit(0 if errors.is_empty() else 1)
func walk()->bool:
	for i in 12000:
		if w.state().steps_left==0:break
		w._process(.075);p._process(.075)
	p._process(.075)
	return w.state().steps_left==0
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=3:ck(false,"source, bamboo supplement, prior earned tool slot needed");done();return
	var oldhash=FileAccess.get_sha256(x[2])
	a=App.new();root.add_child(a);a.profile=Disk.unpack_slot(Disk.read_json(x[2]).value).profile;a.source=x[0];a.supplement=x[1]
	var original=a.profile.duplicate(true)
	w=W.new();w.size=Vector2(900,570);root.add_child(w);w.set_avatar_enabled(false);w.set_supplement_root(x[1]);a.world_view=w
	if not ck(w.setup(x[0],"bamboo") and w.state().external,"actual original bamboo with actual source supplement"):done();return
	h=Hud.new();w.add_child(h);h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p=Raw.new();h.add_child(p);p.setup(h,w,a)
	p.toggle()
	for i in 2000:
		if p.loaded or p.audit==null or p.audit.phase=="failed":break
		p._process(.02)
	if not ck(p.loaded and p.audit.phase=="ready" and p._ground_current() and p.nodes.size()==7,"strict actual terrain and genuine original raw/tool rows; eight legal local practice sites"):done();return
	ck(p.page.visible and not p.go.disabled and p.task=="","actual worksite window ready")
	p.go.pressed.emit()
	ck(not p.page.visible and not p.walk_intent.is_empty() and w.state().steps_left>0,"one actual walk button starts native route")
	ck(walk() and p._at(p.worker) and p.page.visible and p.walk_intent.is_empty() and p.task=="","on actual arrival same work window reopens; no work starts")
	ck(Compare.same_data(a.profile,original) and not FileAccess.file_exists(a.SLOT),"no silent inventory or save mutation")
	p.go_process.pressed.emit()
	ck(walk() and p._at(p.shop) and p.page.visible and p.task=="" and p.walk_intent.is_empty(),"actual processing-point route opens same page only")
	p.go.pressed.emit()
	ck(not p.walk_intent.is_empty() and not p.page.visible,"new intentional walk")
	p._process(.02)
	var foot=w.state().cell;var alternate=p.shop
	ck(w.move_to_cell(alternate,false,true),"manual new target replaces old destination")
	ck(walk() and not p.page.visible and p.walk_intent.is_empty() and p.task=="","manual reroute canceled old arrival UI")
	p._walk(false);a.SLOT="user://changed-slot.json"
	p._process(.03)
	ck(not p.opened and p.walk_intent.is_empty() and not p.page.visible,"slot change clears pending jump back to UI")
	ck(Compare.same_data(a.profile,original) and FileAccess.get_sha256(x[2])==oldhash,"genuine prior tool slot and profile byte unchanged")
	done()
