extends SceneTree
const P=preload("res://world/shop_proof.gd")
const Shop=preload("res://game/forge_district_shop.gd")
const D=preload("res://app/persistence.gd")
var n=0;var errors=[];var here=false
func ck(q,m):
	n+=1;if not q:errors.append(m);printerr("FAIL ",m)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var p=P.new();p.load_facts(a[0]);var s=Shop.new();var role=D.unpack_slot(D.read_json(a[1]).value).profile
	var r=p.records.get("2910",{});ck(r.get("cell")==[224,269] and r.get("map_pin")==[231,274] and r.get("shop")=="Shop5","separate original navigation/flag coordinates and seven-unit stock")
	ck(r.get("nickname")=="鲁师傅" and r.get("domain")=="1000" and r.get("physical")=="centercity03" and r.get("quest")=="","matching native NPC ID with no invented quest")
	ck(p.current(true,"forge_depot"),"exact source path/bytes, no foreign witness")
	ck(not s.load_local(a[0]).ok and not s.loaded,"remote or absent witness cannot open even to browse")
	s.witness=func():return here
	here=true;ck(s.load_local(a[0]).ok and s.ids==P.RACK_2910 and s.items.size()==7,"native shop seven only, ordinary merchant policy remains inherited")
	for id in P.RACK_2910.slice(0,6):ck(s._can_buy(role,id).ok and s.items[id].reason=="" and s.price(id)>0,"existing source medicine and existing payment limits "+id)
	for id in ["8003040","8003041","811010","420000",""]:ck(not s.quote(role,id).ok,"not sold by this merchant "+id)
	here=false;ck(not s.quote(role,"1000000").ok,"no longer at original NPC price not accepted")
	print("FORGE_DISTRICT_GUARD ",JSON.stringify({"checks":n,"errors":errors,"original_cloud_city":p.installed,"scroll":s.items.get("2010014",{}).get("reason")}));quit(0 if errors.is_empty() else 1)
