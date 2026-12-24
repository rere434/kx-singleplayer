extends SceneTree
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Rec=preload("res://game/heaven_ascension_record.gd")
const Token=preload("res://game/heaven_token_source.gd")
const Trial=preload("res://game/heaven_ascension.gd")
const Points=preload("res://game/heaven_points.gd")
const Cut=preload("res://game/school_heaven_cut.gd")
const School=preload("res://game/martial_school.gd")
const GP=preload("res://game/god_power.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Rest=preload("res://game/local_rest.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("HEAVEN_FAIL ",t)
	return v
func put(path:String,v:Dictionary):
	var h=FileAccess.open(path,FileAccess.WRITE);h.store_string(JSON.stringify(v));h.close()
func finish():
	print("HEAVEN_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var src="";var fn=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):fn=arg.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(fn);var actual=JSON.parse_string(bytes.get_string_from_utf8()).profile
	var earth=Rank.effective_status(actual,src);var h=Rank.row_grade(src,21)
	if not ck(earth.ok and earth.rank==19 and earth.history.size()==8 and Yuan.status(actual).data.level==170 and not h.is_empty(),"genuine prior earned Earth9, original raw21"):finish();return
	ck(h.rank==21 and h.hero_req==172 and h.yuan_req==172 and h.gp_limit==2358 and h.points_limit==20 and h.heaven_points_limit==5 and h.raw_recovery==19 and h.sha==earth.source.sha and Rank.row_grade(src,20).is_empty(),"actual source has raw21 and not 20; genuine points/cap/recovery")
	ck(Rank.training_cap(actual,src)==172 and Rank.training_cap(actual)==172 and Rank.training_cap(actual,"/nonexistent")==130 and not Points.status(actual,src).ok,"only same source level cap reaches172, no heaven rights")
	var token=Token.new()
	if not ck(token.prepare(src),"original 5670 precise named item, original 401 shelf and row"):finish();return
	ck(token.row.uEmoneyPrice=="980" and token.row.unContributionPrice=="0" and token.row.uIDAction=="9200000" and token.current(true),"original 980 spirits not contribution, no executable action")
	var mode=Rec.settings();var strict=Trial.new()
	ck(Rec.valid_policy(mode) and not mode.allow_local and strict.prepare(src).ok and strict.verified_rosters.is_empty() and not token.preview(actual,"source_spirit").ok,"strict unknown original roster blocked")
	# Detached controlled alterations, only to test validation. No player file is saved.
	var p=actual.duplicate(true)
	if not ck(Yuan.apply(p,{"hero":0,"yuan":2000,"bound":true},100,src) and Yuan.status(p).data.level==172,"detached arithmetic actual source next cap; original file not modified"):finish();return
	if not Yuan.status(p).ok:
		printerr("HEAVEN_CONTROLLED_YUAN ",JSON.stringify(Yuan.status(p)))
		finish();return
	ck(not token.preview(p,"source_spirit").ok,"double level alone cannot unlock strict")
	put(Rec.OVER,{"allow_local":true})
	var cfg=Rec.settings();var local=Trial.new()
	ck(local.prepare(src).ok and local.verified_rosters.get("practice",[]).size()==6,"explicit mode actual six original source bodies")
	ck(token.eligibility(p,cfg).ok and not token.preview(p,"source_spirit").ok and not token.preview(p,"local_contribution").ok,"controlled double172 no money or wrong channel")
	# Detached wallet shape is explicitly controlled; actual host earns through real ordinary fights.
	var wallet=Mall.ledger(p);var before_spent=int(wallet.spent);wallet.earned=before_spent+980;wallet.balance=980
	p[Mall.KEY]=wallet
	var q=token.buy(p,"source_spirit")
	if not ck(q.ok,"controlled sufficient exact origin purchase candidate"):print("HEAVEN_BUY_CONTEXT ",JSON.stringify(q));finish();return
	var paid=q.profile;var r=paid[Rec.KEY];var w=Mall.ledger(paid)
	ck(w.balance==0 and w.spent==before_spent+980 and w.count==wallet.count+1 and w.purchase.id==Rec.TOKEN and w.purchase.price==980 and w.purchase.uid==r.purchase.uid and Rec.amount(paid)==Rec.amount(p)+1 and paid.get(Credit.KEY)==p.get(Credit.KEY),"one exact detached payment and one item, no contribution debit")
	ck(not token.buy(paid,"source_spirit").ok and not local.ascend(paid).ok and Rank.effective_status(paid,src).rank==19,"repeat purchase and early promote rejected")
	var used=local.use_token(paid)
	if not ck(used.ok,"controlled exact one token use"):print("HEAVEN_USE_CONTEXT ",JSON.stringify(used));finish();return
	ck(Rec.amount(used.profile)==Rec.amount(p) and used.profile[Rec.KEY].phase=="ready" and used.profile[Rec.KEY].consumed and not local.use_token(used.profile).ok and not local.ascend(used.profile).ok,"single consume; no 9 wins no title")
	var broken=used.profile.duplicate(true);broken[Rec.KEY].phase="ascended"
	ck(not Rank.effective_status(broken,src).ok and GP.authority(broken,src).is_empty(),"forged phase without 9 receipts fails closed")
	broken=paid.duplicate(true);broken[Mall.KEY].purchase.price=979
	ck(not Rank.effective_status(broken,src).ok,"last exact 980 receipt corruption rejected")
	broken=used.profile.duplicate(true);broken[Rec.KEY].purchase.uid="0".repeat(64)
	ck(not Rank.effective_status(broken,src).ok,"wrong latest receipt UID rejected")
	put(Rec.OVER,{"allow_local":false});var off=Trial.new()
	ck(off.prepare(src).ok and not off.cfg.allow_local and off.context(used.profile).ok and not off.ascend(used.profile).ok,"old true-policy shape preserved while strict off")
	var m=School.new();m.setup_school(1)
	if not ck(m.load_source(src).ok and m.rank_row(Cut.ID,12).get("rank")==12,"all real 12 original cut rows"):print("HEAVEN_CUT_GAP ",JSON.stringify(m.heaven_cut.gap));finish();return
	for i in range(1,13):
		var row=m.rank_row(Cut.ID,i)
		ck(Cut.row_valid(row) and GP.binds(Cut.ID,row) and row.hp_cut_pct==Cut.PCT[i-1] and row.hp_cut_cap==Cut.CAP[i-1] and row.source_needgod==10 and row.required_god_rank==21 and row.source_contribution==(180 if i==1 else 0),"exact ordinary tree and current HP caps grade "+str(i))
		ck(row.route_proof.groups.is_empty() and row.route_proof.sounds.is_empty() and row.route_proof.actions.uIntoneAction=="902" and row.route_proof.actions.uHitCount=="1" and row.route_proof.actions.uHitAction=="320","exact grade media "+str(i))
		ck(Cut.request(100001,row)==mini(Cut.CAP[i-1],floori(100001.*Cut.PCT[i-1]*.01)) and Cut.request(1,row)==0 and Cut.request(0,row)==0,"floor and source bound grade "+str(i))
		ck(Cut.eligible(actual,src,row).is_empty(),"genuine raw19 cannot borrow grade "+str(i))
	ck(m.rank_row(Cut.ID,81).is_empty() and m.rank_row(Cut.ID,92).is_empty() and m.rank_row(Cut.ID,13).is_empty(),"excluded alternate raw81/92/13")
	ck(GP.reconcile({Cut.ID:1},500,1) and not GP.reconcile({Cut.ID:1},499,1),"exact GP accounting")
	var r12=m.rank_row(Cut.ID,12)
	put(Cut.OVER,{"damage_mode":"direct_pipeline","rounding":"nearest","respect_native_evade":false})
	ck(m.rank_row(Cut.ID,12).is_empty(),"changed rule closes stale sources")
	if not ck(m.load_source(src).ok and m.rank_row(Cut.ID,12).get("damage_mode")=="direct_pipeline","explicit optional direct pipeline source preserved"):finish();return
	var optional=m.rank_row(Cut.ID,12)
	ck(Cut.request(1,optional)==1 and not optional.respect_native_evade and Cut.request(1000000,optional)==70000,"explicit local rounded one; no cap break")
	put(Cut.OVER,{})
	ck(m.load_source(src).ok and m.rank_row(Cut.ID,12).get("damage_mode")=="literal_current_hp" and r12.hp_cut_pct==70,"default restored")
	# Use actual simulator's ordinary roster in a disposable fixture; do not
	# install a learned spell or manufacture an earned grade. Direct mechanics
	# only are tested by invoking the exact source handler with controlled HP.
	var book=Book.new();book.setup()
	var s=Sim.new().setup(book);s.start(actual,712)
	var u=s.units.hero1;var v=s.units.enemy1;v.hp=100001;v.max_hp=200000
	var event=[{"kind":"cast","actor":u.id,"target":v.id,"skill":Cut.ID,"amount":121}]
	var row=r12.duplicate(true);row.respect_native_evade=false
	Cut.cast(s,event,u,v,row)
	ck(v.hp==30001 and event.any(func(x):return x.get("kind")=="damage" and x.amount==70000 and x.current_hp_basis==100001 and x.rank==12 and x.hp_after==30001),"actual handler controlled current HP, cap, true one-batch receipt")
	v.hp=1;event=[{"kind":"cast","actor":u.id,"target":v.id,"skill":Cut.ID,"amount":121}];Cut.cast(s,event,u,v,r12)
	ck(v.hp==1 and event.size()==2 and event[-1].kind=="cut_zero" and event[-1].requested_hp_cut==0 and not event.any(func(x):return x.get("kind")=="damage"),"one HP truncation no fake damage")
	ck(FileAccess.get_file_as_bytes(fn)==bytes,"genuine prior original file unchanged")
	finish()
