extends SceneTree
## Cold-only check of already completed one-step UI pickup, no transaction
## repetition. Both original ground backup and private completed copy read-only.
const Disk=preload("res://app/persistence.gd")
const Drop=preload("res://game/cargo_loss.gd")
const Raw=preload("res://game/raw_collection.gd")
const Move=preload("res://game/cargo_movement.gd")
const C=preload("res://quests/bamboo_trial/trial.gd")
var checks=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,msg:String):
	checks+=1;print("CARGO_PICKUP_COLD_",("OK " if v else "FAIL "),msg)
	if not v:errors.append(msg)
func done():
	print("CARGO_PICKUP_COLD ",JSON.stringify({"checks":checks,"errors":errors,"writes":0}));quit(0 if errors.is_empty() else 1)
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=3:quit(3);return
	var old_hash=FileAccess.get_sha256(x[1]);var final_hash=FileAccess.get_sha256(x[2])
	var a=Disk.read_json(x[1]).value;var b=Disk.read_json(x[2]).value
	var p=Disk.unpack_slot(a).profile;var q=Disk.unpack_slot(b).profile
	var ga=Drop.inspect(p);var gb=Drop.inspect(q)
	ck(not ga.is_empty() and not gb.is_empty() and ga.entries.size()==1 and gb.entries.size()==1,"two actual prior cold receipts")
	var before=ga.entries[0];var after=gb.entries[0]
	ck(before.state=="ground" and after.state=="picked" and before.battle_id==after.battle_id and before.vehicle_uid==after.pickup_uid and before.vehicle==after.pickup_vehicle,"same actual death and same actual cart UID")
	ck(C.same_data(a.world.cell,b.world.cell) and C.same_data(a.world.cell,before.cell) and C.same_data(b.world.cell,after.cell),"actual old and final foot matches real JSON int/float coordinates")
	var raw=Raw.new();ck(raw.prepare(x[0],true) and not raw.ledger(p).is_empty() and not raw.ledger(q).is_empty(),"strict actual original raw source and both true cold ledgers")
	ck(Move.status(p).cargo==0 and Move.status(q).cargo==15000 and C.same_data(after.cargo,q[Raw.KEY].cargo) and C.same_data(before.cargo,after.cargo),"precise shape, qty, grade, and total original ore/wood")
	var pa=p.duplicate(true);var qb=q.duplicate(true)
	for k in [Raw.KEY,Drop.KEY]:pa.erase(k);qb.erase(k)
	ck(C.same_data(pa,qb),"all other character fields including gold, wins, inventory and progression unchanged")
	ck(before.map=="bamboo" and before.domain==after.domain and before.map_sha==after.map_sha and before.table_sha==after.table_sha and a.world.map==b.world.map,"source map, explicit domain, original table+terrain identity retained")
	ck(FileAccess.get_sha256(x[1])==old_hash and FileAccess.get_sha256(x[2])==final_hash,"both actual private files unchanged by cold comparison")
	done()
