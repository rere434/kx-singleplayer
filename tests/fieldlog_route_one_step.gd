extends SceneTree
## Actual source Southgate/Bamboo and genuine prior four-seals first receipt.
## No model state or battle state manufactured; map selection is read-only.
const W=preload("res://world/kx_world.gd")
const PANEL_SCRIPT=preload("res://quests/fieldlog/panel.gd")
const Route=preload("res://quests/fieldlog/route.gd")
const Disk=preload("res://app/persistence.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var w
var a
var g
var errors=[]
var checks=0
class App extends Node:
	var world_view
	var profile={}
	var screen="world"
	var source=""
	var supplement=""
	var SLOT="user://fieldlog-no-write.json"
	var training=false
	var block_save=false
	var journey
	var book={"values":{"level_xp":100}}
	var writes=0
	func _init():journey=self
	func can_enter(id):return world_view._available.has(id)
	func select_world_map(id):return world_view.switch_map(id)
	func _commit_world_shop(_c,_w,_p,_r,_s):
		writes+=1;return {"ok":false}
func _initialize():call_deferred("run")
func ck(v:bool,msg:String)->bool:
	checks+=1;print("FIELDLOG_UI_",("OK " if v else "FAIL "),msg)
	if not v:errors.append(msg)
	return v
func done():
	print("FIELDLOG_ROUTE_ONE_STEP ",JSON.stringify({"checks":checks,"errors":errors,"writes":0,"candidate_writer_calls":a.writes if is_instance_valid(a) else 0}))
	if is_instance_valid(w):w.free()
	if is_instance_valid(a):a.free()
	quit(0 if errors.is_empty() else 1)
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=3:quit(3);return
	var digest=FileAccess.get_sha256(x[2]);a=App.new();root.add_child(a);a.source=x[0];a.supplement=x[1]
	a.profile=Disk.unpack_slot(Disk.read_json(x[2]).value).profile;var old=a.profile.duplicate(true)
	if not ck(Route.eligible(old) and Route.phase(old)==0,"genuine old first journey receipt; no survey accepted"):done();return
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);root.add_child(w);w.set_supplement_root(a.supplement);a.world_view=w
	if not ck(w.setup(a.source,"southgate") and w.state().external and w.has_viewable_source_terrain(),"actual original Southgate partial source terrain"):done();return
	g=PANEL_SCRIPT.new();w.add_child(g);g.setup(a,w);g.open()
	if not ck(g.win.visible and not g.primary.disabled and g.primary.text.contains("先回竹林"),"valid actual prior receipt offers explicit ordinary first map choice"):done();return
	var policy="user://interaction_policy.local.json";var f=FileAccess.open(policy,FileAccess.WRITE);f.store_string('{"confirm_ordinary":true}');f.close()
	var old_cell=w.state().cell.duplicate()
	g.primary.pressed.emit()
	ck(g.ask.visible and w.state().map=="southgate" and a.writes==0,"opt-in only confirms, no map or task")
	g.ask.canceled.emit();g.ask.hide()
	ck(w.state().cell==old_cell and Route.phase(a.profile)==0,"cancel old source and task unchanged")
	g.primary.pressed.emit();a.profile.gold=int(a.profile.gold)+1
	g.ask.confirmed.emit();g.ask.hide()
	ck(w.state().map=="southgate" and a.writes==0,"same object but changed money/disk snapshot rejects")
	a.profile.assign(old);DirAccess.remove_absolute(policy)
	g.primary.pressed.emit()
	ck(w.state().map=="bamboo" and not g.ask.visible and g.win.visible and g.primary.text=="接下兽踪簿","default one explicit map action, real native bamboo")
	ck(Route.phase(a.profile)==0 and a.writes==0 and Compare.same_data(a.profile,old),"map-only action cannot silently accept free local survey")
	ck(FileAccess.get_sha256(x[2])==digest and not FileAccess.file_exists(a.SLOT),"original genuine receipt unchanged")
	done()
