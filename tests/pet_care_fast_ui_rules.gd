extends SceneTree
## Actual source rows and existing real old pet identity; no real archive writes.
## The hygiene fixture has controlled inventory ONLY because no retained already
## held clean pill is known. Its real current dirt receipt remains unchanged.
const Care=preload("res://game/pet_care.gd")
const CareUI=preload("res://app/pet_care_window.gd")
const H=preload("res://game/pet_hygiene.gd")
const HUI=preload("res://app/pet_hygiene_window.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var n=0;var fail=[];var writes=0;var allowed=false
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:fail.append(msg);printerr("PET_CARE_FAST_UI_FAIL ",msg)
	return ok
func persist(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":allowed}
func done():
	print("PET_CARE_FAST_UI_RULES ",n-fail.size(),"/",n," ",fail);quit(0 if fail.is_empty() else 1)
func run():
	var src="";var care_path="";var hygiene_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--care-seed="):care_path=a.trim_prefix("--care-seed=")
		elif a.begins_with("--hygiene-seed="):hygiene_path=a.trim_prefix("--hygiene-seed=")
	var raw=FileAccess.get_file_as_bytes(care_path);var raw_h=FileAccess.get_file_as_bytes(hygiene_path)
	if not ck(src.is_absolute_path() and not raw.is_empty() and not raw_h.is_empty(),"actual local source and prior played snapshots"):done();return
	var l=Birth.new();l.open(src)
	var a=JSON.parse_string(raw.get_string_from_utf8()).profile;var a0=a.duplicate(true);var key="hatched_1";var sku="1100016"
	var w=CareUI.new();root.add_child(w);w.open(a,key,src,persist,null,l)
	if not ck(a.inventory.get(sku)==1 and a.pets[key].loyalty==80 and l.inspect(a.pets[key]).ok and w.bound_uid==a.pets[key].birth6.uid and not w.use[sku].disabled and not w.approve.visible,"real already acquired loyalty pill and actual bound birth, direct text and no redundant confirm"):w.free();done();return
	ck(a==a0 and writes==0,"opening and visible label do not consume")
	a.pets[key].birth6.uid="different";w.use[sku].pressed.emit();ck(writes==0,"replaced identity rejected before quote");a.clear();a.merge(a0.duplicate(true),true);w.refresh()
	w.use[sku].pressed.emit()
	ck(writes==1 and a==a0 and not w.approve.visible,"real service rejected write, keeps existing owned pill and loyalty")
	allowed=true;w.use[sku].pressed.emit()
	var expected=a0.duplicate(true);expected.inventory.erase(sku);expected.pets[key].loyalty=100
	if not ck(writes==2 and a==expected and not w.approve.visible,"one ordinary use invokes exactly existing original +30 clamped at 100 and removes one pill; peer and silver unchanged"):w.free();done();return
	w.approve.pressed.emit();w.use[sku].pressed.emit();ck(writes==2 and a==expected,"stale confirmation and empty/full candidate cannot consume")
	# Independent low-price existing provision action (memory only).
	var q=w.service.check(a,key,"1100014","buy");var b=a.duplicate(true);w.purchase["1100014"].pressed.emit()
	ck(q.ok and writes==3 and a.gold==b.gold-q.price and int(a.inventory.get("1100014",0))==int(b.inventory.get("1100014",0))+1 and a.pets==b.pets,"one price-visible low-price ordinary purchase, existing exact rule only")
	w.close();await process_frame
	var h=JSON.parse_string(raw_h.get_string_from_utf8()).profile;var original=h.duplicate(true);key="starter";var dirty=H.observe(h.pets[key])
	var source_inventory=h.inventory.duplicate(true)
	if not ck(dirty.ok and dirty.known and dirty.value==2000 and l.inspect(h.pets[key]).ok and ["1100011","1100012","1100013"].all(func(i):return int(source_inventory.get(i,0))==0),"actual previously accumulated dirt, no falsely claimed held real pill"):done();return
	# Controlled unit fixture only; no written content or actual acquisition.
	for i in ["1100011","1100012","1100013"]:h.inventory[i]=1
	var h0=h.duplicate(true);var x=HUI.new();root.add_child(x);x.open(h,key,src,l,persist,null)
	if not ck(x.service.items.size()==3 and not x.buttons["1100011"].disabled and not x.approve.visible and x.bound_uid==h.pets[key].birth6.uid,"native item source and actual identity, mock inventory for UI guard only"):x.free();done();return
	x.buttons["1100013"].pressed.emit();ck(x.approve.visible and not x.quote.is_empty() and h==h0 and writes==3,"unproven third-grade recipe's valuable held item still reviewed once, no consumption on selection")
	x.cancel_btn.pressed.emit();ck(h==h0 and writes==3 and not x.approve.visible,"cancel rare pill retains all")
	h.pets[key].birth6.uid="different";x.buttons["1100011"].pressed.emit();ck(writes==3,"replaced birth cannot use original pill");h.clear();h.merge(h0.duplicate(true),true);x.refresh()
	allowed=false;x.buttons["1100011"].pressed.emit();ck(writes==4 and h==h0,"actual write refusal keeps original dirt, pill and UID")
	allowed=true;x.buttons["1100011"].pressed.emit()
	var first=H.observe(h.pets[key]);var post=h.duplicate(true)
	if not ck(writes==5 and first.ok and first.value==1000 and not h.inventory.has("1100011") and h.pets[key][H.FIELD].pills.get("1100011",0)==int(h0.pets[key][H.FIELD].pills.get("1100011",0))+1 and not x.approve.visible,"ordinary actual source 1000-dose UI direct, no redundant confirmation (controlled inventory)"):x.free();done();return
	x.approve.pressed.emit();ck(writes==5 and h==post,"obsolete confirm cannot double use")
	x.buttons["1100012"].pressed.emit();var end=H.observe(h.pets[key])
	ck(writes==6 and end.ok and end.value==0 and not h.inventory.has("1100012") and h.inventory.get("1100013")==1 and h.pets[key][H.FIELD].added==h0.pets[key][H.FIELD].added and h.pets[key][H.FIELD].cleansed==int(h0.pets[key][H.FIELD].cleansed)+2000,"second ordinary source 2000-dose clamps the remaining actual 1000, no extra effects")
	post=h.duplicate(true);x.buttons["1100013"].pressed.emit();ck(writes==6 and h==post and x.buttons["1100013"].disabled,"clean condition rejects wasting rare pill")
	var exact=h0.duplicate(true);exact.inventory=h.inventory;exact.pets[key]=h.pets[key]
	ck(h==exact and h.pets[key].birth6==original.pets[key].birth6 and h.gold==original.gold and h.wins==original.wins,"controlled candidate only changes allowed inventory and owner's actual hygiene value, not real progress")
	x.free()
	ck(FileAccess.get_file_as_bytes(care_path)==raw and FileAccess.get_file_as_bytes(hygiene_path)==raw_h,"original played inputs byte-identical; all writes in-memory")
	done()
