extends SceneTree
const Smith=preload("res://game/socket_smith.gd")
const Src=preload("res://game/socket_source.gd")
const State=preload("res://game/addition_state.gd")
const Quality=preload("res://game/quality_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var errors=[];var n=0
func ck(v:bool,msg:String):
	n+=1
	if not v:errors.append(msg);printerr("SOCKET_FAIL ",msg)
func _initialize():call_deferred("run")
func transaction(s,p,op:String,id:String,writer:Callable)->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,writer).ok
func put(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-socket-host-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://socket_fixture")
	for parts in Src.FILES+[["ini","EquipConvert.ini"],["ini","EquipImprove.dat"]]:
		var rel="/".join(parts);var dest=src.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"temporary copy "+rel)
	var s=Smith.new()
	if not s.setup(src):printerr(s.facts.error);quit(3);return
	ck(s.facts.items.size()==85 and s.facts.materials[State.MANA_GEM].mp==250,"actual source zero holes and official mana")
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src)
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(b);var p=role.candidate(g,1,0,"验孔").profile
	p.level=50;p.gold=1000;p.inventory={"121000":2};p.equipment_slots={"wrist":"121000"}
	var writer=func(_p):return {"ok":true}
	var old=p.duplicate(true);old.inventory[State.DRILL]=1
	ck(not s.quote(old,"open","121000").ok,"old unqualified material cannot be consumed as tool")
	ck(Gear.apply_stats(p,b.catalog.items,[1000,100,200])[1]==100 and not p.has(State.KEY),"old profile zero sockets and unchanged mana")
	ck(transaction(s,p,"buy_drill","",writer) and transaction(s,p,"buy_gem","",writer) and not s.quote(p,"inlay","121000").ok,"true acquired materials yet no assumed open hole")
	ck(transaction(s,p,"open","121000",writer) and int(State.record(p,"121000").rank)==0 and int(State.record(p,"121000").socket.holes)==1 and Gear.apply_stats(p,b.catalog.items,[1000,100,200])[1]==100,"socket-only marked UID, empty first hole no bonus")
	ck(not s.quote(p,"open","121000").ok,"second hole unsupported")
	ck(transaction(s,p,"inlay","121000",writer) and Gear.apply_stats(p,b.catalog.items,[1000,100,200])[1]==350 and p.inventory["121000"]==2 and State.protected_id(p,"121000"),"actual one gem on one UID not both stack members")
	ck(transaction(s,p,"buy_gem","",writer) and not s.quote(p,"inlay","121000").ok and p.inventory.get(State.MANA_GEM)==1,"occupied hole refuses second gem and preserves spare")
	ck(not s.quote(p,"remove","121000").ok,"no invented stone return")
	var before=p.duplicate(true);var sim=p.duplicate(true);sim.erase(State.KEY)
	ck(Gear.apply_stats(sim,b.catalog.items,[1000,100,200])[1]==100,"independent role snapshot ordinary copy no main UID gem")
	var improve=Quality.new().setup(b.quality_source)
	p.inventory["8003013"]=1
	var q=improve.quote(p,"mend","121000")
	ck(q.ok and improve.commit(p,q.token,writer).ok and State.record(p,"121001").socket.gem==State.MANA_GEM and State.record(p,"121000").is_empty() and p.inventory["121000"]==1,"socket-only marker migrates through true grade despite absent ItemAdd fixture")
	ck(transaction(s,p,"buy_drill","",writer) and transaction(s,p,"open","121000",writer),"can target second actual white twin now independent")
	p.inventory["8003013"]=1;before=p.duplicate(true)
	ck(not improve.quote(p,"mend","121000").ok and p==before and State.record(p,"121001").uid!=State.record(p,"121000").uid,"destination has another marked UID; neither consumed or merged")
	var broken=p.duplicate(true);broken[State.KEY].pieces["121001"].socket.holes=2
	ck(State.inspect(broken).is_empty() and not s.quote(broken,"buy_drill").ok,"malformed second hole fails closed")
	q=s.quote(p,"buy_drill");var path=src.path_join("ini/sdb_tsv/ItemType.tsv");var raw=FileAccess.get_file_as_bytes(path)
	var altered=raw.duplicate();altered.append_array("\n8001019\tinvalid\n".to_utf8_buffer());put(path,altered)
	ck(q.ok and not s.commit(p,q.token,writer).ok and p==before,"changed original source refuses debit")
	ck(not s.setup(src) and not b.load_sockets(src) and not b.catalog.items["121001"].has("socket_mana"),"duplicate gem disables rules and clears stale catalog; original marker retained")
	put(path,raw);ck(s.setup(src) and b.load_sockets(src),"original fixture restored")
	put(Smith.LOCAL,'{"enabled":false}'.to_utf8_buffer());ck(not s.quote(p,"buy_gem").ok and Gear.apply_stats(p,b.catalog.items,[1000,100,200])[1]==350,"disable future socket actions without stripping worn gem")
	put(Smith.LOCAL,'{"gem_silver":0}'.to_utf8_buffer());ck(Smith.settings().is_empty(),"illegal free gem price rejected")
	print("SOCKET_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
