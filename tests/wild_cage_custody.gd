extends SceneTree
## Isolated slot only. A real ordinary capture is required; adversarial copies
## stay in memory and never become proof of obtaining anything in gameplay.
const Cage=preload("res://game/capture_system.gd")
const Page=preload("res://app/capture_page.gd")
const Disk=preload("res://app/persistence.gd")
var checks=0;var failed=[];var writes=0
var path=Disk.slot_path(1);var rev="";var world={};var ver=""
func ck(ok:bool,n:String)->bool:
	checks+=1
	if not ok:failed.append(n);printerr("FAIL ",n)
	return ok
func write_candidate(p:Dictionary)->Dictionary:
	writes+=1
	return Disk.write_json_if_sha(path,Disk.pack_slot(p,world,ver),rev)
func bad_write(_p):writes+=1;return {"ok":false}
func end():print("WILD_CAGE_CUSTODY ",JSON.stringify({"checks":checks,"failures":failed,"write_calls":writes}));quit(0 if failed.is_empty() else 1)
func _initialize():call_deferred("run")
func run():
	var src="";var cold=false;var assets="";var seal_src=""
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--verified-slot="):src=opt.trim_prefix("--verified-slot=")
		elif opt.begins_with("--asset-root="):assets=opt.trim_prefix("--asset-root=")
		elif opt.begins_with("--seal-control="):seal_src=opt.trim_prefix("--seal-control=")
		elif opt=="--cold":cold=true
	if not ck(src!="" and FileAccess.file_exists(src) and ProjectSettings.globalize_path(path)!=src,"requires a separate preexisting real save"):end();return
	var digest=FileAccess.get_sha256(src);var original=Disk.read_json(src)
	if not ck(original.ok and Disk.unpack_slot(original.value).ok,"original cold slot readable"):end();return
	var old=original.value.profile;var id=old.get("ordinary_catch_receipt",{}).get("individual","");var cage=old.get("capture",{}).get("cages",{}).get(id,{})
	if not ck(not cage.is_empty() and cage.pet.get("origin")=="ordinary_local" and cage.pet.birth6.acquired.route=="ordinary_local" and cage.pet.birth6.acquired.receipt==cage.battle_id and cage.battle_id==old.ordinary_catch_receipt.receipt,"genuine obtained, not constructed or assumed from its name"):end();return
	if not ck(cage.pet.type_id=="100110" and cage.pet.name=="海狮" and old.wins==1 and old.gold==72,"actual source species, ordinary win and balance"):end();return
	if not cold:
		if not ck(not Disk.slot_artifacts(path) and Disk.write_first_slot(path,original.value).ok,"private blank test slot initialized only from genuine catch save"):end();return
	var rd=Disk.read_json(path)
	if not ck(rd.ok and Disk.unpack_slot(rd.value).ok,"actual slot opens through production decoder"):end();return
	var p=rd.value.profile;rev=rd.sha256;world=rd.value.world;ver=rd.value.asset_version
	if cold:
		ck(not p.capture.cages.has(id) and p.pets.has(id) and p.pets[id].birth6==cage.pet.birth6 and p.pets[id].origin=="ordinary_local" and not p.pets[id].deployed,"new process: same immutable captured individual, same six stats and source, bench only")
		ck(p.pets.size()==old.pets.size()+1 and p.gold==old.gold and p.wins==old.wins and p.inventory==old.inventory and p.ordinary_catch_receipt==old.ordinary_catch_receipt,"not renewed capture, currency, unrelated roster or reward")
		ck(Disk.read_json(path+".bak").value.profile.capture.cages[id].pet.birth6.uid==cage.pet.birth6.uid,"ordinary prior backup still has the original caged UID")
		ck(FileAccess.get_sha256(src)==digest and writes==0,"cold receipt reads only");end();return
	var c=Cage.new()
	if not ck(c.attach_profile(p,false).ok and c.release_preview(p,id).ok,"actual caged wild pet can leave normally"):end();return
	for label in ["roster","home","other_cage","egg","family","damaged","same_key","legacy_key","legacy_plain","same_species","broken_uid"]:
		var fixture=p.duplicate(true);var pet=cage.pet.duplicate(true);var other="alias-extra";var expected=""
		match label:
			"roster":pet.deployed=false;fixture.pets[other]=pet;expected="随身名册"
			"home":fixture.singleplayer_home={"pets":{other:pet}};expected="房屋"
			"other_cage":fixture.capture.cages[other]={"pet":pet,"battle_id":"test-copy"};expected="捕兽笼"
			"egg":fixture.egg_hatch={"job":{"id":other,"pet":pet}};expected="旧单枚"
			"family":fixture.family_incubator_v1={"slots":{"1:2":{"id":other,"pet":pet}}};expected="批量"
			"damaged":fixture.singleplayer_home={};expected="不完整"
			"same_key":pet.birth6.uid="different-proof-in-memory";fixture.singleplayer_home={"pets":{id:pet}};expected="房屋"
			"legacy_key":fixture.capture.cages[id].pet.erase("birth6");pet.erase("birth6");fixture.singleplayer_home={"pets":{id:pet}};expected="房屋"
			"legacy_plain":fixture.capture.cages[id].pet.erase("birth6")
			"same_species":pet.birth6.uid="other-real-individual-qa-control";fixture.singleplayer_home={"pets":{other:pet}}
			"broken_uid":fixture.capture.cages[id].pet.birth6.uid="";expected="不完整"
		var service=Cage.new();var before=fixture.duplicate(true)
		if not ck(service.attach_profile(fixture,false).ok,"in-memory negative "+label):continue
		var v=service.release_preview(fixture,id)
		if label=="same_species":ck(v.ok and writes==0,"same species plus different key AND UID is not a conflict");continue
		if label=="legacy_plain":ck(v.ok and not fixture.capture.cages[id].pet.has("birth6"),"legacy key-only can leave normally without a made-up UID");continue
		var r=service.transact(fixture,"release_cage",[id],bad_write)
		ck(not v.ok and not r.ok and str(v.message).contains(expected) and str(v.message).contains("笼保留") and fixture==before and writes==0,"specific conflict holds exact cage, untouched, no writer: "+label)
	if seal_src!="":
		var sh=FileAccess.get_sha256(seal_src);var ss=Disk.read_json(seal_src)
		if not ck(ss.ok and Disk.unpack_slot(ss.value).ok,"optional historical controlled seal fixture reads normally"):end();return
		var sp=ss.value.profile;var add=preload("res://game/addition_state.gd");var marks=add.inspect(sp);var checked=false
		for piece in marks.get("pieces",{}).values():
			if not piece.has("seal"):continue
			var seal=piece.seal;var fixture=sp.duplicate(true);var cx=Cage.new()
			if not ck(cx.attach_profile(fixture).ok,"cross-equipment seal control loads"):end();return
			var copy=cage.duplicate(true);copy.pet.birth6.uid=seal.pet.birth6.uid
			fixture.capture.cages["test-alias"]=copy
			var oldfixture=fixture.duplicate(true);var req=cx.transact(fixture,"release_cage",["test-alias"],bad_write)
			ck(not req.ok and req.message.contains("装备封印") and oldfixture==fixture and writes==0 and FileAccess.get_sha256(seal_src)==sh,"controlled held equipment seal prevents release by immutable UID");checked=true;break
		ck(checked,"physical occupied equipment seal was actually checked")
	var page=Page.new();root.add_child(page);root.size=Vector2i(1120,665);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not ck(page.setup(p,assets,c).ok,"real capture page attaches"):end();return
	page.persist_profile=write_candidate;page.tabs[1].pressed.emit();page.pick_cage_card(id);await process_frame
	# Text/button behavior for an in-memory damaged alias, not evidence of gaining
	# a second wild pet. Remove the temporary alias before the real commit.
	var oldhome=p.get("singleplayer_home");var hadhome=p.has("singleplayer_home")
	var tmp_home:Dictionary=oldhome.duplicate(true) if oldhome is Dictionary else {"pets":{}}
	tmp_home.pets["test-alias"]=cage.pet.duplicate(true);p.singleplayer_home=tmp_home;page.refresh()
	ck(page.btn_open.disabled and page.cage_stats.text.contains("房屋") and page.cage_stats.text.contains("本笼保留") and writes==0 and FileAccess.get_sha256(path)==rev,"actual selected button disables with the conflicting custody named; nothing persisted")
	if hadhome:p.singleplayer_home=oldhome
	else:p.erase("singleplayer_home")
	var real_limit=c.cfg.local.pet_capacity;c.cfg.local.pet_capacity=p.pets.size();page.refresh()
	ck(page.btn_open.disabled and page.cage_stats.text.contains("原笼") and page.btn_open.tooltip_text.contains("幻兽仓库"),"full roster shows recovery path without deleting or re-catching")
	c.cfg.local.pet_capacity=real_limit;page.refresh()
	var before_fail=p.duplicate(true);var missed=c.transact(p,"release_cage",[id],func(_candidate):return {"ok":false})
	ck(not missed.ok and p==before_fail and FileAccess.get_sha256(path)==rev,"failed save does not move or duplicate actual captive")
	ck(not page.btn_open.disabled and page.btn_open.is_visible_in_tree() and page.picked_cage==id and writes==0,"visible selected enabled release; preview never saves");page.btn_open.pressed.emit()
	var out=Disk.read_json(path)
	ck(page.response.ok and out.ok and out.value.profile.pets[id].birth6==cage.pet.birth6 and not out.value.profile.capture.cages.has(id) and writes==1,"real release button commits original individual once")
	var again=c.transact(p,"release_cage",[id],write_candidate);ck(not again.ok and writes==1 and FileAccess.get_sha256(src)==digest,"stale re-click does not save or consume twice; real input unchanged")
	end()
