extends SceneTree
const FX=preload("res://app/capture_source_cursor.gd")
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=1:quit(2);return
	var x=FX.new();root.add_child(x);var good=x.configure(args[0]);var ok={}
	ok["true source frames and shortcut"]=good.get("ready",false) and good.shortcut and x.refs.size()==3
	ok["3 distinct lasso pixel buffers"]=x.sprites.size()==3 and x.sprites[0].get_image().get_data()!=x.sprites[1].get_image().get_data() and x.sprites[1].get_image().get_data()!=x.sprites[2].get_image().get_data()
	ok["source art size 32x32"]=x.sprites.size()==3 and x.sprites.all(func(t):return t.get_size()==Vector2(32,32))
	ok["same section twice refused"]=FX.section_lines("[catch]\nFrame0=a\n[CATCH]\nFrame1=b", "catch").is_empty()
	ok["duplicate frame refused"]=FX.section_lines("[catch]\nFrame0=a\nframe0=b","catch").is_empty()
	ok["source reroot loses all art and key"]=not x.configure("user://no-cursor").ready and not x.source_alt_g and x.refs.is_empty() and x.sprites.is_empty()
	x.free();print("KX_CAPTURE_CURSOR ",JSON.stringify(ok));quit(1 if false in ok.values() else 0)
