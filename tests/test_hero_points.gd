extends SceneTree
const Growth=preload("res://game/hero_growth.gd")
const Rules=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var count:=0
var failures=[]
func ck(v,msg:String)->bool:
	count+=1
	if not v:failures.append(msg);printerr(msg)
	return bool(v)
func _initialize()->void:
	var root_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_path=a.trim_prefix("--asset-root=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-points-") and not root_path.is_empty(),"isolated test and genuine asset root"):done();return
	var m=Growth.new()
	var init=m.prepare(root_path,13)
	if not ck(init.ok,"read real point/attribute/school/scheme tables: "+str(init)):done();return
	ck(m.schools.size()==6,"all six school profiles")
	ck(m.total[1]==12 and m.total[13]==26 and m.total[16]==32,"same two source curves confirm cumulative points")
	ck(m.group[2].name=="蓬莱" and m.group[2].rates[1]==[6500,2200,1800,1400,1000],"Penglai table matches official independent five growth rates")
	var rb=Rules.new();rb.setup();rb.hero_training=m
	var pg=preload("res://game/progression.gd").new().setup(rb)
	var profile=pg.new_profile();profile.level=16;var baseline:Dictionary=profile.duplicate(true)
	var s=m.status(profile,2)
	ck(s.ok and not s.enabled and s.anchor==13 and s.earned==6,"legacy profile previews earned since starting baseline only")
	ck(m.bonus(profile)==[0,0,0,0,0] and profile==baseline,"no silent rebalance before opting in")
	var en=m.preview(profile,"enable",{"school":2,"mode":"manual"})
	if not ck(en.ok and en.view.reserve==6 and en.view.alloc==[0,0,0,0,0] and en.view.fixed==[2,2,2,2,1],"six free, nine fixed; opt-in"):done();return
	var val=en.next_profile
	ck(not m.preview(val,"enable",{}).ok and profile==baseline,"no repeated activation; initial preview didn't mutate")
	for x in [[-1,0,0,0,0],[7,0,0,0,0],[1.9,0,0,0,0],[0,0,0,0,0],["1",1,1,1,1],[1,2,3]]:
		ck(not m.preview(val,"assign",{"points":x}).ok,"reject invalid point allocation "+str(x))
	var add=m.preview(val,"assign",{"points":[6,0,0,0,0]})
	if not ck(add.ok and add.view.reserve==0 and add.view.bonus==[52,4,3,2,1],"Penglai six HP plus fixed contributes bounded stats"):done();return
	var after=add.next_profile
	ck(m.status(val).reserve==6 and m.status(after).reserve==0,"atomic candidate, other unchanged")
	ck(not m.preview(after,"assign",{"points":[1,0,0,0,0]}).ok,"reject overspend with empty pool")
	var base=Sim.new().setup(rb);base.start(profile,273);var powered=Sim.new().setup(rb);powered.start(after,273)
	for pair in [["max_hp",52],["max_mp",4],["atk",3],["def",2],["spd",1]]:
		ck(powered.units.hero1[pair[0]]==base.units.hero1[pair[0]]+pair[1] and powered.units.hero2[pair[0]]==base.units.hero2[pair[0]],"real battle difference "+pair[0])
	var reload=JSON.parse_string(JSON.stringify(after))
	ck(m.status(reload).bonus==add.view.bonus,"numeric values survive JSON save/load")
	var rst=m.preview(reload,"reset")
	if not ck(rst.ok and rst.view.reserve==6 and rst.view.bonus[0]<52 and rst.view.reset_today,"one free reset returns free points only"):done();return
	ck(not m.preview(rst.next_profile,"reset").ok and not m.preview(m.preview(rst.next_profile,"assign",{"points":[0,1,0,0,0]}).next_profile,"reset").ok,"no paid or repeated reset today")
	var change=m.preview(rst.next_profile,"mode",{"mode":"auto"})
	ck(change.ok and change.view.reserve==0 and change.view.alloc==[0,0,0,6,0],"real source automatic recommendation for Penglai")
	var at=change.next_profile.duplicate(true);at.level=17
	ck(m.status(at).earned==8 and m.status(at).alloc==[0,0,0,8,0],"automatic growth in both extra points, nonmutating")
	var dup=after.duplicate(true);dup.hero_training.alloc[0]=7
	ck(not m.status(dup).ok and not m.preview(dup,"reset").ok,"corrupt ledger rejected")
	dup=after.duplicate(true);dup.hero_training.src="changed";ck(not m.status(dup).ok,"signature/version mismatch not silently accepted")
	dup=after.duplicate(true);dup.hero_training=null;ck(not m.status(dup).ok,"invalid null ledger not treated as new")
	for id in m.schools:
		var auto=m.preview(profile,"enable",{"school":id.id,"mode":"auto"});ck(auto.ok and m._sum(auto.view.alloc)==6 and auto.view.reserve==0,"auto allocation exactly fills original pool: "+id.name)
	var above=at.duplicate(true);above.level=int(m.rules.highest_verified_level)+10;var top=at.duplicate(true);top.level=int(m.rules.highest_verified_level)
	ck(m.status(above).ok and m.status(above).bonus==m.status(top).bonus and m.status(above).earned==m.status(top).earned and m.status(above).level==above.level,"continue beyond verified range without inventing new points or blocking battles")
	var bad=Growth.new();ck(not bad.prepare("/__kx_missing_points_root__",13).ok and not bad.status(profile).ok,"unreadable external root fails closed")
	done()
func done()->void:print("HERO_POINTS_TEST ",JSON.stringify({"checks":count,"failures":failures}));quit(0 if failures.is_empty() else 1)
