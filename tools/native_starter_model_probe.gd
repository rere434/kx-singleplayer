extends SceneTree
const Native=preload("res://units/native_starter_models.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		print("NATIVE_STARTER_MODEL_PROBE "+JSON.stringify({"error":"required one local asset root argument"}));quit(2);return
	var rows={};var ok=0
	for look in Native.SPEC:
		var q=Native.verify_native(args[0],look)
		if q.get("texture_px") is Vector2i:q.texture_px=[q.texture_px.x,q.texture_px.y]
		rows[look]=q
		if q.ok:ok+=1
	print("NATIVE_STARTER_MODEL_PROBE "+JSON.stringify({"schema":"kx.native-starter-model-probe/1","ready":ok,"total":Native.SPEC.size(),"native":rows}))
	quit(0 if ok==Native.SPEC.size() else 1)
