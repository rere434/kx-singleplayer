extends "res://tests/family_hatch_source.gd"

func finish():
	print("FAMILY_MATURE_GUARDS ",JSON.stringify({"passed":checked-bad.size(),"errors":bad,"details":audit}));quit(0 if bad.is_empty() else 1)
func run():
	var src="";var seed="";var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-mature-guard-") and FileAccess.file_exists(seed) and not FileAccess.file_exists(H.OVER),"isolated rule override and genuine reached 22-pet cold data"):finish();return
	var hash0=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var births=B.new()
	if not ck(births.open(src,"").ok and p.pets.size()==22 and W.ledger(p).balance==14 and p.get(H.KEY,{}).get("slots",{}).size()==9,"20 real spirit debited, 9 open jobs and 22 real pets"):finish();return
	var model=P.source(src,births,true);var svc=H.new()
	if not ck(svc.open(model),"real local original evidence matches"):finish();return
	var keys=svc.state(p).slots.keys();keys.sort();var before=p[H.KEY].slots.duplicate(true);var carry=p.duplicate(true)
	var f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close()
	ck(not svc.quote(p,"人形系","10200600",1,"exchange").ok,"currently stopped intake refuses new purchases")
	for k in keys.slice(0,2):
		var j=before[k];var q=svc.collect(carry,k,j.id,j.pet.birth6.uid)
		if not ck(q.ok and q.profile.pets[j.id].birth6.uid==j.pet.birth6.uid and q.profile.pets.size()==carry.pets.size()+1,"configured-off intake still hands over the previously paid actual pet "+j.id):finish();return
		carry=q.profile
	ck(carry.pets.size()==24 and carry[H.KEY].slots.size()==7 and W.ledger(carry).balance==14,"no charge or gift on real 24-pet limit")
	var k=keys[2];var j=before[k];var ledger=JSON.stringify(carry[H.KEY])
	var denied=svc.collect(carry,k,j.id,j.pet.birth6.uid)
	ck(not denied.ok and denied.message.contains("名单已满") and JSON.stringify(carry[H.KEY])==ledger and carry[H.KEY].slots[k].pet.birth6.uid==j.pet.birth6.uid,"held mature individual not destroyed when roster is full")
	f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string('{"seconds":"not-a-number"}');f.close()
	ck(H.cfg().is_empty() and not svc.quote(p,"人形系","10200600",1,"exchange").ok and svc.collect(p,k,j.id,j.pet.birth6.uid).ok,"unreadable duration blocks new intake, never blocks supported mature birth")
	var bad_owner=p.duplicate(true);bad_owner[H.KEY].owner="other";ck(svc.state(bad_owner).is_empty(),"mismatched save owner refused")
	var wrong=svc.collect(p,k,j.id,j.pet.birth6.uid+"x");ck(not wrong.ok and svc.state(p).slots.size()==9,"wrong selected UID refuses without touching real slot")
	ck(FileAccess.get_sha256(seed)==hash0,"input saved slot remains bit-identical")
	audit={"genuine_limit":24,"remaining_real_paid_jobs":7};finish()
