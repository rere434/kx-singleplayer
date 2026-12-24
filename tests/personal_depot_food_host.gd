extends "res://tests/personal_item_depot_host.gd"
const T=preload("res://game/personal_depot_tabs.gd")
const Kitchen=preload("res://game/cooking.gd")
const FLOUR="4240020"
const NOODLE="4240040"
const HERB="4135103"
const STOVE="centercity03/301,266"
var kitchen=Kitchen.new()
func accept(r:Dictionary)->bool:
	if not r.get("ok",false):print("KITCHEN ",r);return false
	var ret=persist(r.profile)
	if not ret.ok:return false
	p.clear();p.merge(r.profile,true);return true
func report()->Dictionary:return Disk.unpack_slot(Disk.read_json(S).value).profile
func simmer():
	var end=int(kitchen.ledger(p).job.end)
	while int(Time.get_unix_time_from_system())<end:await create_timer(.25).timeout
func run():
	var ar=OS.get_cmdline_user_args()
	if ar.size() not in [2,3] or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=ar[0];p=report();rev=FileAccess.get_sha256(S);var before=p.duplicate(true);var resume=ar.size()==3 and ar[2]=="--resume-food-in-bank"
	if not ck(p.wins==13 and p.inventory.get(HERB)==1 and T.herbs(p).get("rev")==2 and ((p.gold==932 and not p.has(T.F) and not p.has(Kitchen.KEY)) if not resume else (p.gold==925 and T.foods(p).get("rev")==1 and T.available(T.foods(p),FLOUR)==1 and not p.inventory.has(FLOUR) and kitchen.ledger(p).job.is_empty())),"actual 13-win field material and earlier M101 withdrawal; fresh seed 932 silver or resume already self-produced, genuinely housed flour at 925"):done();return
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"centercity03") and w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"authored bank test floor and source NPC position"):done();return
	w.source_quest_requested.connect(entered);for i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"arrive and press F: real QB bank window"):done();return
	for i in 1000:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	pop.tab_buttons.food.pressed.emit();var shelf=pop.food
	if not ck(pop.live() and pop.tab=="food" and shelf.names.size()==304 and shelf.names.get(FLOUR)=="面粉" and shelf.names.get(NOODLE)=="面条" and shelf.options(p).is_empty(),"original cooking tab validates 304 real recipe inputs; opens with empty eligible bag"):print(shelf.info);done();return
	var stacks=0
	for id in shelf.names:
		if T.limit(id)==99:stacks+=1
	ck(stacks==279 and T.limit(FLOUR)==1 and not shelf.names.has(HERB) and not shelf.names.has("8004004") and not shelf.names.has("4251020"),"279 stackable /25 nonstack, herbal grade, seasoning alias and expiring plate not admitted")
	if not ck(kitchen.prepare(ar[1]) and kitchen.settings.learn_fee==2 and kitchen.settings.price_divisor==100 and kitchen.settings.time_divisor==1,"real full cook and item sources, ordinary production prices and time, no QA price/time change"):done();return
	if not resume:
		if not ck(accept(kitchen.learn(p,"1001")) and accept(kitchen.learn(p,"1002")) and p.gold==928,"actually pay 2+2 for both original level-one cook recipes"):done();return
		var a=kitchen.offer(p,"1001")
		if not ck(a.ok and a.cost==3 and a.duration==35 and a.held.is_empty() and a.pantry.is_empty() and a.recipe.ingredients=={"4222010":1},"wheat one missing, natural source price 250 becomes three local silver"):done();return
		if not ck(accept(kitchen.start(p,"1001",STOVE)) and p.gold==925 and not kitchen.finish(p,STOVE).ok,"paid genuine production start, rejects premature claim"):done();return
		await simmer()
		if not ck(not kitchen.finish(p,"elsewhere").ok and accept(kitchen.finish(p,STOVE)) and p.inventory.get(FLOUR)==1 and shelf.options(p)==[FLOUR],"original 35s elapse then actual flour is made; no other receipt can claim it"):done();return
		var held=kitchen.offer(p,"1002")
		if not ck(held.ok and held.cost==9 and held.held=={FLOUR:1} and held.pantry.is_empty(),"flour already in backpack reduces 1350 nominal shortfall to 850"):done();return
		pop.choose(FLOUR);pop.cell_clicked(3);rejected=true;pop.approve.pressed.emit();rejected=false
		if not ck(p.inventory.get(FLOUR)==1 and not p.has(T.F),"cancel on failed storage write; flour stays in bag"):done();return
		pop.choose(FLOUR);pop.cell_clicked(3);pop.approve.pressed.emit()
	var mid=report();var s=T.foods(mid)
	if not ck(s.get("slots",{}).get("4",{}).get("id")==FLOUR and int(s.slots.get("4",{}).get("n",0))==1 and not mid.inventory.has(FLOUR) and mid[T.H]==before[T.H] and mid.inventory.get(HERB)==1 and mid.gold==925,"exact self-made flour cold stored once; no transfer to herbs, pet or carried stock"):done();return
	var forged=mid.duplicate(true);forged.inventory[FLOUR]=1
	ck(not shelf.prepare(forged,"deposit",FLOUR,4).ok and shelf.prepare(forged,"deposit",FLOUR,5).ok and kitchen.offer(forged,"1002").held=={FLOUR:1} and kitchen.offer(forged,"1002").pantry.is_empty(),"isolated equivalent two-item controls: flour cannot stack in one cell and bag is prioritized over storage")
	var bad=mid.duplicate(true);bad[T.F].slots["4"].n=2
	ck(not kitchen.offer(bad,"1002").ok and not kitchen.start(bad,"1002",STOVE).ok,"malformed food stock refuses paid shortcut")
	var q=kitchen.offer(mid,"1002")
	if not ck(q.ok and q.cost==9 and q.pantry=={FLOUR:1} and q.held.is_empty() and q.lines==[["面粉",1,0,500,0,1],["盐",1,1,50,0,0],["鸡蛋",1,1,800,0,0]],"one exact flour drawn from food tab; only salt 50 and egg 800 replenished for nine local silver"):done();return
	var backed=kitchen.start(p,"1002",STOVE);rejected=true;var pass_=accept(backed);rejected=false
	if not ck(not pass_ and report()==mid and T.available(T.foods(p),FLOUR)==1 and p.gold==925,"failed pan-to-disk write preserves actual flour, money, and empty cooking job"):done();return
	if not ck(accept(kitchen.start(p,"1002",STOVE)) and p.gold==916 and T.foods(p).slots.is_empty() and not p.inventory.has(FLOUR) and not kitchen.start(p,"1002",STOVE).ok,"once only at real start: one stored unit and nine silver gone, active order blocks replay"):done();return
	await simmer()
	if not ck(accept(kitchen.finish(p,STOVE)) and not kitchen.finish(p,STOVE).ok,"real noodle claim after the second 35s clock; cannot replay claim"):done();return
	var end=report();var l=kitchen.ledger(end)
	if not ck(end.inventory.get(NOODLE)==1 and not end.inventory.has(FLOUR) and end.gold==916 and end.wins==13 and saves==(2 if resume else 7) and T.foods(end).rev==2 and T.foods(end).slots.is_empty() and end[T.H]==before[T.H] and end.singleplayer_herb_forage==before.singleplayer_herb_forage and end.inventory.get(HERB)==1 and l.plates.is_empty(),"cold earned end: one noodle, seven guarded writes, original herbs untouched; intermediate ingredients not fresh dishes"):done();return
	print("ACTUAL_FOOD_CHAIN ",JSON.stringify({"source_inputs":304,"stack99":279,"nonstack":25,"costs":[2,2,3,9],"source_waits":[35,35],"food_row":"slot4 ×1→0","noodle":end.inventory[NOODLE],"silver":end.gold,"wins":end.wins}));done()
