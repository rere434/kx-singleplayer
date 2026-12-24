extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Chef=preload("res://game/cooking_office.gd")
const Cook=preload("res://game/cooking.gd")
var fail=[]
var passed=0
func ck(good:bool,why:String):
	passed+=1
	if not good:fail.append(why)
func _initialize():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var b=Birth.new();var opened=b.open(source);var m=Office.new();var good=m.load_original(source,b)
	ck(opened.get("ok",false) and good and m.admitted.get("130",{}).keys()==["200600"],"actual original 200600 only; no same-name 221400")
	var cfg=Office.cfg();var rows=m.rows.get("130",{}).get("200600",{})
	ck(m.positions.any(func(x):return x.id=="130" and x.side=="Arm" and x.position==6 and x.hero==30 and x.pet==25) and rows.size()==32 and Civil.admitted_rank_table("130",rows),"actual native arm position and person/pet qualification, all32 source rows")
	var checks={0:[0,0],9:[0,0],10:[1000,60],14:[1000,60],15:[1500,90],20:[2000,120],25:[3000,150],70:[12000,420],75:[14000,450],90:[20000,540],91:[21000,546],105:[35000,630],106:[35000,630]}
	for stars in checks:
		var r=m.effect("130",{"type":"200600","stars":stars},cfg);var x=checks[stars]
		ck(r.get("cook_bp")==x[0] and r.get("cook_fresh_seconds")==x[1] and r.get("cook_score")==0 and r.hp_bp==0 and r.xp_bp==0 and r.damage_out_bp==0 and r.power==0,"source rank "+str(stars)+" no combat spillover")
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	ck(p.wins>=1 and not p.pets.values().any(func(x):return x.get("type_id")=="200600"),"actual previous formal role, no born or fabricated chef")
	ck(Chef.capture(p,m).is_empty(),"no real appointment means no boost")
	var fake=p.duplicate(true);fake[Office.KEY]={"schema":Office.SCHEMA,"roles":{"130":{"key":"not-a-real-pet","uid":"fictional","type":"200600"}}}
	ck(Chef.capture(fake,m).is_empty(),"forged source role without real UID gives no snapshot")
	var source_id=Chef.source_id(m)
	# Pure in-memory arithmetic fixture, not an owned pet or persisted appointment.
	var receipt={"version":1,"owner":Chef.Owner.owner(p),"key":"fixture-only","uid":"fixture-only","type":"200600","stars":25,"rank":25,"bp":3000,"fresh_seconds":150,"rounding":"nearest","source":source_id}
	ck(Chef.original_effect_ok(receipt,m) and not Chef.verify(p,m,receipt) and not Chef.verify(fake,m,receipt),"control row arithmetic valid, actual UID unavailable therefore no live grant")
	ck(Chef.extra(100,receipt)==30 and Chef.extra(140,receipt)==42 and Chef.extra(0,receipt)==0,"two independent pool amounts, only extra from base")
	var changed=receipt.duplicate(true);changed.bp=4000
	ck(not Chef.original_effect_ok(changed,m),"wrong frozen native rank bonus refused")
	changed=receipt.duplicate(true);changed.source="invalid"
	ck(not Chef.original_effect_ok(changed,m),"wrong original source stamp refused")
	changed=receipt.duplicate(true);changed.fresh_seconds=151
	ck(not Chef.original_effect_ok(changed,m),"wrong duration rejected")
	var kitchen=Cook.new()
	ck(kitchen.prepare(source) and kitchen.settings.allow_office_chef,"actual source cooking interfaces and adjustable recipe option")
	# Actual earned prior M53 two-cuisine state. A failed forged future snapshot cannot
	# produce extra experience; use only a candidate copy and synthetic elapsed time for this control.
	var base=kitchen.ledger(p)
	ck(not base.is_empty() and base.cuisine_xp["1"]==100 and base.cuisine_xp["8"]==140,"existing real independent cuisine record preserved")
	var start=kitchen.start(p,"8005","test/1,1",m)
	if not start.ok:ck(false,"in-memory existing real recipe start");finish();return
	var candidate=start.profile;var j=candidate[Cook.KEY].job
	ck(j.size()==8 and not j.has("chef_office"),"normal order cannot add unattained chef receipt")
	j.start-=60;j.end-=60;j.fresh_until-=60;j.chef_office=receipt
	var out=kitchen.finish(candidate,"test/1,1",m)
	var earned=kitchen.recipes["8005"][int(j.level)].profession
	ck(out.ok and out.profile[Cook.KEY].cuisine_xp["8"]==140+earned and out.profile[Cook.KEY].cuisine_xp["1"]==100 and int(out.profile[Cook.KEY].plates[-1].expires)==int(j.fresh_until),"in-memory forfeited invalid snapshot issues only base exact selected-cuisine XP and original expiry")
	finish()
func finish():
	print("COOKING_OFFICE_PROBE ",JSON.stringify({"passed":passed,"failed":fail,"actual_source":"200600 | 32 ranks | source tables + actual prior role","scope":"actual original source and negative qualification; positive rank arithmetic controlled only, no fake owned chef"}))
	quit(0 if fail.is_empty() else 1)
