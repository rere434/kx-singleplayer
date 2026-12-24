extends SceneTree
const P=preload("res://game/egg_package.gd")
const M=preload("res://game/local_spirit_shop.gd")
const B=preload("res://game/pet_birth_stats.gd")
const H=preload("res://game/egg_hatch.gd")
const C=P.Crystal
const D=preload("res://app/persistence.gd")
var k=0;var bad=[]
func ck(v,s):k+=1;if not v:bad.append(s);printerr("CRYSTAL_FAIL ",s)
func done():print("CRYSTAL_SOURCE ",JSON.stringify({"checks":k,"bad":bad,"role_disk_writes":0}));quit(0 if bad.is_empty() else 1)
func deny(_v):return {"ok":false}
func memory(_v):return {"ok":true}
func opts(b):
	var f=FileAccess.open(C.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"allow_reviewed_egg":b}));f.close()
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-crystal-guard-"):quit(3);return
	var b=B.new();b.open(a[0]);var m=P.source(a[0],b,true);var s=M.new();s.crystal_births=b
	var raw=FileAccess.get_sha256(a[1]);var p=D.unpack_slot(D.read_json(a[1]).value).profile;var prev=p.duplicate(true)
	ck(b.rows.get(C.SPEC,{}).get("name")==C.NAME and m.facts.get(C.EGG,{}).get("look")==C.LOOK,"5670 original literal row + species + look418")
	ck(m.crystal_binding.length()==64 and m.portrait(C.EGG)!=null and not m.direct_rows.has(C.EGG),"multi-source reviewed packet binding and actual DDS; no second fee")
	ck(P.choices(C.BOX)==[C.EGG] and not P.is_pack("2001445") and not P.is_pack("2001108"),"only ordinary one-pack not high/20-star")
	ck(m.ledger(p)!={} and M.ledger(p).balance==33 and p.gold==50216,"actual unrelated balances retained; no fake new money")
	ck(s.prepare(a[0],true) and C.shelf(s) and s.goods[C.BOX].route=="crystal_review","two real 27-spirit shelf sections")
	opts(false);ck(not s.quote(p,C.BOX).ok and p==prev,"bridge may be disabled, zero charge")
	opts(true);var q=s.quote(p,C.BOX);ck(q.ok and q.price==27,"quote ordinary exact box")
	if q.is_empty() or not q.ok:done();return
	ck(not s.commit(p,q.token,deny).ok and p==prev,"failed writer cannot create box")
	q=s.quote(p,C.BOX);var r=s.commit(p,q.token,memory)
	ck(r.ok and M.ledger(p).balance==6 and p.gold==50216 and p.inventory.get(C.BOX)==1,"memory candidate debit exactly 27, only box")
	if not r.ok:printerr(r);done();return
	var u=p[C.KEY].receipts[0].uid;ck(u==M.ledger(p).purchase.uid and not s.commit(p,q.token,memory).ok,"owner-bound unique purchase")
	var forged=p.duplicate(true);forged.inventory[C.BOX]=2;ck(m.ledger(forged).is_empty(),"duplicate unauthenticated box rejected")
	forged=p.duplicate(true);forged[C.KEY].receipts[0].uid="a".repeat(64);ck(m.ledger(forged).is_empty(),"wrong UID rejected")
	var opened=m.quote(p,C.BOX,C.EGG);ck(opened.ok and not m.quote(p,C.BOX,"10100700").ok,"exact 1 egg only")
	opts(false);ck(not m.opened(p,opened).ok and p.inventory[C.BOX]==1,"disabled after preview leaves held parcel")
	opts(true);var next=m.opened(p,opened)
	if not next.ok:ck(false,"actual opening source "+str(next));done();return
	p=next.profile;ck(p.inventory.get(C.EGG)==1 and not p.inventory.has(C.BOX) and not m.opened(p,opened).ok and M.ledger(p).balance==6,"one precise egg no extra charge or repeat")
	ck(C.next_uid(p,C.EGG)==u and m.held(p).any(func(r_):return r_.egg==C.EGG and r_.held_native),"held egg routes to actual native incubator")
	var malformed=p.duplicate(true);malformed[C.KEY]=[]
	ck(C.next_uid(malformed,C.EGG)=="" and C.witness(malformed,C.EGG,1)=="","wrong container types cannot authenticate a born individual")
	malformed=p.duplicate(true);malformed["local_native_egg_packages"]["started"]=[]
	ck(C.next_uid(malformed,C.EGG)=="","malformed held counter safely rejects")
	ck(FileAccess.get_sha256(a[1])==raw,"real save unchanged in source test")
	done()
