extends SceneTree
const Role=preload("res://game/role_creation.gd")
func _initialize():
	var source=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	var role=Role.new()
	var ok=role.load_local(source).get("ok")==true and role.schools.size()==6 and role.diagnostics.available==6 and role.diagnostics.schools.size()==6
	for k in role.diagnostics.schools:
		var r=role.diagnostics.schools[k]
		ok=ok and r.issues.is_empty() and r.face.status=="ok" and r.actual_type==r.expected_type and not r.face.has("texture")
	var text_=role.report_text()
	ok=ok and source!="" and not text_.contains(source) and not text_.contains("created_role")
	var bad=Role.new()
	bad.load_local(source.path_join("__kx_nonexistent_diagnostic_fixture"))
	ok=ok and bad.schools.is_empty() and bad.diagnostics.schools.size()==6 and bad.diagnostics.files["ini/EudemonType.ini"].status=="missing_or_ambiguous"
	for k in bad.diagnostics.schools:ok=ok and bad.diagnostics.schools[k].issues.size()>=5
	print("ROLE_CREATION_DIAG ",JSON.stringify({"real_available":role.schools.size(),"missing_available":bad.schools.size(),"safe_report":not text_.contains(source),"passed":ok}))
	quit(0 if ok else 1)
