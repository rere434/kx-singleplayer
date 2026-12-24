extends SceneTree
## Independently read the earlier genuine Heaven29 and the exact settled
## Golden36 archive. Do not replay battles or award ranks/points here.
const Rank=preload("res://game/ascension_authority.gd")
const Gold=preload("res://game/golden_progress_record.gd")
const Points=preload("res://game/golden_points.gd")
const HeavenPoints=preload("res://game/heaven_points.gd")
const EarthPoints=preload("res://game/immortal_points.gd")
const GP=preload("res://game/god_power.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=5 or FileAccess.get_sha256(a[1])!=a[2] or FileAccess.get_sha256(a[3])!=a[4]:quit(2);return
	var old=JSON.parse_string(FileAccess.get_file_as_string(a[1])).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(a[3])).profile
	var i=Rank.effective_status(old,a[0]);var r=Rank.effective_status(p,a[0]);var g=GP.authority(p,a[0]);var l=GP.ledger(p,g);var y=Yuan.status(p);var q=Points.status(p,a[0]);var h=HeavenPoints.status(p,a[0]);var earth=EarthPoints.status(p,a[0]);var c=Credit.ledger(p);var w=Mall.ledger(p);var stages=r.get("golden_history",[]);var waves={};var foes=0;var payments={};var paid_contribution=0;var paid_spirit=0;var stages_ok=true
	for n in stages.size():
		var s=stages[n];var b=s.purchase;stages_ok=stages_ok and s.target==31+n and s.yuan_level==Gold.need_level(31+n) and s.consumed and s.phase=="ascended" and s.waves.size()==9 and not payments.has(b.uid)
		stages_ok=stages_ok and b.item==("2002352" if n==0 else "2002353") and b.price==(980 if n==0 else 200) and b.currency==("source_spirit" if n==0 else "guide_contribution")
		payments[b.uid]=true
		if b.currency=="source_spirit":paid_spirit+=int(b.price)
		else:paid_contribution+=int(b.price)
		for item in s.waves:
			stages_ok=stages_ok and item.result=="win" and not waves.has(item.ticket) and not item.ticket in p.claimed
			waves[item.ticket]=true
			for f in item.foes:
				stages_ok=stages_ok and f.start_hp>0 and f.final_hp==0;foes+=1
	var checks=[i.ok and i.rank==29 and r.ok and r.rank==36,stages.size()==6 and stages_ok and payments.size()==6 and waves.size()==54 and foes==204,r.heaven==i.heaven and r.history==i.history and r.heaven_history==i.heaven_history and r.heaven_stage.is_empty() and r.golden_stage.is_empty(),not Gold.settings().allow_local and Rank.training_cap(p,a[0])==201 and [30,37,38,39,40].all(func(n):return Rank.row_grade(a[0],n).is_empty()),g.get("rank")==36 and g.get("cap")==8954 and l.get("gp")==7144,q.ok and q.spent==15 and q.remaining==0 and q.limit==15,h.ok and h.spent==25 and earth.ok and earth.limit==20,y.ok and y.data.level==201,p.level==old.level and p.xp==old.xp and p.level==282,p.wins==42 and p.wins==old.wins+10 and p.gold==8152 and w.balance==564 and w.balance==Mall.ledger(old).balance-paid_spirit and paid_spirit==980 and paid_contribution==1000 and Credit.balance(c)==2,p.martial_lessons.known.get("100027")==12,FileAccess.get_sha256(a[1])==a[2] and FileAccess.get_sha256(a[3])==a[4]]
	print("GOLDEN_EARNED_COLD ",JSON.stringify({"checks":checks,"rank":r.get("rank"),"waves":waves.size(),"foes":foes,"payments":payments.size(),"gp":l.get("gp"),"points":q.get("spent"),"wins":p.get("wins"),"silvers":p.get("gold"),"spirit":w.get("balance"),"contribution":Credit.balance(c),"sha":FileAccess.get_sha256(a[3])}));quit(1 if checks.has(false) else 0)
