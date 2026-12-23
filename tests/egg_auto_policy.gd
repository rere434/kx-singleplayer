extends SceneTree
## One deliberately fictional egg/species in an isolated TEST source. Geometry is the
## legitimate existing look400 solely to exercise real skin, seven motions and codec gates.
const Hatch=preload("res://game/egg_hatch.gd")
const Index=preload("res://game/egg_catalog.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const SID="98765432"
const EGG="908070601"
var checks={};var now=50000;var writes=0;var saved={};var real="";var fixture="";var facts={}
func ck(k:String,v:bool)->bool:
	checks[k]=v
	if not v:printerr("EGG_AUTO_FAIL ",k)
	return v
func _initialize():run.call_deferred()
func finish():
	print("EGG_AUTO_ADMISSION ",JSON.stringify({"passed":checks.values().count(true),"total":checks.size(),"checks":checks,"facts":facts,"fourth":"fictional metadata fixture with known 400 test geometry, not a fourth original pet"}))
	quit(1 if false in checks.values() else 0)
func store(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func policy(v:Dictionary):store(Hatch.OVER,JSON.stringify(v).to_utf8_buffer())
func persist(p:Dictionary)->Dictionary:
	writes+=1;saved=p.duplicate(true);return {"ok":true}
func actual_index(path:String,b,mode:Dictionary):
	var x=Index.new()
	if not x.begin(path,b,Hatch.allowed_ids(mode),false,Hatch.auto_policy(mode)):return null
	var t=Time.get_ticks_msec()
	while x.phase=="index" and Time.get_ticks_msec()-t<20000:x.step(10)
	return x if x.phase=="ready" else null
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	real=args[0];fixture=args[1]
	var home=OS.get_environment("HOME")
	if not ck("isolated synthetic path",fixture.get_file()=="source" and fixture.get_base_dir().get_file().begins_with("kx-egg-auto-") and home.get_base_dir()==fixture.get_base_dir() and ProjectSettings.globalize_path("user://").begins_with(home+"/") and FileAccess.get_file_as_string(fixture.path_join("fixture-note.txt")).begins_with("SYNTHETIC")):finish();return
	var base=JSON.parse_string(FileAccess.get_file_as_string(Hatch.POLICY));var cfg=Hatch.rules()
	ck("default auto verified only",Hatch.auto_policy(cfg))
	var old=Hatch.overlay_cfg(base,{"allowed_species":["100110"]})
	ck("legacy list-only override stays restrictive",old.admission=="allowlist" and not Hatch.auto_policy(old) and Hatch.allowed_ids(old)==["100110"])
	ck("legacy seven-field base remains explicit",Hatch.valid_cfg({"schema":"kx.egg-hatch/1","enabled":true,"price_silver":40,"seconds":180,"first_level":1,"loyalty":75,"base":base.base}))
	var over=[]
	for i in range(129):over.append(str(i+1))
	ck("oversized list rejected",Hatch.overlay_cfg(base,{"allowed_species":over}).is_empty())
	ck("invalid mode and unrecognized field rejected",Hatch.overlay_cfg(base,{"admission":"all"}).is_empty() and Hatch.overlay_cfg(base,{"bypass_source":true}).is_empty())
	ck("old explicit empty list remains no new purchase",not Hatch.auto_policy(Hatch.overlay_cfg(base,{"allowed_species":[]})) and Hatch.allowed_ids(Hatch.overlay_cfg(base,{"allowed_species":[]})).is_empty())
	var rb=Birth.new()
	if not ck("actual birth ledger",rb.open(real,"").ok):finish();return
	var actual=actual_index(real,rb,cfg)
	if not ck("actual automatic index",actual!=null):finish();return
	actual.verify_purchase_candidates()
	while actual.pool.phase=="verify":actual.step(10)
	var summary=actual.summary();facts.actual=summary
	ck("actual sample still exactly 3 ready",summary.unique_egg_ids==118 and summary.mapped==32 and summary.states.get("ready",0)==3)
	ck("two precise same-technique candidate models not supplied",actual.detail("100200").state=="missing_model" and actual.detail("412000").state=="missing_model")
	ck("stable recommendation by validated row",actual.first_usable().get("type_id")=="100110")
	# Test lesson policy independently. No existing owned pet or teaching stamp is changed.
	store("user://pet_art_lessons.local.json",JSON.stringify({"allow_local_lesson":false}).to_utf8_buffer())
	var closed=actual_index(real,rb,cfg)
	ck("closed lesson cannot be a new purchase",closed!=null and closed.ensure("200110").state=="not_allowed")
	DirAccess.remove_absolute("user://pet_art_lessons.local.json")
	var sb=Birth.new();if not ck("fictional fixture ledger",sb.open(fixture,"").ok):finish();return
	var x=actual_index(fixture,sb,cfg)
	if not ck("fictional full raw ID/egg/ledger/model index",x!=null):finish();return
	var candidate=x.first_usable()
	if not ck("new fictional ID automatically found despite absent from explicit three",candidate.get("type_id")==SID and candidate.egg==EGG and candidate.state=="ready" and candidate.skill=="6101360" and candidate.actions.size()==7 and not SID in cfg.allowed_species and x.source_current(SID)):finish();return
	facts.synthetic_candidate={"id":SID,"item":EGG,"actions":candidate.actions.size(),"mode":candidate.skill_mode,"fictional_metadata":true}
	x.set_admission(["100110"],false)
	ck("explicit policy denies even complete verified row",x.detail(SID).state=="not_allowed" and x.first_usable().is_empty())
	x.set_admission([],true);ck("strict auto finds next without adding ID",x.first_usable().type_id==SID)
	# No guess from names or full art: corrupt explicit bridge and unknown raw ability.
	var syn=fixture.path_join("ini/SynPetEgg.ini");var syn_bytes=FileAccess.get_file_as_bytes(syn);var lines=syn_bytes.get_string_from_ascii().split("\n",false);var row=""
	for l in lines:
		if l.begins_with(SID+"\t"):row=l
	var duplicate=syn_bytes.duplicate();duplicate.append_array((row+"\n").to_ascii_buffer());store(syn,duplicate)
	var wrong=actual_index(fixture,sb,cfg);ck("duplicate bridge not auto linked",wrong!=null and wrong.first_usable().is_empty() and wrong.detail(SID).is_empty())
	store(syn,syn_bytes)
	var lots=syn_bytes.duplicate()
	for i in range(512):lots.append_array((row+"\n").to_ascii_buffer())
	store(syn,lots)
	var big=Index.new()
	ck("bridge input cap rejects whole directory, not arbitrary prefix",not big.begin(fixture,sb,[],false,true) and big.phase=="error")
	store(syn,syn_bytes)
	var eud=fixture.path_join("ini/EudemonType.ini");var eud_bytes=FileAccess.get_file_as_bytes(eud)
	store(eud,eud_bytes.get_string_from_ascii().replace("\t6101360\t","\t6109999\t").to_ascii_buffer())
	var changed=Birth.new();changed.open(fixture,"");var no_skill=actual_index(fixture,changed,cfg)
	ck("unknown raw skill not treated as playable even with geometry",no_skill!=null and no_skill.ensure(SID).state=="unsupported_skill" and no_skill.first_usable().is_empty())
	ck("stale six-dimension source not reused",actual_index(fixture,sb,cfg).first_usable().is_empty())
	store(eud,eud_bytes)
	# Formal adventure role from real data; only the new egg metadata comes from this fixture.
	var book=Book.new();book.setup();var grow=Growth.new().setup(book);grow.load_birth_source(real,"")
	var role=Role.new();role.load_local(real)
	var p=role.candidate(grow,4,0,"孵化核验","adventure").profile;p.gold=100
	ck("natural original role for independent sandbox",Role.opening_mode(p)=="adventure")
	var guide=preload("res://game/first_pet_path.gd").new()
	var guide_index=Index.new();guide_index.configure(fixture,sb)
	guide.prepare(fixture,p,sb,null,guide_index)
	ck("natural guide discovers verified fictional next row, not a three-species constant",guide.hatch_option.get("type_id","")==SID and guide.incubation(p).ok)
	var panel=preload("res://app/hatch_panel.gd").new();root.add_child(panel)
	panel.setup(p,fixture,sb,func(_p):return {"ok":true},Callable())
	var deadline=Time.get_ticks_msec()+20000
	while (panel.service.panel_loading or panel.service.index.pool.phase=="verify" or not panel.service.quote().ok) and Time.get_ticks_msec()<deadline:await process_frame
	ck("actual hatch UI automatically lists and selects fictional ready row",panel.species_picker.item_count==1 and panel.species_picker.get_item_metadata(0).type_id==SID and panel.species_picker.get_item_text(0).contains("可购") and panel.service.selected==SID and panel.service.quote().ok)
	# Real hatch control input against the isolated fixture; never mutate actual client.
	var panel_index=panel.service.index
	var before_panel=p.duplicate(true)
	panel.buy_btn.pressed.emit()
	ck("button preview on exact ready row",not panel.quote_data.is_empty())
	var actual_quote=panel.quote_data.duplicate(true)
	ck("compact purchase presents the real quote in the first panel",panel.body_view.visible and not panel.details_view.visible and panel.caption.text.contains(str(actual_quote.price)) and panel.caption.text.contains(str(actual_quote.seconds)) and panel.confirm_btn.visible and panel.cancel_btn.visible and not panel.buy_btn.visible)
	panel.details_btn.pressed.emit()
	ck("detail view does not reset quoted species or commit",panel.details_view.visible and not panel.body_view.visible and panel.quote_data==actual_quote and p==before_panel)
	panel.details_btn.pressed.emit();panel.cancel_btn.pressed.emit()
	ck("return to purchase and cancel are one safe click each",panel.body_view.visible and panel.quote_data.is_empty() and panel.buy_btn.visible and not panel.confirm_btn.visible and p==before_panel)
	panel.buy_btn.pressed.emit()

	var ui_dds=fixture.path_join("c3/monster/400/1.dds")
	var ui_dds_raw=FileAccess.get_file_as_bytes(ui_dds)
	DirAccess.remove_absolute(ui_dds)
	panel.confirm_btn.pressed.emit()
	ck("actual confirm signal rejects missing original after preview",p==before_panel and panel.service.panel_loading and panel.quote_data.is_empty() and panel.buy_btn.disabled)
	# The worker only reads source tables. Restore test DDS before visible model steps.
	store(ui_dds,ui_dds_raw)
	deadline=Time.get_ticks_msec()+20000
	while (panel.service.panel_loading or not panel.service.quote().ok) and Time.get_ticks_msec()<deadline:await process_frame
	ck("restored source becomes ready again without another purchase",panel.service.quote().ok and p==before_panel)
	panel.rescan();ck("duplicate rescan blocked while request pending",not panel.service.rescan_panel());panel.hide()
	var generation=panel_index._generation
	var checked_before=panel_index.pool.checked.size()
	for i in 15:await process_frame
	ck("hidden panel never publishes or advances candidate models",panel.service.panel_loading and panel_index._generation==generation and panel_index.pool.checked.size()==checked_before)
	# Destroy a page during a scan and reopen sharing the same catalog.
	panel.free()
	panel=preload("res://app/hatch_panel.gd").new();root.add_child(panel)
	panel.setup(p,fixture,sb,func(_p):return {"ok":true},Callable(),panel_index)
	deadline=Time.get_ticks_msec()+20000
	while (panel.service.panel_loading or not panel.service.quote().ok) and Time.get_ticks_msec()<deadline:await process_frame
	ck("closed page cannot publish; reopened same ledger resumes safe request",panel.service.quote().ok and p==before_panel and panel_index._generation>generation)
	panel.free()
	# A separate copied role proves the actual claim button and repeat semantics.
	var test_born=p.duplicate(true)
	panel=preload("res://app/hatch_panel.gd").new();root.add_child(panel)
	panel.setup(test_born,fixture,sb,func(_p):return {"ok":true},Callable(),panel_index)
	deadline=Time.get_ticks_msec()+20000
	while (panel.service.panel_loading or not panel.service.quote().ok) and Time.get_ticks_msec()<deadline:await process_frame
	panel.buy_btn.pressed.emit();panel.confirm_btn.pressed.emit()
	ck("paid through real control",test_born.gold==60 and test_born.has(Hatch.KEY))
	var old_job=panel.service.job();var receipt=test_born.duplicate(true)
	panel.service.clock=func():return int(old_job.due)
	panel.refresh()
	var ui_hit=fixture.path_join("c3/monster/400/320.c3");var ui_hit_raw=FileAccess.get_file_as_bytes(ui_hit)
	DirAccess.remove_absolute(ui_hit)
	panel.claim_btn.pressed.emit()
	ck("actual claim signal on changed original preserves paid unclaimed egg",test_born==receipt and panel.service.panel_loading and panel.claim_btn.disabled)
	store(ui_hit,ui_hit_raw)
	deadline=Time.get_ticks_msec()+20000
	while panel.claim_btn.disabled and Time.get_ticks_msec()<deadline:await process_frame
	ck("restored original can be claimed again",not panel.claim_btn.disabled)
	policy({"enabled":false,"allowed_species":[]})
	panel.claim_btn.pressed.emit()
	ck("default-selected paid egg remains reserved on changed purchase policy",test_born==receipt and panel.service.panel_loading)
	deadline=Time.get_ticks_msec()+20000
	while panel.claim_btn.disabled and Time.get_ticks_msec()<deadline:await process_frame
	ck("disabled purchase cannot prevent old completed egg claim",not panel.claim_btn.disabled and not panel.service.quote().ok)
	panel.claim_btn.pressed.emit()
	DirAccess.remove_absolute(Hatch.OVER)
	ck("claim after strict retry preserves original receipt, once",test_born.pets.has(old_job.id) and test_born.pets[old_job.id].birth6==old_job.pet.birth6 and test_born.gold==60 and panel.service.job().is_empty())
	var after_claim=test_born.duplicate(true);panel.claim_btn.pressed.emit()
	ck("repeat claim input cannot create a second pet",test_born==after_claim)
	panel.free()
	# Independent boundary fixture: only to test quote races/current local time policy.
	# No claim this synthetic Lv1 state represents a naturally earned discipline.
	var Breeder=preload("res://game/breeder_policy.gd")
	var breeder_fixture=p.duplicate(true);breeder_fixture[Breeder.KEY]={"version":1,"active":false,"level":1,"xp":35}
	var hs=Hatch.new()
	ck("independent breeder quote fixture",hs.setup(fixture,breeder_fixture,sb,func(_p):return {"ok":true},func():return now,panel_index))
	var q1=hs.quote();var no_purchase=breeder_fixture.duplicate(true)
	ck("earned rank still applicable after leaving",q1.ok and q1.seconds==171)
	store(Breeder.OVER,JSON.stringify({"seconds_per_level":12}).to_utf8_buffer())
	ck("changed breeder price-duration preview rejects old purchase without mutation",not hs.buy(q1.price,q1.seconds,q1.species,q1.binding).ok and breeder_fixture==no_purchase and hs.quote().seconds==168)
	var q2=hs.quote()
	ck("confirmed new duration uses exact changed rule",hs.buy(q2.price,q2.seconds,q2.species,q2.binding).ok and breeder_fixture.gold==60 and int(hs.job().due)-int(hs.job().started)==168)
	var paid_job=hs.job();var old_paid=breeder_fixture.duplicate(true)
	store(Breeder.OVER,JSON.stringify({"enabled":false,"seconds_per_level":20}).to_utf8_buffer())
	hs.clock=func():return int(paid_job.due)
	ck("changed or disabled breeder policy cannot extend or cancel old paid egg",hs.job()==paid_job and hs.can_claim().ok and breeder_fixture==old_paid)
	ck("old paid egg still claimable after new training disabled",hs.claim().ok and breeder_fixture.pets.has(paid_job.id) and breeder_fixture.gold==60)
	DirAccess.remove_absolute(Breeder.OVER)
	var generation_index=Index.new();generation_index.configure(fixture,sb)
	ck("start detached scan for stale-generation probe",generation_index.panel_start(fixture,sb,[],true,""))
	generation_index.configure(fixture,sb)
	var status="pending";deadline=Time.get_ticks_msec()+20000
	while status=="pending" and Time.get_ticks_msec()<deadline:
		await process_frame;status=generation_index.panel_poll(fixture,sb,[],true,"")
	ck("stale background result cannot replace newer generation",status=="stale" and generation_index.phase=="new")
	# Force the same no-thread path used on Web, without claiming a browser test.
	ck("no-thread fallback starts and leaves current generation intact",generation_index.panel_start(fixture,sb,[],true,"",false) and generation_index.phase=="new")
	ck("no-thread fallback publishes strict original table index",generation_index.panel_poll(fixture,sb,[],true,"")=="ready" and generation_index.first_usable().type_id==SID)

	var h=Hatch.new()
	if not ck("real Hatch service auto selects fictional candidate",h.setup(fixture,p,sb,persist,func():return now) and h.selected==SID and h.quote().ok):finish();return
	var original=p.duplicate(true);var q=h.quote()
	ck("stale confirmation binding rejected",not h.buy(q.price,q.seconds,SID,"0000000000000000000000000000000000000000000000000000000000000000").ok and p==original and writes==0)
	# Losing any required file after quote must block purchase atomically.
	for n in ["1.dds","100.c3","401.c3"]:
		var file=fixture.path_join("c3/monster/400/"+n);var saved_bytes=FileAccess.get_file_as_bytes(file)
		DirAccess.remove_absolute(file)
		ck("missing after quote "+n,not h.buy(q.price,q.seconds,SID,q.binding).ok and p==original and writes==0)
		store(file,saved_bytes);h.rescan();q=h.quote()
		ck("restored exact fixture file "+n,q.ok)
	var buy=fixture.path_join("ini/BuyEggType.ini");var braw=FileAccess.get_file_as_bytes(buy)
	store(buy,braw.get_string_from_ascii().replace("AutoFixture","WrongFixture").to_ascii_buffer())
	ck("source table changes between quote and confirm rejected",not h.buy(q.price,q.seconds,SID,q.binding).ok and p==original and writes==0)
	store(buy,braw);h.rescan();q=h.quote()
	var ver=fixture.path_join("version.dat");var ver_bytes=FileAccess.get_file_as_bytes(ver)
	store(ver,"5560
".to_ascii_buffer())
	ck("changed original version after quote refuses transaction",not h.buy(q.price,q.seconds,SID,q.binding).ok and p==original and writes==0)
	store(ver,ver_bytes);h.rescan();q=h.quote()

	policy({"allowed_species":["100110"]})
	ck("old override changes during quote rejects",not h.buy(q.price,q.seconds,SID,q.binding).ok and not h.index.auto_verified and p==original and writes==0 and not h.quote().ok)
	policy({"admission":"auto_verified"});h.rescan();q=h.quote()
	if not ck("auto buy no explicit fictional ID, actual commit 40 silver",q.ok and h.buy(q.price,q.seconds,SID,q.binding).ok and writes==1 and int(p.gold)==60 and h.job().pet.type_id==SID):finish();return
	var pending=h.job();var job_state=p.duplicate(true);now=int(pending.due)
	var hit=fixture.path_join("c3/monster/400/320.c3");var hit_bytes=FileAccess.get_file_as_bytes(hit);DirAccess.remove_absolute(hit)
	ck("missing original motion blocks claim but preserves egg",not h.claim().ok and p==job_state and writes==1)
	store(hit,hit_bytes)
	# Even a currently disabled purchasing policy must not invalidate a bought egg.
	policy({"enabled":false,"allowed_species":[]})
	var cold=Hatch.new();ck("old job cold restart under disabled new purchases",cold.setup(fixture,p,sb,persist,func():return now) and cold.job()==pending and not cold.quote().ok)
	if not ck("claims old egg once with original values under closed shop",cold.claim().ok and writes==2 and p.pets.hatched_1.birth6==pending.pet.birth6 and p.gold==60):finish();return
	ck("existing owned egg still supplies verified battle template, policy cannot delete it",cold.index.combat_pet(p.pets.hatched_1).get("skills",[])==["6101360"] and not cold.claim().ok and writes==2)
	finish()
