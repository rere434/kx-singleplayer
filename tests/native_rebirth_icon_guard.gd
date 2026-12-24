extends SceneTree
const R=preload("res://runtime/native_rebirth_icon.gd")
const Page=preload("res://app/local_rebirth_page.gd")
const Recovery=preload("res://game/local_rebirth.gd")
func _initialize():call_deferred("run")
func run():
	var root_="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var raw=FileAccess.get_file_as_bytes(path);var p=JSON.parse_string(raw.get_string_from_utf8()).profile
	var q=R.read_exact(root_);var missing=R.read_exact("/nonexistent")
	var ok=q.ok and q.rel==R.REL and q.gui==Rect2i(147,282,22,22) and q.image_px==Vector2i(32,32) and q.used_rect==Rect2i(0,0,23,23) and q.texture.get_size()==Vector2(23,23) and q.sha=="fdc769a8969b1bf7d183d486ee1fe9f8f392371439eaa3d7cb2019b25ba7a3d3" and not missing.ok
	var page=Page.new();root.add_child(page);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);page.setup(p,root_,Callable(),true)
	await process_frame;await process_frame
	var node=page.find_child("OriginalRebirthMarker",true,false);var state=Recovery.status(p,root_)
	var actual_ui=state.ok and state.active.level==4 and state.active.battles.size()==3 and is_instance_valid(node) and node.texture!=null and node.custom_minimum_size==Vector2(22,22) and node.texture.get_size()==Vector2(23,23) and FileAccess.get_file_as_bytes(path)==raw
	print("NATIVE_REBIRTH_ICON ",JSON.stringify({"ok":ok,"source":q.get("rel"),"sha":q.get("sha"),"gui":str(q.get("gui")),"crop":str(q.get("used_rect")),"missing_rejected":not missing.ok,"actual_active_page":actual_ui,"state_level":state.get("active",{}).get("level",-1)}))
	page.free();quit(0 if ok and actual_ui else 1)
