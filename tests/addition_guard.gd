extends SceneTree
const Add=preload("res://game/addition_smith.gd")
const Src=preload("res://game/addition_source.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var n=0;var errors=[]
func ck(v:bool,s:String):
	n+=1
	if not v:errors.append(s);printerr("ADDITION_FAIL ",s)
func _initialize():call_deferred("run")
func put(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func transact(s,p,op:String,id:String,writer:Callable)->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,writer).ok
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-addition-host-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var fixture=ProjectSettings.globalize_path("user://addition_fixture")
	for parts in Src.Paths+[["ini","EquipConvert.ini"],["ini","EquipImprove.dat"]]:
		var rel="/".join(parts);var target=fixture.path_join(rel);DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		ck(DirAccess.copy_absolute(external.path_join(rel),target)==OK,"temporary plain fixture "+rel)
	put(Add.LOCAL,'{"max_rank":3}'.to_utf8_buffer())
	var s=Add.new()
	if not s.setup(fixture):printerr(s.facts.error);quit(3);return
	ck(s.facts.rows.size()==85,"85 real accessory variants through source families")
	var book=Book.new();book.setup();book.load_accessories(fixture);book.load_quality(fixture);book.load_additions(fixture)
	var role=Role.new();role.load_local(external);var p=role.candidate(Growth.new().setup(book),1,0,"追加").profile
	p.level=50;p.gold=700;p.inventory={"121000":2};p.equipment_slots={"wrist":"121000"}
	var writer=func(_p):return {"ok":true}
	var raw=p.duplicate(true);raw.inventory[State.STONE]=1;ck(not s.quote(raw,"add","121000").ok,"unqualified generic material is not +1")
	for i in 9:
		if not transact(s,p,"buy","",writer) or not transact(s,p,"open","",writer) or not transact(s,p,"add","121000",writer):ck(false,"actual separate material flow "+str(i));break
	ck(State.record(p,"121000").rank==3 and State.record(p,"121000").points==0 and int(p.inventory["121000"])==2 and int(p.gold)==304,"all nine stones reach +3; preserve two counts")
	var stats=Gear.apply_stats(p,book.catalog.items,[1000,100,200])
	ck(stats[2]==241 and not s.quote(p,"add","121000").ok and State.protected_id(p,"121000"),"exact single marked bonus and capped state")
	var other=p.duplicate(true);other.inventory["121001"]=1;other[State.KEY].pieces["121001"]={"uid":2,"rank":1,"points":0};other[State.KEY].next=3
	ck(State.move_issue(other,"121000","121001")!="" and not State.transfer_marker(other,"121000","121001"),"two marked IDs cannot merge")
	var plain=p.duplicate(true);plain.erase(State.KEY);ck(Gear.apply_stats(plain,book.catalog.items,[1000,100,200])[2]==209,"excluding independent overlay yields only ordinary twin stats")
	var old=p.duplicate(true);var q=s.quote(p,"buy");var file=fixture.path_join("ini/ItemAdd.ini");var original=FileAccess.get_file_as_bytes(file)
	var altered=original.duplicate();altered.append_array("\n121000 1 0 0 3 0 0 0 0 3 0 0 0 0 0\n".to_utf8_buffer());put(file,altered)
	ck(q.ok and not s.commit(p,q.token,writer).ok and p==old,"source mutation after quote rejects payment")
	ck(s.setup(fixture) and not s.facts.has("121000") and not s.facts.has("121001") and s.facts.has("120000") and s.facts.transfer_issue(p,"121000","121010")!="","duplicate bonus ID safely closes only affected family/transfer")
	put(file,original);ck(s.setup(fixture),"source restored")
	put(Add.LOCAL,'{"enabled":false}'.to_utf8_buffer());ck(not s.quote(p,"buy").ok and State.record(p,"121000").rank==3,"disabled purchases do not erase existing enhancement")
	put(Add.LOCAL,'{"pack_silver":1,"points_per_stone":99}'.to_utf8_buffer());ck(Add.config().is_empty(),"illegal progress multiplier rejected")
	print("ADDITION_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
