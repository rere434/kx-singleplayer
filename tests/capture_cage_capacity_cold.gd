extends SceneTree
const Disk=preload("res://app/persistence.gd")
const Space=preload("res://game/capture_cage_space.gd")
const Cap=preload("res://game/capture_system.gd")
var n=0;var errors=[]
func ck(v:bool,s:String):n+=1;if not v:errors.append(s);printerr("CAGE_COLD_FAIL ",s)
func done():print("CAGE_CAPACITY_COLD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func run():
	var path=Disk.slot_path(1);var legacy="";var assets="";for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot="):path=a.trim_prefix("--slot=")
		elif a.begins_with("--asset-root="):assets=a.trim_prefix("--asset-root=")
		elif a.begins_with("--earned-legacy-slot="):legacy=a.trim_prefix("--earned-legacy-slot=")
	if not FileAccess.file_exists(path):ck(false,"expected actual earned full cage save");done();return
	var hash_=FileAccess.get_sha256(path);var r=Disk.read_json(path);var role=Disk.unpack_slot(r.value);if not role.ok:ck(false,"production slot decode");done();return
	var p=role.profile;var cap=Cap.new();ck(cap.attach_profile(p,false).ok,"binds without migrating save")
	var v=cap.cage_space(p);ck(v.ok and not v.legacy and v.limit==5 and v.n==5 and p.created_role.opening_mode=="adventure","five actual gated cage cells, normal adventure")
	ck(p.wins==5 and int(p.gold)==360,"five actually settled wins without free expansion")
	var seen={};for id in p.capture.cages:
		var c=p.capture.cages[id];var b=c.pet.birth6;ck(c.battle_id==b.acquired.receipt and b.type_id=="100110" and b.acquired.monster_id=="10033" and not seen.has(b.uid),"genuine unique capture retained: "+id);seen[b.uid]=true
	var freed=0;for k in p.pets:
		var pet=p.pets[k];if pet.get("origin")!="ordinary_local":continue
		ck(not pet.deployed and not seen.has(pet.birth6.uid) and pet.birth6.type_id=="100110","actual sixth unique individual includes independent chosen bench pet");freed+=1
	ck(freed==1 and seen.size()==5 and not cap.cage_room(p).ok,"exact conservation: five caged, one released")
	var bad=p.duplicate(true);bad[Space.KEY].owner.name+="x";ck(not cap.cage_space(bad).ok and not cap.cage_room(bad).ok,"wrong owner can't earn more")
	bad=p.duplicate(true);bad[Space.KEY].limit=11;ck(not cap.cage_room(bad).ok,"unknown over-limit normal new mark rejected")
	bad=p.duplicate(true);bad[Space.KEY].v=true;ck(not cap.cage_space(bad).ok,"invalid typed marker rejected")
	var oldsix=Space.inspect({"level":1,"pets":{}},6);ck(oldsix.ok and oldsix.legacy and oldsix.limit==6,"empty historical files retain six by default")
	if legacy!="":
		var sh=FileAccess.get_sha256(legacy);var rd=Disk.read_json(legacy);var unpack=Disk.unpack_slot(rd.value);var old=unpack.profile
		var prev=Space.inspect(old,6);ck(unpack.ok and old.wins>=1 and not old.has(Space.KEY) and prev.ok and prev.limit==6 and prev.legacy,"historical real character with ordinary caged pets remains six, no guessed quest completion")
		ck(FileAccess.get_sha256(legacy)==sh,"old source unchanged")
	if assets!="":
		var page=preload("res://app/capture_page.gd").new();root.add_child(page);page.setup(p,assets);page.select_tab(1)
		var count=0;for b in page.cage_grid.find_children("*","Button",true,false):
			if not b.has_meta("release_cage_id"):continue
			count+=1;ck(b.icon!=null and b.icon.get_width()>0 and not b.accessibility_name.is_empty() and page.tile_sources.get("Frame0")=="data/interface/skill/usenormal.dds" and page.tile_textures.size()==4,"native four-frame small release control for occupied cage")
		ck(count==5 and page.control_faces.Frame0=="data/interface/public/usebtnnormal.dds","small per-tile release skin is independent from original large use button");page.free()
	ck(FileAccess.get_sha256(path)==hash_,"cold verification is strictly read-only");done()
