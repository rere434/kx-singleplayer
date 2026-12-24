extends SceneTree
const UI=preload("res://app/egg_direct_window.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var passed=0;var failures=[];var writes=0
func _initialize():call_deferred("run")
func ck(ok,why):
	if ok:passed+=1
	else:failures.append(why)
	return ok
func did_write(_c):writes+=1;return {"ok":false}
func choose(w,id):
	for i in w.selection.item_count:
		if w.selection.get_item_metadata(i)==id:
			w.selection.select(i);w.selection.item_selected.emit(i);return true
	return false
func finish():print("BATCH_QTY_UI ",JSON.stringify({"passed":passed,"failed":failures,"writes":writes}));quit(0 if failures.is_empty() else 1)
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var births=Birth.new()
	if not ck(births.open(src,"").ok and FileAccess.file_exists(seed),"requires real source and unchanged earned profile"):finish();return
	var hash0=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var w=UI.new();root.add_child(w);w.open(p,src,births,did_write)
	if not ck(w.presets.size()==4 and w.presets[0].disabled and choose(w,"10100800"),"four original quick amounts and no default charged selection"):w.free();finish();return
	w.presets[10].pressed.emit();ck(w.quantity.value==10 and w.quote.is_empty(),"10 requests exactly 10 without charging")
	w.presets[5].pressed.emit();ck(w.quantity.value==5,"5 requests exactly five")
	w.presets[2].pressed.emit();w.preview.pressed.emit()
	ck(w.quantity.value==2 and w.quote.get("count")==2 and w.quote.get("total")==6,"2 correctly quotes two red knives @3")
	w.presets[0].pressed.emit();ck(w.quantity.value==10 and w.quote.is_empty(),"all respects default ten within 43 spirit, invalidating old preview")
	choose(w,"10403100");ck(w.presets[10].disabled and w.presets[5].disabled and not w.presets[2].disabled,"insufficient shortcuts disabled when item at 10 costs more")
	w.presets[0].pressed.emit();w.preview.pressed.emit();ck(w.quantity.value==4 and w.quote.total==40,"all only fills affordable four @10")
	w.cancel.pressed.emit();ck(writes==0 and w.quote.is_empty() and FileAccess.get_sha256(seed)==hash0,"opening, entering amounts and cancelling did not write")
	w.free();finish()
