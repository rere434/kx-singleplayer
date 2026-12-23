extends SceneTree
const Iron=preload("res://game/iron_weapon.gd")
const Role=preload("res://game/role_creation.gd")
var passed=0
var failed=[]
func ck(value,why):
	if value:passed+=1
	else:failed.append(why)
func put(path:String,value:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(value);f.close()
func _initialize():call_deferred("run")
func run():
	var base=OS.get_environment("KX_IRON_FIXTURE").simplify_path();var h=OS.get_environment("HOME").simplify_path()
	if not h.get_file().begins_with("kx-iron-guard-") or base!=h+"/limited" or not ProjectSettings.globalize_path(Iron.LOCAL).simplify_path().begins_with(h+"/"):quit(2);return
	var p={"level":1,"gold":40,"inventory":{},"created_role":{"version":Role.VERSION,"leader":0,"name":"试剑","starter_type":Role.TYPE_BY_SCHOOL[1],"school_id":1,"avatar":"player_0001"}}
	var service=Iron.new();ck(service.load_source(base),"source data are valid")
	var missing=base+"/no-data";ck(not Iron.new().load_source(missing),"missing root fails")
	var zero=p.duplicate(true);zero.gold=30;ck(not service.quote(zero,"buy").ok,"cannot borrow silver")
	var changed=p.duplicate(true);ck(service.quote(changed,"buy").ok,"valid quotation")
	changed.gold=39;ck(not service.commit(changed,func(_c):return {"ok":true}).ok and changed.inventory.is_empty(),"changed wallet blocks pending quote")
	ck(service.quote(p,"buy").ok,"valid source before change")
	var mpath=base+"/ini/weaponadjustbylook.ini";var data=FileAccess.get_file_as_string(mpath);put(mpath,data+"\n420000.1=420010\n")
	ck(not service.commit(p,func(_c):return {"ok":true}).ok and p.gold==40 and p.inventory.is_empty(),"changed mapping does not debit")
	ck(not service.load_source(base) and service.record.is_empty(),"ambiguous mapping disallows render or sale")
	put(mpath,data);ck(service.load_source(base),"original mapping restores eligibility")
	ck(service.quote(p,"buy").ok and not service.commit(p,func(_c):return {"ok":false}).ok and p.gold==40,"failed writer rolls back")
	ck(not service.commit(p,func(_c):return {"ok":true}).ok,"one-time confirmation")
	ck(service.quote(p,"buy").ok and service.commit(p,func(_c):return {"ok":true}).ok and p.gold==9 and p.inventory[Iron.ID]==1 and not p.has(Iron.KEY),"ordinary transaction")
	ck(not service.quote(p,"buy").ok,"owned not resold")
	ck(service.quote(p,"wear").ok and service.commit(p,func(_c):return {"ok":true}).ok and Iron.attack(219,p,service.record)==229,"standard % then flat")
	put(Iron.LOCAL,'{"apply_order":"flat_then_percent"}');ck(service.load_source(base) and Iron.attack(219,p,service.record)==230,"alternate explicit order")
	var healthy=p.duplicate(true);ck(service.equipped_state(p).code=="equipped" and not service.quote(p,"clear_invalid").ok,"healthy sword cannot use repair")
	put(Iron.LOCAL,'{"initial_sword_skill":0}');ck(service.equipped_state(p).code=="stale","changed local policy invalidates earlier facts");ck(service.load_source(base) and Iron.attack(219,p,service.record)==219 and Iron.mode(p,service.record)=="","skill gate, no stats or mesh")
	ck(service.equipped_state(p).code=="training","saved inactive iron does not pass travel gate")
	var orphan=p.duplicate(true);orphan.inventory.erase(Iron.ID);var pre=orphan.duplicate(true)
	ck(service.equipped_state(orphan).code=="inventory" and service.quote(orphan,"clear_invalid").ok,"missing item does not count as an empty slot")
	ck(not service.commit(orphan,func(_n):return {"ok":false}).ok and orphan==pre,"failed slot recovery changes nothing")
	service.quote(orphan,"clear_invalid");orphan.gold+=1;ck(not service.commit(orphan,func(_n):return {"ok":true}).ok and orphan[Iron.KEY]==Iron.ID,"other state changed after confirmation")
	service.quote(orphan,"clear_invalid");var expected=orphan.duplicate(true);expected[Iron.KEY]="";ck(service.commit(orphan,func(_n):return {"ok":true}).ok and orphan==expected,"clear only, never reissue missing item")
	var foreign=p.duplicate(true);foreign[Iron.KEY]="420010";ck(service.equipped_state(foreign).code=="unknown_slot" and not service.quote(foreign,"clear_invalid").ok,"unknown future equipment untouched")
	for bad in [12,false,null,{},[]]:
		foreign[Iron.KEY]=bad;ck(service.equipped_state(foreign).code=="unknown_slot" and not service.quote(foreign,"clear_invalid").ok,"wrong saved equipment type "+str(typeof(bad)))
	var gone=Iron.new();gone.load_source(missing);ck(gone.equipped_state(healthy).code=="source" and gone.equipped_state(orphan).code=="empty" and gone.equipped_state({}).ok,"corrupt/missing and intentionally empty distinguished")
	var old_inventory=healthy.inventory.duplicate(true);ck(gone.quote(healthy,"clear_invalid").ok and gone.commit(healthy,func(_n):return {"ok":true}).ok and healthy.inventory==old_inventory and healthy[Iron.KEY]=="","explicit repair permits clearing without original C3, retains item")
	ck(service.quote(p,"remove").ok and service.commit(p,func(_c):return {"ok":true}).ok and not service.quote(p,"wear").ok,"unequip allowed; insufficient training cannot re-equip")
	for x in ['{"initial_sword_skill":-1}','{"source_price":0}','{"apply_order":"none"}']:
		put(Iron.LOCAL,x);ck(not service.load_source(base) and service.record.is_empty(),"invalid override "+x)
	put(Iron.LOCAL,"{}");var tex=base+"/c3/weapon/420000.dds";put(tex,"not an original texture")
	ck(not service.load_source(base) and service.record.is_empty(),"invalid source texture")
	print("IRON_WEAPON_GUARD "+JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
