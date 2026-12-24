extends "res://tests/family_hatch_source.gd"
const Appraise=preload("res://game/hatch_appraisal.gd")
func finish():print("HATCH_FUSION_PROJECTION_SOURCE ",JSON.stringify({"passed":checked-bad.size(),"errors":bad,"actual":audit}));quit(0 if bad.is_empty() else 1)
func run():
	var path="";var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-stored-slot="):path=a.trim_prefix("--verified-stored-slot=")
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(FileAccess.file_exists(path),"need actual M68 backup while appraised Bubu is in its real house"):finish();return
	var sha=FileAccess.get_sha256(path);var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile
	var main=p.singleplayer_home.pets.get("hatched_21",{});var j=p.family_incubator_v1.slots.get("海洋系:2",{});var def=JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"))
	var births=B.new();var hub=H.new();var svc=Appraise.new()
	if not ck(not main.is_empty() and not j.is_empty() and births.open(src,"").ok and hub.open(P.source(src,births,true)) and svc.open(hub),"real bought pair and built pet warehouse, strict source"):finish();return
	var x=main.birth6.uid;var y=j.pet.birth6.uid
	var r=svc.compare(p,x,y,def)
	if not ck(r.ok and r.absorption.ok and r.absorption.main_uid==x and r.absorption.aux_uid==y and r.absorption.gains.def==27 and r.absorption.gains.agi==15 and r.absorption.gains.luck==0,"stored comparison uses exact original physical creature"):finish();return
	var records=svc.subjects(p)
	ck(records[x].where=="home" and not p.pets.has("hatched_21"),"actually stored, no duplicate body in roster")
	var other=p.family_incubator_v1.slots["海洋系:3"].pet.birth6.uid
	ck(not svc.compare(p,x,other,def).ok and not svc.compare(p,x,other,def).has("rows"),"not paid for third pet: no displayed or projected values")
	var undo=hub.clock;hub.clock=func():return int(j.due)-1
	ck(not svc.compare(p,x,y,def).ok,"one second before due refuses despite existing receipt in a rollback probe")
	hub.clock=undo
	for mode in ["floor","nearest","ceil"]:
		var f=def.duplicate();f.fusion_formula="diminishing";f.fusion_curve_scale=17;f.fusion_rounding=mode
		var projected=svc.compare(p,x,y,f);var exact=births.preview(main,[j.pet],f)
		ck(projected.ok and projected.absorption.ok and projected.absorption.after==exact.after and projected.absorption.gains==exact.gains,"same implemented diminishing curve; "+mode)
	# Disposable read-only preview case, not an earned upgrade. A current initial
	# higher than the birth initial must not result in using the historical value.
	var alt=p.duplicate(true);var prim=alt.singleplayer_home.pets["hatched_21"];prim.birth6.current.def=30
	var changed=svc.compare(alt,x,y,def)
	ck(changed.ok and changed.absorption.ok and changed.rows.def.main_at_birth==10 and changed.rows.def.main==30 and changed.absorption.gains.def==12 and changed.absorption.after.def==42,"uses current 30, not born 10; no double-count of existing gain")
	for value in [{"fusion_rate":1},{"fusion_formula":"made_up"},{"fusion_curve_scale":0},{"fusion_rounding":"made_up"}]:
		var cfg=def.duplicate();if value.has("fusion_rate"):cfg={};cfg.merge(value,true)
		else:cfg.merge(value,true)
		var mismatch=svc.compare(p,x,y,cfg)
		ck(mismatch.ok and not mismatch.absorption.ok and not mismatch.absorption.has("gains"),"invalid settings = no invented estimate "+str(value))
	ck(FileAccess.get_sha256(path)==sha,"no change to real warehouse save")
	audit={"where":records[x].where,"same_uid":x,"gains":r.absorption.gains};finish()
