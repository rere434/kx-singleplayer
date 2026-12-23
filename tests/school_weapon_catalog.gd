extends SceneTree
const W=preload("res://game/school_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var errors=[];var n=0
func ck(ok:bool,s:String):
	n+=1
	if not ok:errors.append(s);printerr("SCHOOL_WEAPON_FAIL ",s)
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME").simplify_path();var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-school-weapon-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not src.is_absolute_path():quit(2);return
	var role=Role.new();role.load_local(src);var b=Book.new();b.setup();var g=Growth.new().setup(b)
	var counts=[];var writer=func(_p):return {"ok":true}
	for i in range(2,7):
		var p=role.candidate(g,i,0,"验武").profile;var m=W.new()
		var ok=m.load_catalog(src,p);ck(ok,"actual original data for school "+str(i));counts.append(m.entries.size())
		if not ok:continue
		ck(m.entries.size()==(14 if i in [3,4] else 7),"actual original eligible shelf count")
		# Unit fixture money/balance; ordinary gameplay purchases independently tested.
		p.gold=500;p.wins=1;p.level=60
		var first=""
		for id in m.entries:
			var row=m.entries[id]
			ck(row.school==i and row.ready and row.level>=1 and row.required_skill>=1,"actual owned caste and item requirement "+id)
			if row.required_skill==1 and first=="":first=id
		m.select_item(first)
		var q=m.quote(p,"buy");ck(q.ok and m.commit(p,writer).ok,"source purchase via actual local table")
		q=m.quote(p,"wear");ck(q.ok and m.commit(p,writer).ok and W.mode(p,m.facts_for(first))==first,"wear actual item")
		ck(not m.quote(p,"buy").ok and not m.check_for(p,"420000","wear").ok,"duplicate purchase and foreign sword refused")
		var old=p.duplicate(true);q=m.quote(p,"train");ck(q.ok and m.commit(p,writer).ok and W.skill(p,m.entries[first].class,m.policy)==2 and int(p[W.RANK].wins_used)==1,"real source training step with one receipt")
		ck(not m.training_offer(p).ok,"same victory cannot be reused")
		var tampered=p.duplicate(true);tampered.created_role.school_id=1
		ck(W.mode(tampered,m.facts_for(first))=="" and W.hand(tampered)=="invalid","different fake role cannot borrow previous weapon")
	ck(counts==[7,14,14,7,7],"49 verified other-school rows")
	print("SCHOOL_WEAPON_CATALOG ",JSON.stringify({"checks":n,"errors":errors,"counts":counts}));quit(0 if errors.is_empty() else 1)
