extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Prog=preload("res://game/progression.gd")
const Shop=preload("res://game/jewelry_shop.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Bag=preload("res://app/equipment_page.gd")
const Sim=preload("res://game/battle_sim.gd")
const Disk=preload("res://app/persistence.gd")
var checks:=0
var fails:Array=[]
var current:Dictionary={}
var evidence={}
func ck(test:bool,k:String)->bool:
	checks+=1
	if not test:fails.append(k);printerr("ACCESSORY_FAIL ",k)
	return test
func savep(p:Dictionary):return Disk.write_json("user://gear.json",Disk.pack_slot(p,{"map":"bamboo"},"test"))
func readp():return Disk.unpack_slot(Disk.read_json("user://gear.json").value).profile
func finish():print("ACCESSORY_CHECK ",JSON.stringify({"checks":checks,"fails":fails,"evidence":evidence}));quit(0 if fails.is_empty() else 1)
func _initialize():call_deferred("go")
func hit(book,p:Dictionary)->int:
	var b=Sim.new().setup(book);b.start(p,9731)
	for it in 128:
		if b.actor=="hero1":
			var o=b.act("attack","enemy1")
			for ev in o.events:
				if ev.kind=="damage":return ev.amount
			return -1
		b.act("defend",b.actor)
	return -1
func go():
	var src:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-accessory-") and ProjectSettings.globalize_path("user://").simplify_path().begins_with(h+"/") and not FileAccess.file_exists("user://gear.json"),"fresh isolated temp"):finish();return
	var b=Book.new();b.setup();var g=Prog.new().setup(b);var sim=Sim.new().setup(b)
	var p=g.new_profile();var old=p.duplicate(true);old.equipped="110010";old.inventory={"110010":1};old.custom={"untouched":[7]};var untouched=JSON.stringify(old);sim.start(old,4);var old_mp=sim.units.hero1.max_mp
	if not ck(b.load_accessories(src).ok and b.catalog.items.size()==17,"17 verified items replaced legacy-only catalog"):finish();return
	sim.start(old,4);ck(sim.units.hero1.max_mp==old_mp and JSON.stringify(old)==untouched and not old.has("equipment_slots"),"old save compatibility; no migration writes")
	var np=g.new_profile();np.level=55;var base=np.duplicate(true);sim.start(base,4);var before=sim.units.hero1.duplicate(true);var other=sim.units.hero2.duplicate(true)
	var slots={"wrist":0,"charm":0,"ear":0,"ring":0}
	for id in Gear.IDS:
		var row=b.catalog.items[id];var s=Gear.slot_for(id);slots[s]+=1
		var clear=base.duplicate(true);clear.inventory[id]=1;clear.level=int(row.usRequiredLevel)-1
		ck(not g.equip(clear,id).ok and Gear.worn(clear,s)=="","levels gate "+id)
		clear.level=int(row.usRequiredLevel);var inv=clear.inventory.duplicate();var okay=g.equip(clear,id).ok;sim.start(clear,4);var actor=sim.units.hero1
		var apply=[before.max_hp,before.max_mp,before.atk]
		for i in 3:apply[i]+=roundi(int(apply[i])*int(row["unAttrPercentAdd_"+str(i)])*.01)+int(row["unAttrValueAdd_"+str(i)])
		ck(okay and Gear.worn(clear,s)==id and inv==clear.inventory and [actor.max_hp,actor.max_mp,actor.atk]==apply and sim.units.hero2.max_hp==other.max_hp and sim.units.hero2.atk==other.atk,"17 exact raw results "+id)
	ck(slots=={"charm":6,"wrist":8,"ring":1,"ear":2},"true 6+8+1+2 groups")
	np.inventory={"111010":1,"120000":1,"121000":1,"140030":1,"150020":1,"110030":1}
	for id in ["111010","120000","140030","150020"]:ck(g.equip(np,id).ok,"simultaneous "+id)
	sim.start(np,4)
	# 4% + 2% + 6% against original base once, plus 28 + 21 + 45; ring raises attack.
	ck(sim.units.hero1.max_hp==before.max_hp+roundi(before.max_hp*.12)+94 and sim.units.hero1.atk==before.atk+roundi(before.atk*.04)+14,"independent slots accumulate once")
	var by_sum=Gear.apply_stats(np,b.catalog.items,[8,0,0],"sum_round_once")
	var by_slot=Gear.apply_stats(np,b.catalog.items,[8,0,0],"round_per_slot")
	ck(by_sum[0]==103 and by_slot[0]==102 and not b.setup({"accessory_stack":"unknown"}).ok,"stack policy is independently configurable; invalid mode refused")
	var original=np.duplicate(true);var plain=hit(b,base);ck(g.equip(np,"121000").ok and Gear.worn(np,"wrist")=="121000" and np.equipped=="111010" and np.inventory==original.inventory,"wrist replacement keeps charm, inventory");sim.start(np,4)
	ck(sim.units.hero1.max_hp==before.max_hp+roundi(before.max_hp*.10)+73 and sim.units.hero1.atk==before.atk+roundi(before.atk*.06)+19,"replaced wrist does not stack with previous")
	var boosted=hit(b,np);ck(boosted>plain and plain>0,"actual attack deals more in same seeded encounter")
	ck(savep(np).ok and readp().equipment_slots==np.equipment_slots and readp().equipped==np.equipped and readp().inventory==JSON.parse_string(JSON.stringify(np.inventory)),"multi-slot round trip")
	var rr=readp();sim.start(rr,4);var mp0=sim.units.hero1.max_mp;ck(g.equip(rr,"110030").ok and rr.equipped=="110030" and Gear.worn(rr,"ear")=="150020","replace charm without overriding earring");sim.start(rr,4)
	ck(sim.units.hero1.max_mp>mp0 and g.unequip(rr,"wrist").ok and not rr.equipment_slots.has("wrist") and rr.inventory["121000"]==1,"real new MP and unload without quantity loss")
	var corrupt=rr.duplicate(true);corrupt.equipment_slots="invalid";var saved=corrupt.duplicate(true);ck(not g.equip(corrupt,"121000").ok and corrupt==saved,"invalid new slot structure untouched")
	var sh=Shop.new();if not ck(sh.load_local(src).ok,"verified shop"):finish();return
	p.gold=1000;var opening=p.gold;var q=sh.quote(p,"111020");if not ck(q.ok and q.message.contains("仅入包") and sh.commit(p,q.quote.token,savep).ok,"underlevel purchase with warning"):finish();return
	var saved_before=JSON.stringify(readp());ck(p.inventory["111020"]==1 and p.gold==opening-385 and not sh.wear(p,"111020",savep).ok and JSON.stringify(readp())==saved_before,"underlevel purchase saved but wear refused")
	for id in ["120000","121000"]:
		q=sh.quote(p,id);ck(q.ok and q.quote.price==13 and sh.commit(p,q.quote.token,savep).ok and sh.wear(p,id,savep).ok,"real introductory 13-silver wrist "+id)
	ck(readp().equipment_slots.wrist=="121000" and readp().inventory["120000"]==1 and readp().inventory["121000"]==1 and not sh.sell(p,"121000").ok,"two purchases persist correctly, no resale")
	var path=ProjectSettings.globalize_path("user://bad-source")
	DirAccess.make_dir_recursive_absolute(path+"/ini/sdb_tsv")
	var copy1=DirAccess.copy_absolute(src+"/ini/EquipmentName.ini",path+"/ini/EquipmentName.ini")
	var copy2=DirAccess.copy_absolute(src+"/ini/shop.dat",path+"/ini/shop.dat")
	var originalf=FileAccess.open(src+"/ini/sdb_tsv/ItemType.tsv",FileAccess.READ);var badfile=FileAccess.open(path+"/ini/sdb_tsv/ItemType.tsv",FileAccess.WRITE);var hdr=originalf.get_line();badfile.store_line(hdr);var col=hdr.split("\t").find("uPrice")
	while not originalf.eof_reached():
		var line=originalf.get_line();var k=line.get_slice("\t",0)
		if k not in Gear.IDS:continue
		if k=="121000":
			var ps=line.split("\t",true);ps[col]="1";line="\t".join(ps)
		badfile.store_line(line)
	badfile.close();var prev=p.duplicate(true)
	ck(copy1==OK and copy2==OK and not sh.load_local(path).ok and not sh.quote(p,"121000").ok and p==prev,"changed valid-looking source price locks whole store; cannot mint value")
	var saved_load=rr.duplicate(true);ck(not b.load_accessories(path).ok and b.catalog.items.size()==2,"invalid rescan removes old runtime cache");sim.start(rr,4);ck(rr==saved_load and sim.units.hero1.atk==before.atk,"unsupported gear stays in save, no unverified bonuses")
	ck(b.load_accessories(src).ok and b.catalog.items.size()==17,"rescan valid again restores verified items")
	var preview=Gear.preview_delta(p,b,"120000")
	ck(preview.contains("生命") and preview.contains("攻击-"),"wrist swap preview exposes actual tradeoff")
	var bag=Bag.new();root.add_child(bag);p.inventory["1100000"]=1;bag.setup(p,g,src)
	var mi=bag.owned.find("1100000")
	if ck(mi!=-1,"medicine exists in actual bag"):bag.cells[mi].pressed.emit()
	ck(bag.wear.disabled and not bag.detail.text.contains("物品 1100000") and bag.detail.text.contains("小还丹") and bag.detail.text.contains("3000"),"verified inventory medicine name, effect and where to use; cannot equip")
	bag.free()
	evidence={"source_items":b.catalog.items.size(),"slots":slots,"base_atk":before.atk,"same_seed_plain_hit":plain,"same_seed_fully_dressed_hit":boosted,"underlevel_local_price":385,"wrist_local_price":13,"old_slot":old.equipped}
	finish()
