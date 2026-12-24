extends SceneTree
## Real previous ownership receipts/physical markers, but all candidate
## changes are detached memory. High simple variant explicitly author-created
## only after proving real complex original remains refused; no gameplay
## removes those marks, no fake actual win, no source slot write.
const W=preload("res://game/second_weapon_slot.gd")
const X=preload("res://game/weapon_exchange.gd")
const A=W.A
const Book=preload("res://rules/rule_book.gd")
const Forge=preload("res://game/equipment_forge.gd")
const School=preload("res://game/school_weapon.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Sim=preload("res://game/battle_sim.gd")
const Disk=preload("res://app/persistence.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const Titles=preload("res://game/premium_weapon_title.gd")
var n=0;var errs=[];var writes=0;var declines=0;var evidence={}
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	n+=1
	if not v:errs.append(s);printerr("GRADED_RESERVE_FAIL ",s)
	return v
func save(_p:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func deny(_p:Dictionary)->Dictionary:declines+=1;return {"ok":false}
func same(x,y)->bool:return Same.same_data(x,y)
func done():print("GRADED_RESERVE_GUARD ",JSON.stringify({"checks":n,"errors":errs,"memory_accepts":writes,"memory_denials":declines,"real_slots_written":0,"evidence":evidence}));quit(0 if errs.is_empty() else 1)
func select_action(svc,p,id:String,op:String)->bool:
	return svc.select_item(id) and svc.quote(p,op).ok and svc.commit(p,save).ok
func battle(p,b,svc,root_:String,hand:String,second:String)->bool:
	b.iron_weapon_facts=svc.facts_for(hand)
	var s=Sim.new().setup(b);s.start(p,441)
	X.enable(s,p,root_)
	if not ck(not s.weapon_pair.is_empty() and s.weapon_pair.data.has(hand) and s.weapon_pair.data.has(second),"real battle entry source/two actual held candidates "+s.weapon_note):return false
	var u=s.units.hero1;var initial=int(u.atk);var hp=int(u.hp);var mp=int(u.mp);var speed=int(u.spd);var before_power=u.get(X.Counter.Power.KEY,{}).duplicate(true)
	var rows=s.weapon_pair.data;var r0=rows[hand];var r1=rows[second]
	# Explicit controlled owner turn, no fabricated rewards or ordinary win.
	# Preserve real default action cost, and assert that the same round cannot replay.
	s.actor="hero1"
	if not ck(X.can(s) and r1.uid==int(W.piece(p,second).uid) and r0.attack!=r1.attack and r1.verified_range and r0.verified_range and same(before_power,r0.get("power",{})),"actual source/range/weapon identity and separate unstacked initial power"):return false
	var old=p.duplicate(true);var ans=X.perform(s)
	if not ck(ans.ok and u.atk==initial+int(r1.attack)-int(r0.attack) and u.battle_weapon_item==second and u.right_hand==r1.visual and int(u.hp)==hp and int(u.mp)==mp and int(u.spd)==speed and u.get(X.Counter.MELEE,false)==r1.melee and same(u.get(X.Counter.Power.KEY,{}),r1.get("power",{})) and same(p,old),"actual activity switches exactly attack/range/appearance/power, no HP/MP/initiative or real slot side effect"):return false
	if not ck(not X.can(s) and s.weapon_pair.serial==1 and X.wear_hand(p,s.snapshot())==second,"original action consumed, same-round replay blocked, real active UID for wear routing"):return false
	var swapped=int(u.atk)
	# Advance just the controlled test turn, not a fabricated fight victory.
	s.round_no+=1;s.actor="hero1"
	if not ck(X.perform(s).ok and u.atk==initial and u.battle_weapon_item==hand and u.get(X.Counter.MELEE,false)==r0.melee and same(u.get(X.Counter.Power.KEY,{}),before_power) and s.weapon_pair.serial==2 and X.wear_hand(p,s.snapshot())==hand and same(p,old),"one next legal round returns exact attack/active hand and unchanged profile, no stacked bias"):return false
	evidence[second]={"from":hand,"uid":r1.uid,"attacks":[initial,swapped,int(u.atk)],"melee":[r0.melee,r1.melee,r0.melee],"visual":[r0.visual,r1.visual],"power":[r0.get("power",{}).get("total",0),r1.get("power",{}).get("total",0)],"old_saved_hand":Iron.hand(p)}
	return true
func run():
	var args=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if args.size()!=4 or not home.get_file().begins_with("kx-native-graded-reserve-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(3);return
	var src=args[0];var seed_old=[];var hashes=[]
	for i in range(1,4):
		hashes.append(FileAccess.get_sha256(args[i]))
		seed_old.append(Disk.unpack_slot(Disk.read_json(args[i]).value).profile)
	var role3=seed_old[0];var premium=seed_old[1];var legacy=seed_old[2]
	if not ck(role3.wins==13 and Iron.hand(role3)=="431121" and A.record(role3,"431121").uid==3 and A.record(role3,"431121").has("socket") and premium.wins==3 and Titles.issued(premium,"570004") and W.valid(legacy),"three existing real old owners/actual prior swap receipt and raw paid premium mark"):done();return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.load_additions(src);b.armor.load_local(src,b.quality_source.armor_grade);b.pet_arts.path=src
	var p=role3.duplicate(true);var f=Forge.new()
	if not ck(f.load_local(src,b).ok and W.piece(p,"431121").is_empty(),"real actual original socket-marked weapon remains locked"):done();return
	var svc=f.weapon_source.actual_service(p);var old_mark=A.record(p,"431121").duplicate(true)
	if not ck(svc!=null and svc.quote(p,"train").ok and svc.commit(p,save).ok,"controlled real previous unspent win and source rank14"):done();return
	var stone=f.quote(p,Forge.STONE)
	if not ck(stone.ok and f.commit(p,stone.token,save).ok,"held prior silver uses existing one original strengthened material"):done();return
	var upgrade=f.quote(p,"431121")
	if not ck(upgrade.ok and f.commit(p,upgrade.token,save).ok and same(A.record(p,"431131"),old_mark) and W.piece(p,"431131").is_empty() and p.wins==role3.wins,"true M105 131 candidate same UID/complex marker; still no stripping or registration"):done();return
	var never_stripped=p.duplicate(true)
	# Controlled author fixture: a simple +1 variant of that exact source level.
	# Do not use a production operation to remove/return its gems, and do not
	# write or claim that the real older weapon lacked those actual sockets.
	var plain=p.duplicate(true);plain[A.KEY].pieces["431131"].erase("socket")
	if not ck(same(p,never_stripped) and A.record(p,"431131").has("socket") and W.effect_ready(plain,"431131",b.addition_source,src),"author-only simple mark; real complex original unchanged and no actual gem refunded"):done();return
	if not ck(select_action(svc,plain,"440000","buy") and select_action(svc,plain,"440000","wear"),"actual existing real source and available candidate silver, melee class separate from native ranged wheel"):done();return
	var before=plain.duplicate(true)
	ck(not W.store(plain,"431131",svc,false,deny).ok and same(plain,before),"rejected durable reserve write no effect, no change to receipt or marker")
	if not ck(W.store(plain,"431131",svc,false,save).ok and W.valid(plain) and plain[W.KEY].uid==3 and plain[W.KEY].item=="431131" and Iron.hand(plain)=="440000" and same(A.record(plain,"431131"),before[A.KEY].pieces["431131"]),"actual original high graded second hand with exact same controlled simple UID, no out-of-battle stacking"):done();return
	var cold=JSON.parse_string(JSON.stringify(plain))
	ck(W.valid(cold) and W.same(cold[W.KEY],plain[W.KEY]) and A.record(cold,"431131").rank==1,"real JSON cold independent high slot")
	var bad=cold.duplicate(true);bad[W.KEY].uid=999
	ck(not W.valid(bad),"corrupt UID does not become another real slot")
	bad=cold.duplicate(true);bad.inventory["431131"]=2
	ck(not W.valid(bad),"duplicate high weapon inventory cannot stand for unique reserve")
	bad=cold.duplicate(true);bad[A.KEY].pieces["431131"].socket=old_mark.socket
	ck(not W.valid(bad) and not W.piece(bad,"431131").size(),"not silently stripping actual incompatible gem mark")
	bad=cold.duplicate(true);bad["local_personal_item_depot_v1"]={"owner":W.owner(cold),"slots":{"1":{"id":"431131"}}}
	ck(not W.valid(bad),"bank-held copy cannot also be a second weapon")
	if not battle(cold,b,svc,src,"440000","431131"):done();return
	ck(W.store(cold,"431131",svc,true,save).ok and not cold.has(W.KEY) and A.record(cold,"431131").uid==3 and cold.inventory.get("431131")==1,"unregister once, no item consumption")
	# Separate actual premium grade4 source, real order retained.
	var pm=premium.duplicate(true);var ps=School.new()
	if not ck(ps.load_catalog(src,pm,b.quality_source.weapon_grade) and select_action(ps,pm,"570000","buy") and select_action(ps,pm,"570000","wear"),"use actual old premium owner's silver for one isolated ordinary dagger candidate"):done();return
	var order=pm[Titles.ORIGIN].duplicate(true);var title=pm[Titles.KEY].duplicate(true)
	if not ck(W.store(pm,"570004",ps,false,save).ok and W.valid(pm) and pm[W.KEY].proof=="premium_title" and pm[W.KEY].uid==1 and Titles.issued(pm,"570004"),"actual old 98 premium, current grade4/UID1, independent title"):done();return
	if not battle(pm,b,ps,src,"570000","570004"):done();return
	ck(same(pm[Titles.ORIGIN],order) and same(pm[Titles.KEY],title) and Iron.hand(pm)=="570000" and W.valid(JSON.parse_string(JSON.stringify(pm))),"premium order, current title and actual cold slot preserved; no false second purchase")
	for i in range(1,4):ck(FileAccess.get_sha256(args[i])==hashes[i-1],"real historical source byte-identical #"+str(i))
	done()
