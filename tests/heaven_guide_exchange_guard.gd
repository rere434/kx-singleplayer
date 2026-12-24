extends SceneTree
const Rec=preload("res://game/heaven_ascension_record.gd")
const Token=preload("res://game/heaven_token_source.gd")
const Model=preload("res://game/heaven_ascension.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Points=preload("res://game/heaven_points.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("HEAVEN_GUIDE_FAIL ",t)
	return v
func put(d:Dictionary):var f=FileAccess.open(Rec.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func finish():print("HEAVEN_GUIDE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var root_="";var earlier="";var done=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):earlier=a.trim_prefix("--profile=")
		if a.begins_with("--ascended="):done=a.trim_prefix("--ascended=")
	var first=FileAccess.get_file_as_bytes(earlier);var second=FileAccess.get_file_as_bytes(done)
	var p=JSON.parse_string(first.get_string_from_utf8()).profile;var actual=JSON.parse_string(second.get_string_from_utf8()).profile
	if not ck(Rank.effective_status(p,root_).rank==19 and Yuan.status(p).data.level==170 and Rank.effective_status(actual,root_).rank==21 and actual[Rec.KEY].purchase.currency=="source_spirit" and actual[Rec.KEY].purchase.price==980 and Points.status(actual,root_).remaining==0,"genuine previous rank19 and purchased 980 original route completed rank21 unchanged by new code"):finish();return
	var orig=Rec.settings();ck(orig.payment_mode=="source_spirit" and not orig.allow_local and Rec.price_for(orig,"source_spirit")==980 and Rec.price_for(orig,"guide_contribution")==0,"strict default and existing original merchant preserved")
	var model=Token.new()
	if not ck(model.prepare(root_) and model.row.uEmoneyPrice=="980" and model.row.unContributionPrice=="0" and Rec.GUIDE_CONTRIBUTION_PRICE==200,"exact original merchant source and separately documented guide price"):finish();return
	put({"allow_local":true,"payment_mode":"original_either"})
	var cfg=Rec.settings()
	ck(Rec.payment_modes(cfg)==["source_spirit","guide_contribution"] and Rec.price_for(cfg,"source_spirit")==980 and Rec.price_for(cfg,"guide_contribution")==200 and Rec.price_for(cfg,"local_contribution")==0 and Rec.price_for(cfg)==0,"explicit both originals, neither inferred nor third competing price")
	ck(not model.preview(p,"guide_contribution").ok,"true actual Yuan170 still requires actual level before exchange")
	# Detached original-source level math only; actual test earns 172 via normal.
	var q=p.duplicate(true)
	if not ck(Yuan.apply(q,{"hero":0,"yuan":2000,"bound":true},100,root_) and Yuan.status(q).data.level==172,"controlled arithmetic source next cap, never save player"):finish();return
	var w=Credit.ledger(q);var mall=Mall.ledger(q)
	if not ck(model.preview(q,"guide_contribution").ok and model.preview(q,"source_spirit").ok and not model.preview(q,"local_contribution").ok,"both actual existing currencies available on explicit mode; legacy local not silently allowed"):finish();return
	var candidate=model.buy(q,"guide_contribution")
	if not ck(candidate.ok,"detached source NPC200 candidate"):print("HEAVEN_GUIDE_BUY ",JSON.stringify(candidate));finish();return
	var result=candidate.profile;var r=result[Rec.KEY];var c=Credit.ledger(result)
	ck(r.purchase.currency=="guide_contribution" and r.purchase.price==200 and r.purchase.serial==0 and c.spent==w.spent+200 and c.earned==w.earned and Credit.balance(c)==Credit.balance(w)-200 and Mall.ledger(result)==mall and Rec.amount(result)==Rec.amount(q)+1 and result.gold==q.gold,"one exact 200 contribution and item, real other wallet untouched")
	ck(Rank.effective_status(result,root_).rank==19 and not model.buy(result,"source_spirit").ok and not model.buy(result,"guide_contribution").ok,"duplicate across routes blocked, token purchase not heaven")
	var f=result.duplicate(true);f[Rec.KEY].purchase.price=980
	ck(not Rank.effective_status(f,root_).ok,"wrong documented guide price rejected")
	f=result.duplicate(true);f[Rec.KEY].purchase.currency="local_contribution"
	ck(not Rank.effective_status(f,root_).ok,"wrong competing local price channel rejected")
	var tr=Model.new()
	ck(tr.prepare(root_).ok and tr.context(result).ok and tr.context(result).state.record.purchase.currency=="guide_contribution" and not tr.ascend(result).ok,"paid guide route may proceed only true same-policy status, no early ascension")
	put({"allow_local":true,"payment_mode":"guide_contribution"})
	ck(Rec.price_for(Rec.settings())==200 and not model.preview(q,"source_spirit").ok and model.preview(q,"guide_contribution").ok,"guide only configured route shares fixed official price")
	put({"allow_local":true,"payment_mode":"local_contribution","local_contribution_price":440})
	ck(Rec.price_for(Rec.settings(),"local_contribution")==440 and Rec.price_for(Rec.settings(),"guide_contribution")==0 and not model.preview(q,"guide_contribution").ok,"old explicit local override independent, not official")
	put({})
	ck(Rank.effective_status(actual,root_).rank==21 and Rank.effective_status(result,root_).rank==19 and not model.preview(q,"guide_contribution").ok,"strict restored; genuine prior Spirit purchase and controlled guide receipts readable but new purchases locked")
	ck(FileAccess.get_file_as_bytes(earlier)==first and FileAccess.get_file_as_bytes(done)==second,"both prior real input files byte exact")
	finish()
