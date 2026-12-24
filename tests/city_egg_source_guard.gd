extends SceneTree
const B=preload("res://game/pet_birth_stats.gd")
const P=preload("res://game/egg_package.gd")
const C=preload("res://game/city_egg_source.gd")
var n=0;var err=[]
func ck(q,s):
	n+=1;if not q:err.append(s);printerr("FAIL ",s)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var b=B.new();if not b.open(a[0],"").ok:quit(3);return
	var m=P.source(a[0],b,true);var ids=m.city_rows.keys();ids.sort()
	ck(ids==["2001213","2001215"],"only registered two true numeric pack mappings, never infer third or similarly named cheaper stock")
	for box in C.ROUTES:
		var q=C.ROUTES[box];var e=q[1];var r=m.city_rows.get(box,{});var f=m.facts.get(e,{})
		ck(r.get("species")==q[0] and r.get("egg")==e and r.get("price")==50000,"distinct local 1 box→1 original species→1 real egg "+box)
		ck(f.get("type_id")==q[0] and f.get("look")==q[3] and f.get("name")==q[2] and f.get("raw_silver")=="50000" and m.egg_for_type(q[0])==e,"exact numeric species, positive native initial stats and dual matching look "+e)
		ck(m.portrait(e)!=null and m.portraits.get(e)=="data/eudemonface/00"+q[3]+".dds","genuine loaded face (not substitute art) "+e)
		ck(not m.direct_rows.has(e),"zero spirit field does not create free purchase")
	var s="101400\t1\t150\t10101400";var l="波塞冬 10101400 0"
	ck(C.definitions(s,l).has("10101400"),"single explicit mapping")
	ck(C.definitions(s+"\n"+s,l).is_empty() and C.definitions(s,l+"\n"+l).is_empty(),"duplicate species/egg reverse or price listing closes")
	ck(C.definitions(s,l.replace(" 0"," 1")).is_empty() and C.definitions(s.replace("101400","421100"),l).is_empty(),"different currency or same-name placeholder IDs not admitted")
	print("CITY_EGG_SOURCE ",JSON.stringify({"checks":n,"err":err,"city_rows":ids,"states":[m.facts.get("10101400",{}).get("state"),m.facts.get("10400400",{}).get("state")]}));quit(0 if err.is_empty() else 1)
