extends "res://tests/golden_purse_guard.gd"
const Bk=preload("res://rules/rule_book.gd")
const A=Mall.State
const Box="2010037"
const Target="110013"
func done():print("SPIRIT_PLUS8_SOURCE ",JSON.stringify({"checks":count,"errors":errors,"persisted_profile_changes":0}));quit(0 if errors.is_empty() else 1)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-plus8-guard-"):quit(3);return
	var path=args[0];var orig=Disk.unpack_slot(Disk.read_json(args[1]).value).profile;var sha=FileAccess.get_sha256(args[1])
	var b=Bk.new();b.setup();b.load_accessories(path);b.load_quality(path);b.load_additions(path)
	var mall=Mall.new();var smith=Mall.Add.new()
	if not ck(mall.prepare(path,true,b) and smith.setup(path,b.addition_source),"exact original 5670 shop and consumer sources"):done();return
	var r=mall.goods[Box]
	if not ck(r.route=="addition" and mall.addition_grade(r)==8 and r.price==5400 and smith.stone_points(8)==9000 and r.list[0].cat=="501","original shelf/category/price, rank and accumulated points"):done();return
	ck(A.pack_id(8)==Box and A.STONE=="8003020" and smith.facts.tier_current(8,true),"independent original pack & stone/action verification")
	ck(mall.goods[A.PACK].route=="addition" and mall.addition_grade(mall.goods[A.PACK])==1,"existing original +1 stays available")
	for i in [2,3,4,5,6,7,9,10,11]:
		ck(mall.goods.get(A.pack_id(i),{}).get("route","")!="addition","no new unrequested premium tier "+str(i))
	for key in ["price","list","szName","strDesc"]:
		var bad=r.duplicate(true);bad[key]={"price":5399,"list":[{"cat":"500","flags":16}],"szName":"+8","strDesc":"获得1颗道具"}[key]
		ck(mall.addition_grade(bad)==0,"reject wrong original "+key)
	if not ck(Mall.ledger(orig).balance==5 and not mall.quote(orig,Box).ok,"insufficient actual old wallet not charged"):done();return
	var issued=mall.inventory_candidate(orig,Box,true)
	if not ck(issued.ok and issued.profile.inventory.get(Box)==1 and A.material_quantity(A.inspect(issued.profile),"packs",8)==1 and A.material_quantity(A.inspect(issued.profile),"packs",1)==0,"pure counter candidate produces correctly graded sealed box, not a stone"):done();return
	var c=issued.profile;var before=c.duplicate(true);var g=smith.quote(c,"open","",8)
	ck(g.ok and not smith.commit(c,g.token,refuse).ok and c==before,"refused save does not lose +8 pack")
	g=smith.quote(c,"open","",8);if not ck(smith.commit(c,g.token,accept).ok,"open original rank exactly once in memory"):done();return
	ck(not c.inventory.has(Box) and c.inventory[A.STONE]==2 and A.material_quantity(A.inspect(c),"stones",8)==1 and A.material_quantity(A.inspect(c),"stones",1)==1 and not smith.quote(c,"open","",8).ok,"old +1 and new +8 distinct despite common base ID, no repeat open")
	g=smith.quote(c,"add",Target,8)
	if not ck(g.ok and g.piece.uid==1 and g.piece.rank==8 and g.points_added==9000 and g.overflow==0,"actual original-eligible marked piece, no arbitrary set-rank"):done();return
	before=c.duplicate(true);smith.cancel();ck(not smith.commit(c,g.token,accept).ok and c==before,"cancel leaves every field unchanged")
	g=smith.quote(c,"add",Target,8);ck(not smith.commit(c,g.token,refuse).ok and c==before,"failed persistence leaves mark and inventory unchanged")
	g=smith.quote(c,"add",Target,8);if not ck(smith.commit(c,g.token,accept).ok,"same-UID cumulative result in memory"):done();return
	ck(c.inventory[A.STONE]==1 and A.material_quantity(A.inspect(c),"stones",8)==0 and A.material_quantity(A.inspect(c),"stones",1)==1 and not smith.quote(c,"add",Target,8).ok,"second apply impossible; +1 not consumed")
	# A later +8 stone would add 9000 to existing +8, reaching +9, NOT +16 or resetting.
	var two=mall.inventory_candidate(c,Box,true)
	if not ck(two.ok,"construct independent second controlled item, not a paid or persisted order"):done();return
	var c2=two.profile;g=smith.quote(c2,"open","",8);smith.commit(c2,g.token,accept);g=smith.quote(c2,"add",Target,8)
	ck(g.ok and g.piece.rank==9 and g.piece.points==0 and g.piece.uid==1,"pre-existing +8 plus one +8 stone yields +9")
	var pathcfg=Mall.Add.LOCAL
	var f=FileAccess.open(pathcfg,FileAccess.WRITE);f.store_string('{"grade8_points_override":45}');f.close();var adjusted=Mall.Add.new();adjusted.setup(path,b.addition_source)
	ck(adjusted.stone_points(8)==45 and mall.goods[Box].price==5400,"explicit local uncertain points override, original price does not change")
	f=FileAccess.open(pathcfg,FileAccess.WRITE);f.store_string('{"grade8_points_override":-1}');f.close();ck(Mall.Add.config().is_empty(),"invalid value disables rather than silently defaulting")
	ck(FileAccess.get_sha256(args[1])==sha,"original earned seed bytes unchanged");done()
