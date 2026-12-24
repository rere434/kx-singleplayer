extends SceneTree
const P=preload("res://game/egg_package.gd")
const Trade=preload("res://game/city_egg_trade.gd")
const Proof=preload("res://world/shop_proof.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Disk=preload("res://app/persistence.gd")
const UI=preload("res://app/city_egg_counter.gd")
const Bag=preload("res://app/egg_package_window.gd")
const H=preload("res://world/merchant_host.gd")
var n=0;var errs=[];var present=true
func ck(ok,msg):
	n+=1;if not ok:errs.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var pr=Proof.new();pr.load_facts(a[0]);var s=pr.records.get("4860",{})
	ck(s.get("cell")==[258,232] and s.get("map_pin")==[255,232] and s.get("role")=="商半仙" and s.get("shop")=="Shop31" and s.get("domain")=="1000","5670 explicit IDs, native destination and separate pin")
	ck(pr.current(true,"city_eggs") and not pr.records.has("4863") and s.get("quest")=="","native source shop/3 stock, no namesake or invented quest")
	var b=Birth.new();var born=b.open(a[0],"");if not ckret(born.ok,"native birth ledger"):return
	var m=P.source(a[0],b,true);var pp=Disk.unpack_slot(Disk.read_json(a[1]).value).profile;var old=pp.duplicate(true)
	var families=preload("res://game/egg_family_evidence.gd").new();ck(families.prepare(m) and families.by_egg.get("10101400",{}).get("family")=="海洋系" and families.by_egg.get("10400400",{}).get("family")=="灵兽系","native original box descriptions identify disjoint families, no PID inferred")
	var w=func():return present
	var cfg=Trade.rules();ck(cfg.get("price_divisor")==1 and int(pp.gold)<50000 and not Trade.quote(m,pp,"2001213",w).ok,"production 50000 not affordable for genuine account, no fake or free balance")
	present=false;ck(not Trade.quote(m,pp,"2001213",w).ok,"outside native counter cannot quote");present=true
	ck(not Trade.quote(m,pp,"2014662",w).ok and not Trade.quote(m,pp,"2001385",w).ok and not m.direct_rows.has("10101400"),"unbound 3rd, other shop SKU and zero emoney route remain closed")
	ck(not m.ledger(pp).is_empty() and not m.quote(pp,"2001213","10101400").ok,"previous real save unaffected, cannot open without purchase")
	var c=pp.duplicate(true);c.inventory["2001213"]=1
	ck(m.ledger(c).is_empty() and not m.quote(c,"2001213","10101400").ok,"unreceipted copied item not accepted")
	c=pp.duplicate(true);c[Trade.KEY]={"schema":1,"owner":"x","spent":0,"receipts":[]}
	ck(m.ledger(c).is_empty(),"foreign ledger not accepted")
	ck(P.choices("2001213")==["10101400"] and P.choices("2001215")==["10400400"] and P.pack_info("2001215").name=="阿鲁迪巴蛋宠礼包" and P.choices(P.OFFICE).size()==15 and not P.is_pack("2014662"),"one fixed result per city SKU; native chooser and legacy pool unchanged")
	ck(pp==old,"all source and quote checks leave real account untouched")
	print("CITY_EGG_TRADE_GUARD ",JSON.stringify({"checks":n,"errors":errs,"original_city_art":pr.installed,"gold":pp.gold}));quit(0 if errs.is_empty() else 1)
func ckret(ok,msg):
	ck(ok,msg);if not ok:quit(1)
	return ok
