extends SceneTree
const A=preload("res://game/egg_offer_audit.gd")
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
var issues=[];var checks=0
func ck(x:bool,s:String):checks+=1;if not x:issues.append(s)
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(2);return
	var b=B.new();if not b.open(a[0],"").ok:quit(2);return
	var m=P.source(a[0],b,true);var audit=A.new()
	if not audit.init(m):print("AUDIT FAILED ",audit.error);quit(2);return
	var d=audit.rows;var l={};for r in d.values():l[r.link]=int(l.get(r.link,0))+1
	print("EGG_DIAG_SAMPLE ",JSON.stringify({"count":d.size(),"links":l,"tags":audit.counts}))
	ck(d.size()==118 and audit.counts.get("admitted")==48,"118 actual dedicated entries, 48 source-admitted (including 16 reviewed)")
	ck(l=={"explicit":32,"reviewed":60,"none":26},"32 explicit, 21 prior plus 39 separately reviewed amount1 identities, 26 unknown; not all purchasable")
	ck(audit.counts.get("zero")==2 and audit.counts.get("price_diff")==2 and audit.counts.get("limit_only")==3 and audit.counts.get("limit")==22,"three explicit otherwise-benevolent flag restrictions; the already reviewed separate princess exception is not falsely diagnosed as blocked")
	ck(d["10100910"].list_price==3 and d["10100910"].item_price==2 and "price_diff" in d["10100910"].tags and not d["10100910"].buy,"步兵龟 conflicting fields, not cheaper offer")
	ck(d["10402300"].list_price==35 and d["10402300"].item_price==27 and not d["10402300"].buy,"奔云兽 original35 vs27 no sale")
	ck(d["10101400"].list_price==0 and d["10400400"].item_price==0 and not d["10101400"].buy,"two original zero prices not free")
	var saint=d["10211900"];ck(saint.name=="圣姑" and saint.link=="explicit" and saint.face and saint.sid=="211900" and saint.bounds.hp==[1,268] and saint.amount=="1" and not saint.buy,"fully identified real portrait / initial ranges cannot override item restrictions")
	var sea=d["10100110"];ck(sea.art=="nine" and sea.face and sea.sid=="100110" and sea.bounds.hp==[8,280],"real sea-lion source body exists independently of purchase")
	var red=d["10100800"];ck(red.art=="missing" and red.face and red.buy and red.look=="465" and red.missing.size()==9,"unavailable body does not erase true portrait and real purchasable egg")
	ck(d["10200600"].link=="reviewed" and d["10200600"].face and d["10200600"].art=="missing","old five reviewed links explicitly labelled not external keys")
	ck(audit.counts.get("nine")==4 and audit.counts.get("no_art")==88 and audit.counts.get("unknown_art")==26,"4 nine in sample, 88 confirmed incomplete/out of 92 ID-reviewed, 26 unjudgeable")
	ck(audit.inspect_body("10100110").contains("已实际解析") and audit.checked_visual.get("10100110")=="verified","nine actual source files verified by normal original body reader")
	ck(audit.inspect_body("10100800").contains("未具备") and not audit.checked_visual.has("10100800"),"missing source never assigned substitute")
	ck(audit.inspect_body("10100910").contains("不猜") and not audit.checked_visual.has("10100910"),"unmapped is not 'known missing'")
	var before=d["10100300"].buy
	var snap=A.snapshot(m);snap.mode="disabled";var lock=A.new()
	ck(lock.build(snap) and not lock.rows["10100300"].buy and lock.rows["10100300"].stock_source and "policy" in lock.rows["10100300"].tags and before,"policy lock remains distinguishable from actual source gap")
	print("OFFER_AUDIT_SOURCE ",JSON.stringify({"passed":checks-issues.size(),"errors":issues}));quit(0 if issues.is_empty() else 1)
