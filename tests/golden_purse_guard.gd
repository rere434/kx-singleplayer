extends SceneTree
const Mall=preload("res://game/local_spirit_shop.gd")
const P=Mall.Purse
const Disk=preload("res://app/persistence.gd")
var errors=[];var count=0;var calls=0;var accepted={}
func ck(v,q):
	count+=1
	if not v:errors.append(q);printerr("GOLDEN_PURSE_FAIL ",q)
	return v
func fcfg(d):
	var f=FileAccess.open(P.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func accept(v):calls+=1;accepted=v.duplicate(true);return {"ok":true}
func refuse(_v):calls+=1;return {"ok":false}
func done():print("GOLDEN_PURSE_GUARD ",JSON.stringify({"checks":count,"errors":errors,"disk_role_writes":0}));quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-purse-guard-") or FileAccess.file_exists(P.LOCAL):quit(3);return
	var seed=FileAccess.get_sha256(a[1]);var orig=Disk.unpack_slot(Disk.read_json(a[1]).value).profile;var p=orig.duplicate(true)
	var s=Mall.new()
	if not ck(s.prepare(a[0],true) and P.exact(s) and s.goods[P.ID].gift_forbidden and Mall.ledger(p).balance==103 and p.gold==216,"real 5670 category 404, 16 flags, forbidden gift, 70; real old 103/216 owner"):done();return
	ck(not P.config().allow_earned_spirit and s.goods[P.ID].route=="" and not s.quote(p,P.ID).ok,"default read-only original")
	var row=s.goods[P.ID].duplicate(true);s.goods[P.ID].gift_forbidden=false;ck(not P.exact(s),"gift list is independent mandatory");s.goods[P.ID]=row.duplicate(true);s.goods[P.ID].ucUseRule="3";ck(not P.exact(s),"incorrect native opening semantics not sufficient");s.goods[P.ID]=row
	for d in [{"allow_earned_spirit":"true"},{"silver_divisor":0},{"silver_divisor":1.2},{"gift":true}]:
		fcfg(d);ck(P.config().is_empty() and not P.can_buy(p,s).ok,"invalid config fails closed "+str(d))
	fcfg({"allow_earned_spirit":true})
	if not ck(s.prepare(a[0],true) and s.goods[P.ID].route=="purse" and s.quote(p,P.ID).ok and s.pending.divisor==100,"original sink opens only via explicit local earned exchange"):done();return
	var token=int(s.pending.serial);fcfg({"allow_earned_spirit":true,"silver_divisor":1})
	ck(not s.commit(p,token,accept).ok and p==orig and calls==0,"rate change between quote and commit invalidates, no writer")
	fcfg({"allow_earned_spirit":true});var q=s.quote(p,P.ID)
	ck(not s.commit(p,q.token,refuse).ok and p==orig and calls==1,"rejected atomic write no item, no wallet change")
	q=s.quote(p,P.ID);s.cancel();ck(not s.commit(p,q.token,accept).ok and p==orig,"cancel no charge")
	q=s.quote(p,P.ID)
	if not ck(s.commit(p,q.token,accept).ok and Mall.ledger(p).balance==33 and p.gold==216 and p.inventory.get(P.ID)==1 and accepted==p,"original fixed 70 paid, distinct signed bag and no early silver"):done();return
	ck(not s.commit(p,q.token,accept).ok and not s.quote(p,P.ID).ok and p[P.KEY].ticket.uid==Mall.ledger(p).purchase.uid,"same signed wallet receipt and no replay")
	var restored=JSON.parse_string(JSON.stringify(p));ck(not P.state(restored,Mall.ledger(restored)).is_empty(),"cold numeric types valid")
	var bogus=p.duplicate(true);bogus.erase(P.KEY);ck(not P.redemption(bogus,s).ok,"anonymous item cannot convert")
	bogus=p.duplicate(true);bogus.inventory[P.ID]=2;ck(not P.redemption(bogus,s).ok,"cloned item cannot convert")
	bogus=p.duplicate(true);bogus[P.KEY].ticket.uid="a".repeat(64);ck(not P.redemption(bogus,s).ok,"receipt disagrees")
	bogus=p.duplicate(true);bogus.gold=P.MAX_SILVER-50000+1;ck(not P.redemption(bogus,s).ok and bogus.inventory[P.ID]==1,"no overflow, bag untouched")
	fcfg({"allow_earned_spirit":false});ck(not P.redemption(p,s).ok and p.inventory[P.ID]==1,"temporarily disabled previous bag kept")
	fcfg({"allow_earned_spirit":true,"silver_divisor":1});var open=P.redemption(p,s)
	if not ck(open.ok and open.profile.gold==50216 and open.payout==50000 and p.gold==216,"bought rate retained despite config switch; pure preview"):done();return
	var post=open.profile
	ck(not post.inventory.has(P.ID) and Mall.ledger(post)==Mall.ledger(p) and post[P.KEY].opened==1 and not P.redemption(post,s).ok,"cannot open twice, no second premium charge")
	var fresh=orig.duplicate(true);q=s.quote(fresh,P.ID)
	if not ck(s.commit(fresh,q.token,accept).ok and P.redemption(fresh,s).payout==5000000,"new opt-in original face value only when chosen"):done();return
	ck(FileAccess.get_sha256(a[1])==seed,"original earned role file never written");done()
