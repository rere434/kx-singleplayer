extends SceneTree
const Packs=preload("res://game/egg_package.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Births=preload("res://game/pet_birth_stats.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
var checks=0;var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures.append(msg)
	return ok
func finish():
	print("NATIVE_EGG_SOURCE_GUARD ",JSON.stringify({"passed":checks-failures.size(),"failed":failures}));quit(0 if failures.is_empty() else 1)
func put(root_:String,rel:String,b:PackedByteArray)->bool:
	var p=root_.path_join(rel)
	if DirAccess.make_dir_recursive_absolute(p.get_base_dir())!=OK:return false
	var f=FileAccess.open(p,FileAccess.WRITE);if f==null:return false
	f.store_buffer(b);f.close();return FileAccess.get_size(p)==b.size()
func run():
	var root_="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--pending-slot="):seed=a.trim_prefix("--pending-slot=")
	var home=OS.get_environment("HOME");var partial=ProjectSettings.globalize_path("user://source_subset")
	if not ck(home.get_file().begins_with("kx-native-egg-guard-") and partial.begins_with(home+"/") and not DirAccess.dir_exists_absolute(partial) and FileAccess.file_exists(seed),"isolated partial source and previously real paid pending slot"):finish();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(p.egg_hatch.job.has("held") and p.egg_hatch.job.paid==0,"actual persisted held egg source"):finish();return
	var db=DB.new();db.root_path=root_
	var paths={"version.dat":128,"ini/EudemonType.ini":8388608,"ini/sdb_tsv/ItemType.tsv":25165824,"ini/TodayTaskInfo.ini":1048576,"ini/StrRes.ini":8388608,"ini/statustype_outside_battle.ini":1048576,"ani/Control.Ani":8388608,"ani/ItemMinIcon.Ani":8388608,"ani/EudemonFace.ani":8388608}
	for rel in paths:
		var bytes=Role._read(db,rel,paths[rel])
		if not ck(not bytes.is_empty() and put(partial,rel,bytes),"real exact source subset "+rel):finish();return
	var ani=Role._read(db,"ani/EudemonFace.ani",8388608).get_string_from_ascii()
	for look in Role.NATIVE.values():
		var rel=Packs.face_path(ani,look);var bytes=Role._read(db,rel,1048576)
		if not ck(rel!="" and not bytes.is_empty() and put(partial,rel,bytes),"exact original DDS "+look):finish();return
	ck(not DirAccess.dir_exists_absolute(partial.path_join("c3")) and not FileAccess.file_exists(partial.path_join("ini/SynPetEgg.ini")),"no original model or ordinary workshop in this intentionally partial copy")
	var b=Births.new()
	if not ck(b.open(partial,"").ok,"verified exact original birth table"):finish();return
	var h=Hatch.new();var paid=p.gold;var uid=p.egg_hatch.job.pet.birth6.uid;var key=p.egg_hatch.job.id
	if not ck(h.setup(partial,p,b,func(_p):return {"ok":true}) and h.native_only and h.can_claim().ok,"held native receipt can finish independently of missing silver-route source"):finish();return
	ck(h.native.receipt_valid(p,h.job()),"cold numeric receipt exact")
	if not ck(h.claim().ok and p.pets[key].birth6.uid==uid and p.gold==paid and h.index.combat_pet(p.pets[key]).is_empty(),"actual candidate claim preserves original individual and no fake body"):finish();return
	ck(not h.select_species("100110") and not h.quote().ok,"missing ordinary route never buys extra egg")
	var rows=h.owned_rows()
	if not ck(not rows.is_empty() and h.select_species(rows[0].type_id) and h.quote().get("payment")=="held_egg","remaining genuine original held eggs still selectable"):finish();return
	var q=h.quote();var rel=Packs.face_path(ani,str(rows[0].look));var actual=FileAccess.get_file_as_bytes(partial.path_join(rel))
	var damaged=actual.duplicate();damaged[0]=0
	if not ck(put(partial,rel,damaged),"damage only private test copy"):finish();return
	var before=p.duplicate(true)
	ck(not h.buy(0,q.seconds,q.species,q.binding,"held_egg",q.count,q.serial).ok and p==before,"damaged source portrait invalidates confirmed held start without consumption")
	ck(put(partial,rel,actual),"restore private source copy")
	var tamper=p.duplicate(true);tamper.inventory[rows[0].egg]+=1
	ck(h.native.ledger(tamper).is_empty(),"extra unissued egg blocked even after prior legitimate claim")
	finish()
