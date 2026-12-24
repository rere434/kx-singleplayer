extends SceneTree
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const GP=preload("res://game/god_power.gd")
const Gold=preload("res://game/golden_progress_record.gd")
const Rec=preload("res://game/heaven_ascension_record.gd")
const Later=preload("res://game/heaven_progress_record.gd")
const Token=preload("res://game/golden_token_source.gd")
const Model=preload("res://game/golden_ascension.gd")
const HeavenPoints=preload("res://game/heaven_points.gd")
const EarthPoints=preload("res://game/immortal_points.gd")
const Points=preload("res://game/golden_points.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
var errors=[]
var passed=0
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("GOLDEN_GUARD_FAIL ",t)
	return v
func done():print("GOLDEN_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(d:Dictionary):var f=FileAccess.open(Gold.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
	var src="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var old_bytes=FileAccess.get_file_as_bytes(path);var actual=JSON.parse_string(old_bytes.get_string_from_utf8()).profile;var st=Rank.effective_status(actual,src)
	if not ck(st.ok and st.rank==29 and st.heaven_history.size()==8 and st.golden_history.is_empty() and st.golden_stage.is_empty() and Yuan.status(actual).data.level==188 and GP.authority(actual,src).cap==5054 and HeavenPoints.status(actual,src).spent==25 and EarthPoints.status(actual,src).limit==20 and not Points.status(actual,src).ok,"actual prior Heaven29 eight genuine stages, no unearned Golden points"):done();return
	for n in range(Gold.GRADE,Gold.MAX_RANK+1):
		var r=Rank.row_grade(src,n);var i=n-Gold.GRADE
		ck(r.get("rank")==n and r.hero_req==Gold.REQUIREMENTS[i] and r.yuan_req==r.hero_req and r.gp_limit==Gold.CAPS[i] and r.raw_recovery==28+i and r.points_limit==20 and r.heaven_points_limit==25 and r.golden_points_limit==Gold.POINTS[i] and r.sha==st.source.sha,"exact original Golden row, including only 31/32 special separator "+str(n))
	ck(Rank.row_grade(src,30).is_empty() and Rank.row_grade(src,37).is_empty() and Rank.row_grade(src,38).is_empty() and Rank.row_grade(src,39).is_empty() and Rank.row_grade(src,40).is_empty() and Gold.next_rank(29)==31 and Gold.next_rank(36)==0,"no raw30 or unsupported stages37+; true next first source31 only")
	ck(Rank.training_cap(actual,src)==190 and Rank.training_cap(actual)==190 and Yuan.status(actual).data.level==188,"actual retained old level, only new growth cap available")
	var t=Token.new();var m=Model.new()
	if not ck(t.prepare(src) and t.rows.size()==2 and t.signatures.size()==2 and t.first_shelf and t.later_shelf_count==0 and t.current(true),"both exact actual original item fields; 980 exact first shelf and no later shelf in sample"):done();return
	ck(m.prepare(src).ok and not m.cfg.allow_local and m.context(actual).ok and m.context(actual).target.rank==31 and not t.preview(actual,"source_spirit").ok and not t.preview(actual,"guide_contribution").ok,"strict default label, no purchase")
	put({"allow_local":true})
	ck(Gold.price_for(Gold.settings(),31,"source_spirit")==980 and Gold.price_for(Gold.settings(),31,"guide_contribution")==200 and Gold.price_for(Gold.settings(),32,"guide_contribution")==200 and Gold.price_for(Gold.settings(),32,"source_spirit")==0 and Gold.price_for(Gold.settings(),37,"guide_contribution")==0,"two original first paths, only actual guide remaining, no 37")
	ck(not t.preview(actual,"source_spirit").ok and not t.preview(actual,"guide_contribution").ok,"actual188 not enough XP, no prepayment")
	# Only detached controlled arithmetic. Never fabricate positive nine-wave
	# results or write the genuine prior actual source profile.
	var p=actual.duplicate(true)
	if not ck(Yuan.apply(p,{"hero":0,"yuan":2000,"bound":true},100,src) and Yuan.status(p).data.level==190 and Rank.effective_status(p,src).rank==29,"controlled prospective XP progression alone does not grant a new rank"):done();return
	ck(not Points.status(p,src).ok and HeavenPoints.status(p,src).spent==25,"old completed points remain; no new points")
	var bad=p.duplicate(true);bad.local_yuanying.level=191
	ck(not Rank.effective_status(bad,src).ok and GP.authority(bad,src).is_empty(),"no XP above actual next original190 limit")
	var wallet=Mall.ledger(p);var credit=Credit.ledger(p)
	ck(t.preview(p,"source_spirit").ok and not t.preview(p,"guide_contribution").ok and Credit.balance(credit)==2,"actual old earned spirit sufficient, actual guide balance2 insufficient; no fake credit")
	var q=t.buy(p,"source_spirit")
	if not ck(q.ok,"controlled genuine source candidate using actual prior earned wallet"):print(JSON.stringify(q));done();return
	var after=q.profile;var r=after[Gold.CURRENT];var w=Mall.ledger(after)
	ck(r.target==31 and r.purchase.item==Gold.FIRST and r.purchase.currency=="source_spirit" and r.purchase.price==980 and r.purchase.uid==w.purchase.uid and w.spent==wallet.spent+980 and w.earned==wallet.earned and Gold.amount(after,Gold.FIRST)==Gold.amount(p,Gold.FIRST)+1 and Gold.amount(after,Gold.DISK)==Gold.amount(p,Gold.DISK) and Credit.ledger(after)==credit and Rank.effective_status(after,src).rank==29,"controlled unique true debit and one first token, no contribution or title")
	ck(not t.buy(after,"source_spirit").ok and after[Rec.KEY]==p[Rec.KEY] and after[Later.KEY]==p[Later.KEY],"repeat purchase and previous completed Heaven changes rejected")
	m=Model.new()
	if not ck(m.prepare(src).ok and m.context(after).ok and m.verified_rosters.get("practice",[]).size()==6,"true verified six real local bodies for independent nine trials"):done();return
	var used=m.use_token(after)
	if not ck(used.ok,"controlled exact once-consumed real token candidate"):print(JSON.stringify(used));done();return
	ck(Gold.amount(used.profile,Gold.FIRST)==Gold.amount(p,Gold.FIRST) and used.profile[Gold.CURRENT].phase=="ready" and used.profile[Gold.CURRENT].consumed and not m.use_token(used.profile).ok and not m.ascend(used.profile).ok and Rank.effective_status(used.profile,src).rank==29 and not Points.status(used.profile,src).ok,"no repeat use or premature title or points")
	bad=used.profile.duplicate(true);bad[Gold.CURRENT].phase="pending"
	ck(not Rank.effective_status(bad,src).ok,"reject pending without 9 genuine victories")
	bad=used.profile.duplicate(true);bad[Gold.CURRENT].target=32
	ck(not Rank.effective_status(bad,src).ok,"reject skipped first Golden source rank")
	bad=used.profile.duplicate(true);bad[Gold.CURRENT].purchase.item=Gold.DISK
	ck(not Rank.effective_status(bad,src).ok,"reject borrowing wrong later token")
	bad=used.profile.duplicate(true);bad[Gold.CURRENT].purchase.uid=p[Rec.KEY].purchase.uid
	ck(not Rank.effective_status(bad,src).ok,"reject old original Heaven receipt reuse")
	bad=used.profile.duplicate(true);bad[Gold.KEY]=Gold.fresh_history(Yuan.owner(p),st.source.sha,st.heaven_history.back())
	ck(not Rank.effective_status(bad,src).ok,"reject invented empty history")
	put({"allow_local":true,"hp_step":0});var tune=Model.new()
	if not ck(tune.prepare(src).ok and tune.retry_tune(used.profile).ok,"controlled valid explicitly confirmed future pressure change only"):done();return
	var z=tune.retry_tune(used.profile).profile
	var a0=used.profile[Gold.CURRENT].duplicate(true);var a1=z[Gold.CURRENT].duplicate(true);a0.erase("policy");a1.erase("policy")
	ck(a0==a1 and z[Gold.CURRENT].policy.hp_step==0 and z[Rec.KEY]==p[Rec.KEY] and z[Later.KEY]==p[Later.KEY] and z[Mall.KEY]==used.profile[Mall.KEY] and z.local_yuanying==p.local_yuanying and not tune.ascend(z).ok,"future policy only, never changes actual receipts, currency, old grades or level")
	put({"allow_local":false});var off=Model.new()
	ck(off.prepare(src).ok and off.context(z).ok and not off.use_token(z).ok and Rank.effective_status(z,src).rank==29 and not Points.status(z,src).ok,"strict closed new trial but previously paid historical stage still valid")
	ck(FileAccess.get_file_as_bytes(path)==old_bytes,"previous actual Heaven29 final file byte-identical")
	done()
