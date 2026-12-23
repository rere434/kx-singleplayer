extends SceneTree
## Persistence-free mutation cases; all edits made to dictionary or packed arrays in memory.
const Art=preload("res://game/pet_arts.gd")
const Helper=preload("res://game/native_pet_traits.gd")
var failures=[];var passed=0
func ck(b:bool,what:String):
	if b:passed+=1
	else:failures.append(what)
func _initialize():call_deferred("run")
func run():
	var source=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	if not source.is_absolute_path():print("Provide --asset-root=/path");quit(2);return
	var a=Art.new();a.load_local(source);var rc=a.ranks;var row=a.rows.get(rc.ID,{})
	var h=Helper.new();h.c.root_path=source;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var des=h.sections(h.blob("ini/MagicExplain.ini"),Art.DEFINITIONS).get(rc.ID,{})
	var mag=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var sta=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	ck(row.get("species_id")==rc.TYPE and rc.grades.size()==9,"cross table attestation all nine: "+str(rc.grades.keys()))
	var changed=des.duplicate();changed.Explain2=str(changed.Explain2)+"?"
	rc.index(row,changed,mag,sta);ck(rc.grades.size()==1,"bad explain-II locks II and later")
	var cloned=mag.duplicate()
	for l in mag:
		if l.begins_with(rc.ID+"\t4\t"):cloned.append(l);break
	rc.index(row,des,cloned,sta);ck(rc.grades.size()==3,"ambiguous grade IV blocks later")
	var cut=sta.duplicate()
	for i in cut.size():
		if cut[i].begins_with(rc.ID+"05\t"):cut[i]=cut[i].replace("16%","10%");break
	rc.index(row,des,mag,cut);ck(rc.grades.size()==4,"bad status grade V locks V and later")
	cut=sta.duplicate()
	for i in cut.size():
		if cut[i].begins_with(rc.ID+"09\t"):cut.remove_at(i);break
	rc.index(row,des,mag,cut);ck(rc.grades.size()==8,"missing IX keeps lower eight")
	var fake=row.duplicate();fake.appearance="monster_400";rc.index(fake,des,mag,sta)
	ck(rc.grades.is_empty(),"wrong body not accepted")
	rc.index(row,des,mag,sta);ck(rc.grades.size()==9,"original remains intact")
	var fake_pet={"type_id":rc.TYPE,"avatar":"monster_101",rc.KEY:{"v":rc.V,"skill":rc.ID,"uid":"dummy","rank":10}}
	ck(rc.trained(row,fake_pet).is_empty(),"invalid persisted rank doesn't fall back to I")
	isolation(source,a)
	print("PET_RANK_SOURCE_GUARDS ",JSON.stringify({"pass":passed,"fail":failures}))
	quit(0 if failures.is_empty() else 1)

# Synthetic roster for an isolation-only check; it is not played/saved or represented as earned.
# The separate host test really buys each grade with earnings from a naturally captured individual.
func isolation(source:String,art):
	var b=preload("res://rules/rule_book.gd").new();var role=preload("res://game/role_creation.gd").new()
	if not b.setup().ok:ck(false,"fixture config");return
	role.load_local(source);var g=preload("res://game/progression.gd").new().setup(b)
	var made=role.candidate(g,6,0,"分阶试验");if not made.ok:ck(false,"test role");return
	var profile=made.profile;profile.created_role.opening_mode="adventure";profile.pets={}
	b.pet_arts=art
	for i in 2:
		var key="tester"+str(i);var slot="pet"+str(i+1)
		var pet={"name":"火云老道","type_id":art.ranks.TYPE,"avatar":"monster_101","origin":"ordinary_local","deployed":true,"field_slot":slot,
			"birth6":{"uid":key,"acquired":{"type_id":art.ranks.TYPE,"monster_id":"10022","avatar":"monster_101","route":"ordinary_local","receipt":"ordinary:hou-pk01:r%d:enemy2:200110"%i}},
			art.KEY:{"schema":"kx.pet-art/local1","type_id":art.ranks.TYPE,"skill_id":art.ranks.ID,"level":1}}
		if i==1:pet[art.ranks.KEY]={"v":art.ranks.V,"uid":key,"skill":art.ranks.ID,"rank":9}
		profile.pets[key]=pet
	var sim=preload("res://game/battle_sim.gd").new().setup(b);sim.start(profile,13)
	for i in 2:
		var id="pet"+str(i+1)
		if not sim.units.has(id):ck(false,"fixture not deployed");return
		sim.actor=id;sim.pos=sim.order.find(id)
		var move=sim._skill(art.ranks.ID);ck(move.get("cost")==[500,900][i],"individual mana row is isolated "+id)
		var cast=sim.act(art.ranks.ID,"enemy1");ck(cast.ok and cast.events.any(func(e):return e.kind=="cast" and e.rank==[1,9][i]) and int(sim.units.enemy1.get("hg_pct",10))==[10,25][i],"individual rank, damage and cast event "+id)
	sim.actor="pet1";sim.pos=sim.order.find("pet1");sim.act(art.ranks.ID,"enemy1")
	ck(int(sim.units.enemy1.get("hg_pct",10))==10 and sim.units.enemy1.hg_turns==2,"weaker recast refreshes and does not stack")
	sim.actor="pet2";sim.pos=sim.order.find("pet2");sim.units.pet2.mp=899
	var snap=sim.snapshot();var state=sim.rng.state
	ck(not sim.act(art.ranks.ID,"enemy1").ok and sim.snapshot()==snap and sim.rng.state==state,"rank IX low mana rejects without state, HP, or turn change")
	sim.units.pet2.mp=900;sim.units.enemy2.hp=0;var result=sim.act(art.ranks.ID,"enemy1")
	ck(result.ok and result.events.filter(func(e):return e.kind=="debuff").size()==1,"only live target can be affected, never duplicate it")
