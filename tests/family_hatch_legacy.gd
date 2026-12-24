extends SceneTree
const H=preload("res://game/egg_hatch.gd")
const F=preload("res://game/family_incubator.gd")
const P=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
const B=preload("res://game/pet_birth_stats.gd")
var checked=0;var bad=[];var written={};var tick=0;var summary={}
func _initialize():call_deferred("run")
func ck(x,s):
	checked+=1
	if not x:bad.append(s);printerr("LEGACY_FAMILY_FAIL ",s)
	return x
func finish():print("FAMILY_LEGACY ",JSON.stringify({"passed":checked-bad.size(),"failures":bad,"details":summary}));quit(0 if bad.is_empty() else 1)
func sink(c:Dictionary)->Dictionary:written=c.duplicate(true);return {"ok":true}
func run():
	var src="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var birth=B.new()
	if not ck(birth.open(src,"").ok and FileAccess.file_exists(seed),"real sources/actual in-flight seed"):finish();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var j=p.get(H.KEY,{}).get("job",{});tick=P.Rest.now()
	if not ck(j.get("id")=="hatched_19" and j.pet.name=="红刀" and not p.pets.has(j.id) and p.inventory.get("10100800")==1 and p.pets.size()==19 and H.valid_save(p),"actual previously paid, running red knife and another held egg"):finish();return
	var m=P.source(src,birth,true);var svc=F.new();svc.open(m,func():return tick)
	var q=svc.quote(p,"海洋系","10100300",2,"exchange");if not ck(q.ok,"a different species can use new family bays while legacy slot still occupied"):finish();return
	var tx=svc.place(p,q);if not ck(tx.ok,"actual two paid source eggs staged in distinct new bays"):finish();return
	var c=tx.profile
	if not ck(c[H.KEY]==p[H.KEY] and c[F.KEY].top==21 and c[F.KEY].slots["海洋系:0"].id=="hatched_20" and c[F.KEY].slots["海洋系:1"].id=="hatched_21" and W.ledger(c).balance==30,"old in-flight id19 unchanged; new family IDs20,21; no extra debit"):finish();return
	var wrong=c.duplicate(true);wrong[F.KEY].slots["灵兽系:0"]=wrong[F.KEY].slots["海洋系:0"];wrong[F.KEY].slots.erase("海洋系:0")
	ck(svc.state(wrong).is_empty(),"misplaced water individual in spirit category rejected")
	wrong=c.duplicate(true);wrong[F.KEY].slots["海洋系:1"].due=wrong[F.KEY].slots["海洋系:1"].started
	ck(svc.state(wrong).is_empty(),"impossible deadline rejected")
	var cold=JSON.parse_string(JSON.stringify(c));var legacy=H.new()
	if not ck(legacy.setup(src,cold,birth,sink,func():return tick),"actual classic hatcher reopens in-flight after family exchange"):finish();return
	var r=legacy.claim()
	if not ck(r.ok and cold.pets[j.id].birth6.uid==j.pet.birth6.uid and cold[F.KEY].top==21 and cold[F.KEY].slots.size()==2,"classic previously paid old UID claimed while both new family slots untouched"):finish();return
	if not ck(legacy.select_species("100800") and legacy.quote().get("payment")=="held_egg","unspent pre-existing red knife still selectable in old single slot"):finish();return
	q=legacy.quote();r=legacy.buy(q.price,q.seconds,q.species,q.binding,q.payment,q.count,q.serial)
	if not ck(r.ok and cold[H.KEY].job.id=="hatched_22" and not cold.inventory.has("10100800") and not svc.state(cold).is_empty(),"next legitimate classic egg skips existing family IDs, no duplicated stock"):finish();return
	var family_job=cold[F.KEY].slots["海洋系:1"];tick=int(family_job.due)
	r=svc.collect(cold,"海洋系:1",family_job.id,family_job.pet.birth6.uid)
	if not ck(r.ok and r.profile[H.KEY].job.id=="hatched_22" and r.profile.pets["hatched_21"].birth6.uid==family_job.pet.birth6.uid,"family collect after actual declared duration doesn't displace a newer legacy job"):finish();return
	ck(FileAccess.get_sha256(seed)==sha,"real in-flight original and all older holdings untouched")
	summary={"old":j.id,"new_family":[20,21],"next_classic":22};finish()
