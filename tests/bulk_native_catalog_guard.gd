extends SceneTree
const C=preload("res://quests/bulk_native/catalog.gd")
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var c=C.new()
	if not c.prepare(a[0]):printerr("BULK_CATALOG_FAIL ",c.why);quit(1);return
	var data={};var blockers={};var mapped={}
	for id in c.rows:
		var r=c.rows[id]
		if r.blocked.is_empty():data[id]={"type":r.type,"kind":r.kind,"previous":r.previous,"start":r.start.physical,"end":r.end.physical,"closed":r.canaccept,"id":id}
		for gap in r.blocked:blockers[gap]=int(blockers.get(gap,0))+1
		if id in ["3548","3549","3550","3553","3600","3603","3606","3607","6175","6133"]:mapped[id]=r.blocked
	print("BULK_CATALOG ",JSON.stringify({"summary":c.summary,"default_ready":data,"blockers":blockers,"old":mapped}))
	quit(0 if c.current() else 1)
