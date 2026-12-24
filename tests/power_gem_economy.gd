extends "res://tests/gem_worker_host.gd"
const Gear=preload("res://game/accessory_catalog.gd")
const Growth=preload("res://game/progression.gd")
const LocalPower=preload("res://game/local_battle_power.gd")
const Settings=preload("res://game/school_counter_passives.gd")
const Pair=preload("res://game/paired_reserve.gd")
const ID="140030"
const LOW="8001001"
const MID="8001002"
const HIGH="8001003"
func score(pf)->Dictionary:return LocalPower.read(pf,b,{},Settings.settings())
func one(s,op,stone)->bool:
	var q=s.quote(p,op,"",stone)
	return q.ok and s.commit(p,q.token,write).ok
func purchase(pg,stone)->bool:
	if not choose_gear(pg,ID):return false
	var has=false
	for i in pg.gem_picker.item_count:
		if pg.gem_picker.get_item_metadata(i)==stone:
			pg.gem_picker.select(i);pg.gem_picker.item_selected.emit(i);has=true;break
	if not has:return false
	pg.select_hole(2);pg.request("replace")
	if pg.token<=0 or int(pg.system.pending.quote.cost)!=12 or pg.confirm.text!="确认销毁旧石并替换":return false
	pg.confirm.pressed.emit();return State.record(p,ID).socket.gem2==stone
func fuse(pg,rank,stone)->bool:
	pg.pick_family(LOW);pg.pick_tier(rank);pg.fuse_button.pressed.emit()
	if pg.token<=0 or pg.system.pending.quote.result_item!=stone:return false
	pg.confirm.pressed.emit();return int(p.inventory.get(stone,0))==1
func gear_swap(g,wear:bool)->bool:
	var c=p.duplicate(true);var r=g.equip(c,ID) if wear else g.unequip(c,"ring")
	if not r.ok or not write(c).ok:return false
	p.clear();p.merge(c);return true
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var actual=args[1];var seed=Disk.read_json(args[2])
	var first=Disk.write_first_slot(SLOT,seed.value);revision=first.sha256;p=Disk.unpack_slot(seed.value).profile
	if not ck(first.ok and p.wins==35 and p.gold==9026 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base) and b.load_sockets(base) and b.load_durability(base),"unchanged 35-win save and authenticated native catalogs"):done();return
	for id in [LOW,MID,HIGH]:
		var x=b.socket_source.gem_catalog.get(id,{})
		if not ck(x.get("live",false) and x.kind=="power" and x.source_numeric and x.where=="所有装备" and x.value==[2,4,5][int(x.rank)-1] and b.socket_source.row(ID).gems.has(id),"original exact description, all-slot mask and numeric proof for "+id):done();return
	var both=b.socket_source.fusion_recipe(LOW,true);var hi=b.socket_source.fusion_recipe(MID,true)
	if not ck(both.quantity==10 and both.output==MID and hi.quantity==30 and hi.output==HIGH and b.socket_source.fusion_recipe(HIGH).is_empty(),"10/30 exact same-family admission and no fourth level"):done();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth"),"this is a terrain fixture, not the cloud's original city"):done();return
	w.add_child(h);h.setup(w,p,base,write,b)
	var base_score=score(p);var g=Growth.new().setup(b);var rest=p.local_paired_jewelry_v1.duplicate(true)
	if not ck(Gear.worn(p,"ring")=="" and State.record(p,ID).uid==7 and State.record(p,ID).socket.gem2=="8001010" and gear_swap(g,true),"actual original primary ring UID7 worn, no new gear issued"):done();return
	var worn_score=score(p);var steady=Gear.apply_stats(p,b.catalog.items,[2500,500,300],"sum_round_once")
	if not ck(not base_score.is_empty() and not worn_score.is_empty() and int(worn_score.gems)==int(base_score.gems),"old speed/experience stones do not themselves grant battle power"):done();return
	var normal=Smith.new();normal.setup(base,b.socket_source)
	if not ck(one(normal,"buy_gem",LOW) and int(p.gold)==9002 and score(p).total==worn_score.total,"24 real silver for low; loose gem grants no score"):done();return
	if not ck(await mark_and_visit("8298",Vector2i(6,4)),"actual source-only map marker → F → Lu"):done();return
	h.shop.pressed.emit();var ctr=h.page;ctr.open("jewel")
	if not ck(purchase(ctr.child,LOW) and score(p).gems==worn_score.gems+2 and score(p).total==worn_score.total+2 and int(p.gold)==8990,"original +2 ONLY on wearing body; first actual replacement consumes one gem/12"):done();return
	ctr.child.back_requested.emit();ctr.open("fusion");var pg=ctr.child
	if not ck(not pg.family_buttons[LOW].disabled and pg.family_buttons.size()==7 and buy_outside(normal,LOW,240,10) and fuse(pg,1,MID),"10 paid lows ->1 real mid; corresponding seventh original family visible"):done();return
	pg.back_requested.emit();ctr.open("jewel")
	if not ck(purchase(ctr.child,MID) and score(p).gems==worn_score.gems+4 and score(p).total==worn_score.total+4,"source +4 replaces low, does not accumulate past material"):done();return
	ctr.child.back_requested.emit();ctr.open("fusion");pg=ctr.child
	if not ck(buy_outside(normal,MID,1680,30) and fuse(pg,2,HIGH) and not p.inventory.has(MID) and int(p.gold)==7058,"30 new real mids needed, worn previous mid cannot be reused"):done();return
	pg.back_requested.emit();ctr.open("jewel")
	if not ck(purchase(ctr.child,HIGH) and int(p.gold)==7046 and score(p).gems==worn_score.gems+6 and score(p).total==worn_score.total+6,"source +5 and universal high +1 exactly once; same UID7 and 12 fee"):done();return
	h.close()
	if not ck(Gear.apply_stats(p,b.catalog.items,[2500,500,300],"sum_round_once")==steady and p.local_paired_jewelry_v1==rest and State.record(p,ID).socket.gem=="8001016","no fake HP/MP/attack or changes to second same-type object/first hole"):done();return
	if not ck(gear_swap(g,false) and score(p).total==base_score.total and State.record(p,ID).socket.gem2==HIGH,"actual unequip removes exactly wearer's score and leaves material in host"):done();return
	if not ck(gear_swap(g,true) and score(p).total==worn_score.total+6,"real re-equip restores one copy, no stacking"):done();return
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(cold.ok and int(cold.profile.gold)==7046 and not cold.profile.inventory.has(LOW) and not cold.profile.inventory.has(MID) and not cold.profile.inventory.has(HIGH) and State.record(cold.profile,ID).uid==7 and score(cold.profile)==score(p),"cold disk confirms exact 1980 silver, cleared remaining materials, stable UID and score"):done();return
	print("POWER_GEM_ECONOMY ",JSON.stringify({"silver":p.gold,"delta":[2,4,6],"uid":7,"writes":writes,"worn_before":worn_score,"worn_after":score(cold.profile)}));done()
