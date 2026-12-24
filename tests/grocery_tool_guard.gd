extends SceneTree
const Shop=preload("res://game/grocery_shop.gd")
const Raw=preload("res://game/raw_collection.gd")
const T=preload("res://game/production_tools.gd")
var count=0;var errors=[]
func ck(x:bool,s:String)->bool:
	count+=1
	if not x:errors.append(s);printerr("FAIL ",s)
	return x
func end():print("GROCERY_TOOL_GUARD ",JSON.stringify({"count":count,"errors":errors}));quit(int(not errors.is_empty()))
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not FileAccess.file_exists(a[1]):quit(2);return
	var hash_=FileAccess.get_sha256(a[1]);var seed=JSON.parse_string(FileAccess.get_file_as_string(a[1])).profile;var service=Shop.new();var raw=Raw.new()
	if not ck(raw.prepare(a[0]) and raw.production_ready and service.load_local(a[0]).ok,"original tool source and Shop0"):end();return
	var cb=func(_p):return {"ok":true}
	for id in T.SHOP0:
		var t=T.SHOP0[id];ck(service.ids[t[5]]==id and service.items[id].kind=="production_tool" and service.price(id)==t[1] and raw.production.rows[id].effect==t[3],"native slot/price/efficiency "+id)
	ck(service.quote(seed,"811010").code=="site","remote bag cannot sell native tool")
	service.tool_site=func():return true
	if not ck(seed.gold==666 and seed.wins==13 and service.quote(seed,"811020").code=="funds","real earned balance cannot buy original 1000"):end();return
	var p=seed.duplicate(true);var q=service.quote(p,"811010")
	if not ck(q.ok and not service.commit(p,q.quote.token,func(_v):return {"ok":false}).ok and p==seed,"failed receipt issuance leaves real wallet alone"):end();return
	q=service.quote(p,"811010")
	if not ck(q.ok and service.commit(p,q.quote.token,cb).ok and p.gold==166 and p.inventory["811010"]==1,"exact original 500; no artificial money"):end();return
	var a1=raw.production.state(p).families["811"];var keep=a1.uid
	ck(a1.origin=="shop0" and a1.steps[0].op=="shop0" and a1.steps[0].fee==500 and a1.steps[0].div==1 and keep.length()==64,"original Shop0 receipt join to existing tool UID")
	ck(not service.quote(p,"811010").ok and not service.quote(p,"811020").ok and not raw.buy(p,"811010").ok,"already held: no duplicate or replacement in either shop")
	ck(not raw.ledger(p).is_empty() and raw.tool_for("121",p)=="811010","real same object reaches existing work consumer")
	ck(not service.configure({"production_price_divisor":0}).ok and not service.configure({"production_price_divisor":10001}).ok,"invalid local price divider rejected")
	if not ck(service.load_local(a[0],{"production_price_divisor":100}).ok and service.price("812020")==10 and service.price("1001000")==9,"test change only four tools; medicines unchanged"):end();return
	service.tool_site=func():return true
	# The game does not make profession level a purchasing condition. Never give training for buying it.
	q=service.quote(p,"812020")
	if not ck(q.ok and service.commit(p,q.quote.token,cb).ok and p.gold==156 and p.inventory["812020"]==1,"own real Lv2 tool without fake profession XP or a free lower model"):end();return
	var account=raw.production.state(p)
	ck(account.families["811"].uid==keep and account.families["812"].uid!=keep and account.families["812"].steps[0].div==100,"distinct family UIDs; local explicit price recorded")
	ck(raw.tool_for("200",p)=="812020" and not raw.ledger(p).is_empty() and not p.inventory.has("812010") and not p.has("local_harvest_profession_v1"),"exact native higher tool consumed by production model; no prior level gift or training")
	var tamper=p.duplicate(true);tamper[T.KEY].families["812"].steps[0].fee=1000
	ck(raw.production.state(tamper).is_empty(),"changed historical receipt fails consumption")
	tamper=p.duplicate(true);tamper.inventory["812010"]=1
	ck(raw.production.state(tamper).is_empty(),"two conflicting axes cannot be used for double benefit")
	ck(FileAccess.get_sha256(a[1])==hash_,"unmodified actual source character; tests above were memory only")
	end()
