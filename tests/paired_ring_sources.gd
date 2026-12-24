extends "res://tests/paired_ear_sources.gd"
func verified(rows,registered,edges)->bool:
	var q=Q.new();q.items=source.items;q.snapshots=source.snapshots;q.read_ring_exchange(db,rows,registered,{"140034":1,"141034":1},edges)
	return q.converted.has("141034")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
	db.root_path=path;var b=Gear.read_external(path)
	if not b.ok or not source.load_local(path,b.items,false,false):quit(2);return
	var files=source.snapshots;var f=FileAccess.open(files[2].path,FileAccess.READ);var head=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t")
	while not f.eof_reached():
		var line=f.get_line();var id=line.get_slice("\t",0)
		if id not in ["140034","141030","141031","141032","141033","141034","161000"]:continue
		var a=line.split("\t",true);var r={}
		if a.size()!=head.size():quit(2);return
		for j in head.size():r[head[j]]=a[j]
		facts[id]=r
	for line in FileAccess.get_file_as_bytes(files[3].path).get_string_from_ascii().split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()==18 and facts.has(a[0]):sig[a[0]]=a
	var edges={"140034":"141034","141034":"140034"}
	cases.native=verified(facts,sig,edges) and source.converted["141034"].paired_secondary=="spd"
	cases.no_white_sale=not source.supports("141030") and source.target("141033")=="141034" and "141034" not in Gear.IDS
	var bad=facts.duplicate(true);bad.erase("161000");cases.missing_native_speed_witness=not verified(bad,sig,edges)
	bad=facts.duplicate(true);bad["161000"].unAttrPercentAdd_1="2";cases.ambiguous_witness=not verified(bad,sig,edges)
	bad=facts.duplicate(true);bad["141034"].unAttrPercentAdd_1="38";cases.no_mixed_mp=not verified(bad,sig,edges)
	bad=facts.duplicate(true);bad["141034"].unAttrValueAdd_7="0";cases.no_false_scaled_speed=not verified(bad,sig,edges)
	bad=facts.duplicate(true);bad["141031"].ucRequiredSex="1";cases.same_role_required=not verified(bad,sig,edges)
	cases.missing_reverse=not verified(facts,sig,{"140034":"141034"})
	var book=preload("res://rules/rule_book.gd").new();book.setup();book.load_accessories(path);book.load_quality(path);book.load_additions(path);book.load_sockets(path);book.load_durability(path);book.armor.load_local(path)
	var smith=preload("res://game/equipment_convert_smith.gd").new();cases.original_pair=smith.setup(path,book) and smith.live_pair("140034")=="141034" and smith.live_pair("141034")=="140034"
	smith.cfg.allow_native_ring_variant=false
	cases.config_blocks_only_inbound=smith.live_pair("140034")=="" and smith.live_pair("141034")=="140034" and smith.live_pair("150024")=="151024"
	cases.ring_append_not_mp=book.addition_source.row("141034").bonus["9"]==[30,40] and book.addition_source.row("151024").bonus["9"]==[0,33,0,0,59,0]
	var r=book.catalog.items["141034"];var sample={"equipment_slots":{"ring":"141034"},"inventory":{"141034":1},"level":52}
	cases.base_only=Gear.speed_parts(sample,book.catalog.items)==[38,40] and Gear.apply_stats(sample,book.catalog.items,[100,100,100])==[100,100,100]
	var armor=preload("res://game/local_loadout.gd").new()
	cases.speed_pool=armor.stats(sample,33,101,null,Gear.speed_parts(sample,book.catalog.items))==[33,179] and armor.stats(sample,33,101)==[33,101]
	sample.level=51;cases.underlevel_zero=Gear.speed_parts(sample,book.catalog.items)==[0,0]
	var errors=[]
	for k in cases:
		if not cases[k]:errors.append(k)
	print("PAIRED_RING_SOURCE ",JSON.stringify({"passed":cases.size()-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
