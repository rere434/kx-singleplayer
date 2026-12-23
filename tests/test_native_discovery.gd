extends SceneTree
const Catalog=preload("res://game/native_roster_discovery.gd")
const Page=preload("res://app/native_roster_browser.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
var n:=0;var failures:Array=[];var dispatched:Array=[]
var slowest_us:=0;var slowest_stage:=""
func ck(v:bool,s:String):
	n+=1
	if not v:failures.append(s);push_error(s)
func pump(c):
	var limit=Time.get_ticks_msec()+30000
	while not c.paused and c.phase in ["types","monsters","verify"] and Time.get_ticks_msec()<limit:
		var t=Time.get_ticks_usec();var pre=str([c.phase,c._job.get("stage",""),c._job.get("cursor",0),c._job.get("look","")]);c.step(5);var elapsed=Time.get_ticks_usec()-t
		if elapsed>slowest_us:slowest_us=elapsed;slowest_stage=pre
	ck(c.phase=="ready","scan reached ready "+str(c.summary()))
func _initialize():run.call_deferred()
func _put(path:String,text:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(text)
func _cp(src:String,dest:String):
	var f=FileAccess.open(dest,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(src))
func fake_type(id:String,nm:String,look:String,second:String="",sk:String="0")->String:
	var a=PackedStringArray();a.resize(81);a.fill("0");a[0]=id;a[1]=nm;a[77]=sk;a[79]=look;a[80]=second if second!="" else look;return "\t".join(a)
func _done(s:Dictionary={}):
	s.merge({"tests":n,"failures":failures,"slowest_stage":slowest_stage,"slowest_step_ms":snappedf(slowest_us/1000.0,.1)})
	print("NATIVE_DISCOVERY ",JSON.stringify(s));quit(0 if failures.is_empty() else 1)
func run():
	var rt="";for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):rt=arg.trim_prefix("--asset-root=")
	var dir=OS.get_environment("KX_DISCOVERY_TMP")
	if dir=="" or not dir.get_file().begins_with("kx-native-discovery-"):print("Run via tests/native_discovery.sh; isolated storage required.");quit(2);return
	if rt=="":ck(not Catalog.new().begin("").ok,"empty root refused");_done();return
	var c=Catalog.new();ck(c.begin(rt).ok,"initial source")
	ck(c.phase=="types" and c.checked.is_empty(),"opening does not eagerly check models")
	c.step(1);c.cancel();var p=c.summary();c.step(20);ck(c.summary()==p,"cancel pauses even while indexing");c.resume();pump(c)
	ck(c.summary().types==900 and c.summary().declared_looks==459 and c.summary().linked_types==672 and c.summary().linked_looks==319,"real full-table census")
	ck(c.summary().local_dirs==10 and c.summary().local_types==33 and c.summary().local_linked==21 and c.summary().checked==0,"10 folders ≠ 33 matching types ≠ 21 joined rows")
	ck(c.enqueue("400") and not c.enqueue("400"),"one selected group; no duplicate work")
	pump(c);ck(c.summary().checked==1 and c.summary().battle_looks==1 and c.summary().battle_types==2,"sea lion grouped +2 same-look variants")
	ck(c.enqueue_batch(4)==4,"bounded four");c.cancel();p=c.summary();c.step(20);ck(c.summary()==p,"pause verifier");c.resume();pump(c)
	ck(c.summary().checked==5,"only five checked after initial + batch")
	c.enqueue_batch(32);pump(c);var actual=c.summary()
	ck(actual.checked==10 and actual.renderable==10 and actual.battle_looks==9 and actual.battle_types==19 and actual.missing_actions==1 and actual.local_types==actual.battle_types+2+12,"complete actual sample totals")
	var quarantined=c.local_groups["100"]
	ck(quarantined.renderable and not quarantined.can_battle and "cast" in quarantined.missing and quarantined.types.size()==14 and quarantined.linked.size()==2 and not quarantined.reasons.is_empty(),"100 is previewable but quarantined")
	ck(c.variants("101").size()==5 and c.variants("480").size()==2 and c.groups().size()==10,"default merge; identities individually inspectable")
	var book=Book.new();ck(book.setup().ok and book.load_accessories(rt).get("count")==17,"real expanded accessory catalog")
	var growth=Growth.new().setup(book);var profile=growth.new_profile();profile.level=100;profile.inventory["140030"]=1
	ck(growth.equip(profile,"140030").ok,"non-legacy ring equipped with a real source row")
	var baseline=Sim.new().setup(book);baseline.start(profile,303);var base_hero=baseline.units.hero1.duplicate(true);var preserve=profile.duplicate(true)
	var chosen=c.make_battle(book,profile,["841100","420100"],303)
	ck(chosen.ok and chosen.sim.units.enemy1.name=="烟魔老道" and chosen.sim.units.enemy2.name=="海狮","not in the quick-nine list; actual variant battle")
	if chosen.ok:
		ck(chosen.sim.units.hero1.atk==base_hero.atk and chosen.sim.units.hero1.max_hp==base_hero.max_hp and chosen.sim.units.hero1.max_mp==base_hero.max_mp,"expanded ring carried into duel, no gear modifiers lost")
		var naked=profile.duplicate(true);naked.equipment_slots={};var other=Sim.new().setup(book);other.start(naked,303)
		ck(other.units.hero1.atk<base_hero.atk,"comparison really exercised equipped attack increase")
		while chosen.sim.result=="":chosen.sim.auto_step()
		ck(chosen.sim.result=="win" and not growth.claim_reward(profile,chosen.sim.snapshot()).ok and profile==preserve,"duel victory cannot pay or change real profile")
	ck(not c.make_battle(book,profile,["841100","200110"]).ok,"same-look pair refused")
	var warm=Catalog.new();warm.begin(rt);pump(warm);warm.enqueue_batch(32);pump(warm);ck(warm.summary().cached==10 and warm.summary().verified==0 and warm.summary().battle_types==19,"fresh open validates actual fingerprints then reuses 10")
	# Synthetic *type ID/directory assignment* with genuine local test input; copies only to throwaway private temporary root.
	var fixture=dir.path_join("example");DirAccess.make_dir_recursive_absolute(fixture.path_join("ini"))
	for pair in [["3001","400"],["3002","480"]]:
		var target=fixture.path_join("c3/monster/"+pair[0]);DirAccess.make_dir_recursive_absolute(target)
		for f in ["1.c3","1.dds","100.c3","110.c3","120.c3","401.c3","320.c3","330.c3","520.c3"]:
			_cp(rt.path_join("c3/monster/"+pair[1]+"/"+f),target.path_join(f))
	var ini=[fake_type("9900100","化名甲","3001"),fake_type("9900101","化名乙","3002"),fake_type("9900102","其他外观字段","3002","3001"),fake_type("9900103","重号甲","3002"),fake_type("9900103","重号乙","3002")]
	_put(fixture.path_join("ini/EudemonType.ini"),"\n".join(ini)+"\n");_put(fixture.path_join("ini/monstertype.ini"),"1 甲 9900100\n2 乙 9900101\n3 丙 9900102\n4 丁 9900103\n")
	var extra=Catalog.new();extra.begin(fixture);pump(extra);extra.enqueue_batch(4);pump(extra)
	ck(extra.rows.has("9900100") and extra.groups().size()==2 and extra.rows["9900100"].avatar=="monster_3001","new 7-digit type / 4-digit model auto-resolves; no hardcoded name list")
	var newbattle=extra.make_battle(book,profile,["9900100","9900101"],412)
	ck(newbattle.ok and newbattle.avatars.enemy1=="monster_3001" and newbattle.avatars.enemy2=="monster_3002","two automatic newly provided 7-digit roles really enter as distinct 4-digit appearances")
	ck(not extra.rows.has("9900103") and not extra.rows.has("9900102"),"duplicate / differing two looks never promoted")
	# UnitAvatar uses the exact new directory name rather than padding or truncating.
	var av=preload("res://units/unit_avatar.gd").new();root.add_child(av)
	ck(av.configure(fixture,"monster_3001","attack") and av.info().frames>1,"4-digit native model really loads")
	ck(not av.configure(fixture,"monster_+123","idle") and not av.configure(fixture,"monster_1/2","idle"),"no sign or path syntax in directory ID");av.free()
	# Change same size raw bytes on purpose; a metadata-only cache would wrongly allow the old animation.
	var clipfile=fixture.path_join("c3/monster/3001/401.c3")
	var raw=FileAccess.get_file_as_bytes(clipfile);raw[0]=0;var ff=FileAccess.open(clipfile,FileAccess.WRITE);ff.store_buffer(raw);ff=null
	var changed=Catalog.new();changed.begin(fixture);pump(changed);changed.enqueue_batch(4);pump(changed)
	ck(changed.summary().cached==1 and changed.summary().verified==1 and not changed.rows.has("9900100") and "attack" in changed.local_groups["3001"].missing,"only changed content reverified even at identical length")
	var page=Page.new();root.size=Vector2i(1280,760);root.add_child(page);page.setup(rt)
	ck(not page.started and page.groups.item_count==0 and page.btn_duel.disabled,"UI opt in, no scan on entry")
	page.btn_open.pressed.emit();pump(page.pool);page._refresh(true)
	ck(page.groups.item_count==10 and page.pool.checked.size()==0,"UI groups 10 rather than showing 33 independent models")
	for pair in [["101","841100"],["400","420100"]]:
		page._select(pair[0]);page.btn_check.pressed.emit();pump(page.pool);page._refresh(true);page._select(pair[0])
		ck(page.preview.visible and page.preview.unit_id=="monster_"+pair[0],"actual preview "+pair[0])
		for i in page.variants.item_count:
			if str(page.variants.get_item_metadata(i))==pair[1]:page.variants.select(i);page._variant();break
		page._assign(0 if pair[0]=="101" else 1)
	page.duel_requested.connect(func(k,ids):dispatched=[k,ids]);page.btn_duel.pressed.emit()
	ck(dispatched.size()==2 and dispatched[0]==page.pool and dispatched[1]==["841100","420100"],"UI hands live catalog+chosen variants to host")
	page.free();_done({"actual":actual,"first_variant_atk":base_hero.atk})
