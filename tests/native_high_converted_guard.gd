extends SceneTree
## M108: original alternate-line proofs and one prior genuine owned item.
## All callbacks write detached memory only; no source or historical save changes.
const Book=preload("res://rules/rule_book.gd")
const Forge=preload("res://game/equipment_forge.gd")
const Convert=preload("res://game/equipment_convert_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const State=preload("res://game/addition_state.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Premium=preload("res://game/premium_equipment.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const Policy=preload("res://game/equipment_convert_policy.gd")
const Routes=preload("res://game/converted_accessory_levels.gd")
var count=0;var errors=[];var accepted=0;var denied=0;var facts={}
func _initialize():run.call_deferred()
func ck(v:bool,label:String)->bool:
	count+=1
	if not v:errors.append(label);printerr("NATIVE_CONVERTED_200_FAIL ",label)
	return v
func accept(_p:Dictionary)->Dictionary:accepted+=1;return {"ok":true}
func deny(_p:Dictionary)->Dictionary:denied+=1;return {"ok":false}
func same(a,b)->bool:return Same.same_data(a,b)
func done():
	print("NATIVE_CONVERTED_200 ",JSON.stringify({"checks":count,"errors":errors,"memory_accepts":accepted,"memory_denials":denied,"source_slot_writes":0,"evidence":facts}));quit(0 if errors.is_empty() else 1)
func step(f,p,id:String,dest:String,m:Dictionary)->bool:
	var cash=int(p.gold);var old=f.stone_stock(p);var b=f.quote(p,Forge.STONE)
	if not b.ok or not f.commit(p,b.token,accept).ok:return false
	var q=f.quote(p,id)
	if not q.ok:printerr("M108 FORGE PREVIEW ",q)
	if not q.ok:return false
	var out=f.commit(p,q.token,accept)
	if not out.ok:printerr("M108 FORGE COMMIT ",out)
	return out.ok and out.dest==dest and int(p.gold)==cash-int(f.policy.advanced_stone_silver) and f.stone_stock(p)==old and not p.inventory.has(id) and p.inventory.get(dest)==1 and Gear.worn(p,"ear")==dest and same(State.record(p,dest),m)
func exchange(c,p,id:String,dest:String,m:Dictionary)->bool:
	var cash=int(p.gold);var n=int(p.inventory.get(Convert.Source.MATERIAL,0))
	var q=c.quote(p,"buy")
	if not q.ok or not c.commit(p,q.token,accept).ok:return false
	var before=p.duplicate(true)
	q=c.quote(p,"convert",id)
	if not q.ok:printerr("M108 CONVERT PREVIEW ",q)
	if not q.ok:return false
	if not ck(q.dest==dest and not c.commit(p,q.token,deny).ok and same(before,p),"declined write preserves exact previously bought stone, UID, slot, and money "+id):return false
	q=c.quote(p,"convert",id)
	if not q.ok:return false
	var out=c.commit(p,q.token,accept)
	if not out.ok:printerr("M108 CONVERT COMMIT ",out)
	return out.ok and out.dest==dest and int(p.gold)==cash-int(c.cfg.stone_silver)-int(c.cfg.convert_silver) and int(p.inventory.get(Convert.Source.MATERIAL,0))==n and not p.inventory.has(id) and p.inventory.get(dest)==1 and Gear.worn(p,"ear")==dest and same(State.record(p,dest),m)
func run():
	var a=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if a.size()!=3 or not home.get_file().begins_with("kx-native-converted-200-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or FileAccess.file_exists(Policy.OVER):quit(3);return
	var root_=a[0];var hashes=[FileAccess.get_sha256(a[1]),FileAccess.get_sha256(a[2])]
	var old=Disk.unpack_slot(Disk.read_json(a[1]).value).profile;var paid=Disk.unpack_slot(Disk.read_json(a[2]).value).profile
	var mark=State.record(old,"151054").duplicate(true);var companion=State.record(old,"141034").duplicate(true)
	if not ck(old.wins==20 and old.level==140 and old.gold==9408 and mark.uid==4 and mark.rank==9 and mark.socket.holes==1 and mark.socket.gem=="8001019" and mark.wear==70 and companion.uid==5 and State.protected_id(old,"141034"),"genuine 20-win produced alternate ear and independently bound ring, no fabricated UID or silver"):done();return
	var b=Book.new();b.setup()
	if not ck(b.load_accessories(root_).ok and b.load_quality(root_).ok and b.load_additions(root_) and b.load_sockets(root_) and b.load_durability(root_),"current original complete source consumers"):done();return
	b.armor.load_local(root_,b.quality_source.armor_grade)
	var f=Forge.new();var c=Convert.new()
	if not ck(f.load_local(root_,b).ok and c.setup(root_,b),"actual level and conversion services loaded"):done();return
	var q=b.quality_source
	if not ck(q.all_accessories().size()==474 and q.armor_grade.all_items().size()==800 and q.weapon_grade.all_rows().size()==1040 and q.converted.size()==27 and q.conversion_bases.size()==27 and q.shop_alternates.size()==2 and b.addition_source.converted_rows.size()==29 and b.socket_source.converted_items.size()==29 and b.wear_source.converted_items.size()==29 and f.goods.size()==2312 and f.paired_levels.size()==25 and f.paired_high.size()==24 and f.advanced_routes.size()==1720,"2,314 wearable ID proofs; 16 additional grade-four alternatives; full three consumers; 25 backed adjacent edges and existing 1,720 high primary edges"):done();return
	var expected={};var links={};var equal=0;var high=0
	for typ in ["141","151"]:
		var start=34 if typ=="141" else 24;var primary="140" if typ=="141" else "150";var slot="ring" if typ=="141" else "ear"
		for suffix in range(start,155,10):
			var id=typ+"%03d"%suffix;var main=primary+"%03d"%suffix
			var row=q.converted[id]
			var valid=row.paired_original==main and int(row.quality_rank)==4 and Gear.slot_for(id)==slot and c.live_pair(main)==id and c.live_pair(id)==main and b.addition_source.row(id).bonus.has("9") and b.socket_source.has(id) and b.wear_source.has(id) and int(row.usRequiredLevel)==int(q.accessory_row(main).usRequiredLevel)
			if not ck(valid,"real grade-four endpoint and original reciprocal same-level consumers "+id):done();return
			ck(not q.accessory_has(id.left(5)+"0") and not q.accessory_has(id.left(5)+"1") and not q.accessory_has(id.left(5)+"2") and (not q.accessory_has(id.left(5)+"3") or id in ["141034","151024"]),"no new ordinary purchase or intermediate-grade ownership "+id)
			links[id]=main
			if suffix<154:
				var next=typ+"%03d"%(suffix+10);expected[id]=next
				var x=f.goods[id];var y=f.goods[next];var xp=f.goods[main];var yp=f.goods[primary+"%03d"%(suffix+10)]
				if x.price==y.price:equal+=1
				if f.needs_stone(id):high+=1
				ck(f.target(id)==next and x.level==xp.level and y.level==yp.level and x.level<y.level and x.quality_rank==4 and y.quality_rank==4 and (y.price>x.price or (y.level==200 and y.price==x.price)) and (f.needs_stone(id)==(id!="151024")),"verified prior main edge, preserved grade and exact native pricing "+id)
			else:ck(f.target(id)=="" and int(row.usRequiredLevel)==200,"no further level after native terminal "+id)
	var live=0
	for id in c.source.rows:
		if c.live_pair(id)!="":live+=1
	ck(live==180 and expected==f.paired_levels and equal==2 and high==24 and c.deep_items("140154","141154") and c.deep_items("150154","151154"),"all original 180 directed conversion endpoints now have verified consumers, only both lvl200 equal-price transitions")
	ck(f.goods["141154"].pct==46 and f.goods["141154"].fixed==230 and f.goods["141154"].stat=="spd" and f.goods["151154"].pct==50 and f.goods["151154"].fixed==450 and f.goods["151154"].stat=="mp","native terminal speed vs mana distinct")
	ck(not q.weapon_id("564003") and not q.accessory_has("141164") and not q.accessory_has("151164"),"unresolved Short staff and beyond-terminal IDs remain closed")
	# Read-only actual historical premium purchase and rank-four improvement. Their
	# two independent write-once order identities are never reissued or merged.
	var mall=Mall.new()
	if not ck(mall.prepare(root_,true,b) and mall.goods["141033"].route=="premium_gear" and mall.goods["151023"].route=="premium_gear" and mall.goods["564003"].route!="premium_gear","only previous 98-spirit alternates remain independently issued; no new high alternate shelf"):done();return
	var h=Premium.history(paid,mall.ledger(paid));var reserve=Pair.inspect(paid)
	ck(not h.is_empty() and h.orders.size()==2 and h.orders[0].id=="141033" and h.orders[0].uid==1 and h.orders[1].id=="151023" and h.orders[1].uid==2 and reserve.pieces["1"].id=="141033" and State.record(paid,"151024").uid==2 and q.target("141033")=="141034" and q.target("151023")=="151024" and not c.source.rows.has("141033") and not c.source.rows.has("151023"),"two original premium UID/title receipts and existing exact 3→4 paths intact; never grade3 attribute exchange")
	# All 27 source-only paired bases are unrelated to direct buy. Price and
	# canonical source negative evidence guard the NEW edges, in memory only.
	var isolated=q.get_script().new();isolated.converted=q.converted.duplicate(true)
	var bad=isolated.converted["141084"].duplicate(true);isolated.converted["141084"].uPrice=isolated.converted["141074"].uPrice
	var scratch=f.goods.duplicate(true);var res=Routes.build(isolated,scratch,f.graded_routes,f.advanced_routes)
	ck(not res.levels.has("141074"),"same price before native terminal is refused")
	isolated.converted["141084"]=bad
	var original_prices=isolated.converted["151154"].duplicate(true);isolated.converted["151154"].uPrice=str(int(isolated.converted["151144"].uPrice)-1)
	scratch=f.goods.duplicate(true);res=Routes.build(isolated,scratch,f.graded_routes,f.advanced_routes)
	ck(not res.levels.has("151144"),"terminal falling price refused")
	isolated.converted["151154"]=original_prices
	var upstream=f.advanced_routes.duplicate();upstream.erase("150074")
	scratch=f.goods.duplicate(true);res=Routes.build(isolated,scratch,f.graded_routes,upstream)
	ck(not res.levels.has("151074"),"raw alternate cannot invent missing primary edge")
	# Production functions, using a detached copy of a genuine prior account.
	# Two older adjacent hops create a candidate for the newly admitted third.
	var p=old.duplicate(true)
	if not ck(step(f,p,"151054","151064",mark) and step(f,p,"151064","151074",mark),"prior exact routes move unchanged actual UID to old boundary, two real-rule 120-silver stones"):done();return
	if not ck(step(f,p,"151074","151084",mark) and int(p.gold)==9048 and p.wins==20,"new Lv134 route, third real-rule stone and same original UID4 +9/gem/wear"):done();return
	var before_stats=Gear.apply_stats(p,b.catalog.items,[100,100,100])
	if not ck(exchange(c,p,"151084","150084",mark),"first newly admitted reciprocal conversion uses exactly one original stone; same slot/mark"):done();return
	var middle=Gear.apply_stats(p,b.catalog.items,[100,100,100])
	if not ck(exchange(c,p,"150084","151084",mark),"reverse new reciprocal conversion preserves original UID and distinct bound ring"):done();return
	var after=Gear.apply_stats(p,b.catalog.items,[100,100,100]);var cold=JSON.parse_string(JSON.stringify(p))
	ck(middle[0]>before_stats[0] and middle[1]<before_stats[1] and middle[2]==before_stats[2] and same(before_stats,after),"actual same-level mana→HP→mana modifiers with independent other stats")
	ck(cold.gold==8940 and cold.level==old.level and cold.wins==old.wins and same(State.record(cold,"151084"),mark) and same(State.record(cold,"141034"),companion) and Gear.worn(cold,"ear")=="151084" and State.protected_id(cold,"141034") and f.stone_stock(cold)==0 and int(cold.inventory.get(Convert.Source.MATERIAL,0))==0,"cold same two UIDs, 3 high stones and 2 conversion stones, no new win or other change")
	facts={"alternate_endpoints":links.size(),"directed_conversions":live,"adjacent_edges":expected.size(),"high_edges":high,"equal_terminal":equal,"actual_seed_wins":int(old.wins),"candidate_gold":int(cold.gold),"candidate_ear":"151084","uid":int(mark.uid),"stat_before":before_stats,"stat_other":middle,"stat_after":after}
	# Policy preserves existing ring while declining new inbound or level-up.
	var w=FileAccess.open(Policy.OVER,FileAccess.WRITE);w.store_string(JSON.stringify({"allow_native_ring_variant":false}));w.close()
	var disabled=Convert.new();ck(disabled.setup(root_,b) and disabled.live_pair("140084")=="" and disabled.live_pair("141084")=="140084" and disabled.live_pair("150084")=="151084" and f.target("141084")=="" and f.target("151084")=="151094","ring interpretation policy preserves reverse path/other item, no automatic new speed ring")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Policy.OVER))
	ck(hashes==[FileAccess.get_sha256(a[1]),FileAccess.get_sha256(a[2])],"both original previous historical slot bytes remain unchanged")
	done()
