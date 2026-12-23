extends "res://tests/native_pet_traits.gd"
const Guard=preload("res://game/native_pet_guard.gd")
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("NATIVE_PET_GUARD ",JSON.stringify({"passed":passed,"errors":failures,"results":stations}));quit(0 if failures.is_empty() else 1)
func init_sim(book,p):
	var em=Sim.new().setup(book);em.start(p,4);return em
func hittest(book,p,n:int,who:String="enemy1",to:String="hero1",kind:String="attack",hits:int=1,hp:int=870,guard:bool=false)->Dictionary:
	var em=init_sim(book,p);var u=em.units[who];var v=em.units[to];var pet=em.units.pet1;pet.hp=hp;pet.guard=guard
	var prev=int(v.hp);var e=[]
	em._apply(e,u,v,kind,n,hits)
	return {"owner_loss":prev-int(v.hp),"pet_loss":hp-int(pet.hp),"n":e.filter(func(t):return t.kind=="native_cover").size(),"marks":e,"sim":em}
func actual_enemy_basic(book,p,sd:int)->Dictionary:
	var sim=Sim.new().setup(book);sim.start(p,sd)
	for i in 20:
		if sim.actor in ["enemy1","enemy2"]:break
		sim.act("defend",sim.actor)
	var before=int(sim.units.hero1.hp);var bear_hp=int(sim.units.pet1.hp);var r=sim.act("attack","hero1")
	return {"ok":r.ok,"hero":before-int(sim.units.hero1.hp),"bear":bear_hp-int(sim.units.pet1.hp),"guard":r.events.any(func(v):return v.kind=="native_cover")}
func run()->void:
	root.size=Vector2i(1280,760)
	var d=OS.get_environment("KX_TRAIT_TMP")
	if not ck(d.is_absolute_path() and d.get_file().begins_with("kx-traits-") and ProjectSettings.globalize_path(SLOT).begins_with(d+"/") and not FileAccess.file_exists(SLOT),"isolated fresh save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var b=Book.new();var base=Book.new();b.setup();base.setup()
	if not ck(b.load_native_traits(external).ok and b.native_traits.guardian.values.get("share_percent")==50,"source and default guard enabled"):finish();return
	var svc=Birth.new();svc.load_local(external);var gp=Growth.new().setup(b);var bear=svc.candidate(gp,4,1,"小岭").profile
	var db=b.native_traits;var guarded=init_sim(b,bear);var normal=init_sim(base,bear)
	ck(guarded.units.pet1.native_guard_id=="6199150" and not normal.units.pet1.has("native_guard_id"),"born bear and actual deployment, no metadata-only marker")
	var runs_match=0
	for sd in range(1,33):
		var x=actual_enemy_basic(b,bear,sd);var z=actual_enemy_basic(base,bear,sd)
		if x.ok and z.ok and x.guard and not z.guard and x.hero<z.hero and x.bear>0 and x.hero+x.bear==z.hero:runs_match+=1
	ck(runs_match==32,"real combat turn: same source roster, input and RNG, 32/32 total damage conserved with actual owner defense")
	var oldbear=bear.duplicate(true);oldbear.pets.starter.total_stars=40;ck(init_sim(b,oldbear).units.pet1.native_guard_id=="6199150","rank IV military retains same verified guard skill")
	var keep=bear.duplicate(true);var fresh=hittest(b,bear,100)
	ck(fresh.n==1 and fresh.owner_loss==50 and fresh.pet_loss==50 and keep==bear,"100 damage -> hero -50, bear -50; persistent snapshot unchanged")
	var near=hittest(b,bear,100,"enemy1","hero1","attack",2,17)
	ck(near.pet_loss==17 and near.owner_loss==83 and near.n==1 and near.marks.filter(func(t):return t.kind=="defeat" and t.target=="pet1").size()==1,"17 HP bear cannot discard lethal overflow, second hit in same action not absorbed")
	var e=[];var em=near.sim;var old=int(em.units.hero1.hp);em._apply(e,em.units.enemy2,em.units.hero1,"attack",30)
	ck(old-em.units.hero1.hp==30 and not e.any(func(z):return z.kind=="native_cover"),"next attacker same round after bear dies cannot cover")
	for key in ["hero2","pet2"]:
		var other=hittest(b,bear,100,"enemy1",key);ck(other.n==0 and other.owner_loss==100 and other.pet_loss==0,"not a blanket party shield: "+key)
	for key in ["100008","600005","300077","6101364","bleed","unknown","native_splash"]:
		var ao=hittest(b,bear,100,"enemy1","hero1",key);ck(ao.n==0 and ao.owner_loss==100,"unknown/AoE/heal/DoT/control excluded: "+key)
	ck(hittest(b,bear,100,"hero2","hero1").n==0,"not self or friendly damage")
	var selected=hittest(b,bear,100,"enemy1","hero1","6101360")
	ck(selected.n==1 and selected.owner_loss==50,"known enemy direct catalogued bite is intercepted")
	var bad=bear.duplicate(true);bad.pets.starter.deployed=false;var reserve=init_sim(b,bad)
	ck(not reserve.units.values().any(func(x):return x.has("native_guard_id")),"reserve cannot protect")
	var desc=db.spells["619915001"].desc;db.spells["619915001"].desc="未知";var miss=hittest(b,bear,100)
	ck(miss.n==0 and miss.owner_loss==100,"incorrect source semantics fail closed");db.spells["619915001"].desc=desc
	for school in [5,6]:
		var r=svc.candidate(gp,school,1,"逐风").profile
		for pair in [[0,0],[5,0],[9,0],[10,1],[19,1],[20,2],[60,2],[92,2]]:
			r.pets.starter.total_stars=pair[0];r.pets.starter.attrs.spd=118
			var sim=init_sim(b,r);var z=init_sim(base,r);var pet=sim.units.pet1;var v=db.view(r.pets.starter.type_id,pair[0])
			ck(pet.get("native_spd_percent",0)==pair[1] and pet.spd==roundi(118*(1.+pair[1]/100.)) and z.units.pet1.spd==118 and r.pets.starter.attrs.spd==118,"source 0/5/10/20/92 + turn-speed for "+str(school)+" "+str(pair))
			if pair[0]==10:
				ck(z.order.find("hero2")<z.order.find("pet1") and sim.order.find("hero2")>sim.order.find("pet1"),"same seed actual initiative order reversed when speed 118 ->119: "+str(school))
				db.apply_start(pet,r.pets.starter);ck(pet.spd==119 and v.gate==10,"not double-applied, ordinary star not inner rank")
	var cfg=JSON.parse_string(FileAccess.get_file_as_string(Guard.BASE))
	for q in [null,{"percent":100},{"share_percent":1.25},{"share_percent":-1},{"share_percent":101},{"share_percent":true},{"scope":"aoe"},{"pet_guard":"invincible"}]:
		ck(not Guard.parse(cfg,q).ok,"invalid local rule refused: "+str(q))
	var f=FileAccess.open(Guard.LOCAL,FileAccess.WRITE);f.store_string('{"share_percent":75,"scope":"basic_only","pet_guard":"owner_then_pet"}');f.close()
	ck(db.guardian.load_rules().ok,"actual disk rule reload")
	var tt=hittest(b,bear,100,"enemy1","hero1","attack",1,870,true)
	ck(tt.owner_loss==25 and tt.pet_loss==roundi(75*float(b.values.guard_factor)) and hittest(b,bear,100,"enemy1","hero1","6101360").n==0,"75% share, allow second pet guard, suppress single spell")
	f=FileAccess.open(Guard.LOCAL,FileAccess.WRITE);f.store_string('{"share_percent":0}');f.close();db.guardian.load_rules()
	ck(hittest(b,bear,100).n==0,"actual zero policy means no transfer")
	f=FileAccess.open(Guard.LOCAL,FileAccess.WRITE);f.store_string('{"share_percent":99.5}');f.close();ck(not db.guardian.load_rules().ok and hittest(b,bear,100).n==0,"invalid override suppresses guardian")
	f=FileAccess.open(Guard.LOCAL,FileAccess.WRITE);f.store_string('{}');f.close();db.guardian.load_rules()
	# Normal game controls, ordinary untampered player account, two permanent-save visits.
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual new-account entry"):finish();return
	var form=get_form(ui.body,"_select_school");var schoolname=str(svc.schools[4].name)
	if not ck(form!=null and click(schoolname),"choose real bear school "+schoolname):finish();return
	form.name_input.text="屏山";form.name_input.text_changed.emit("屏山")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存"),"ordinary creation and durable first save"):finish();return
	await process_frame;await process_frame
	ui.capture_page(2);var page=get_form(ui.body,"build_roster");page.pick_seat(0)
	ck(page.native_card.natural.text.contains("忠心护主") and page.native_card.natural.text.contains("50%"),"real roster distinguishes original effect and local split")
	if not ck(click("返回探索") and click("进入斗法") and click("自动 / 手动"),"play real ordinary battle"):finish();return
	var ticks=0;var observed=0
	while ui.sim.result=="" and ticks<360:
		ui.auto_t.timeout.emit();ticks+=1
		if ui.sim.last_message.contains("护主分担"):observed+=1
		await process_frame
	if not ck(ui.sim.result=="win" and ticks>0 and observed>0 and disk().profile.pets.starter.xp>0,"ordinary battle: real guard report and victory XP"):finish();return
	if not ck(await reload_host() and click("进入斗法") and ui.sim.units.pet1.native_guard_id=="6199150" and ui.sim.units.hero1.name=="屏山","cold load identity/guardian in next real encounter"):finish();return
	ck(not b.load_native_traits("").ok and not init_sim(b,bear).units.pet1.has("native_guard_id"),"absent local source disables marker on newly created battle")
	stations.append({"matched_real_turn_pairs":runs_match,"normal_actions":ticks,"visible_guard_reports":observed,"bear_at_17hp":[near.pet_loss,near.owner_loss],"at_10_stars_order":"118 ->119, ahead of tied hero","scope":"ordinary 10+ stored stars on isolated fixture; default new pet stays at zero"})
	finish()
