extends SceneTree
## Read only the exact two already earned actual profiles. 72 distinct later
## challenge tickets, not re-run enemies or ordinary reward transactions.
const Rank=preload("res://game/ascension_authority.gd")
const Later=preload("res://game/heaven_progress_record.gd")
const Points=preload("res://game/heaven_points.gd")
const GP=preload("res://game/god_power.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=5 or FileAccess.get_sha256(a[1])!=a[2] or FileAccess.get_sha256(a[3])!=a[4]:quit(2);return
	var old=JSON.parse_string(FileAccess.get_file_as_string(a[1])).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(a[3])).profile
	var i=Rank.effective_status(old,a[0]);var r=Rank.effective_status(p,a[0]);var g=GP.authority(p,a[0]);var l=GP.ledger(p,g);var y=Yuan.status(p);var q=Points.status(p,a[0]);var c=Credit.ledger(p);var w=Mall.ledger(p);var h=r.get("heaven_history",[]);var waves={};var foes=0;var payments={};var stages_ok=true
	for n in h.size():
		var s=h[n];var b=s.purchase;stages_ok=stages_ok and s.target==22+n and s.yuan_level==174+2*n and s.consumed and s.phase=="ascended" and s.waves.size()==9 and b.currency=="guide_contribution" and b.price==200 and b.item=="2001995" and not payments.has(b.uid)
		payments[b.uid]=true
		for item in s.waves:
			stages_ok=stages_ok and item.result=="win" and not waves.has(item.ticket) and not item.ticket in p.claimed
			waves[item.ticket]=true
			for f in item.foes:
				stages_ok=stages_ok and f.start_hp>0 and f.final_hp==0
				foes+=1
	var checks=[i.ok and i.rank==21 and r.ok and r.rank==29,h.size()==8 and stages_ok and payments.size()==8 and waves.size()==72 and foes==272,r.heaven==i.heaven and r.history==i.history and r.heaven_stage.is_empty(),not Later.settings().allow_local and Rank.training_cap(p,a[0])==190 and Rank.row_grade(a[0],31).get("yuan_req")==190 and r.golden_history.is_empty() and r.golden_stage.is_empty(),g.get("rank")==29 and g.get("cap")==5054 and l.get("gp")==4544,q.ok and q.spent==25 and q.remaining==0 and q.limit==25,y.ok and y.data.level==188,p.level==old.level and p.xp==old.xp and p.level==282,p.wins==32 and p.wins==old.wins+10 and p.gold==7402 and w.balance==1544 and Credit.balance(c)==2,p.martial_lessons.known.get("100027")==12,not p.inventory.has("2001995") or Later.amount(p)==0,FileAccess.get_sha256(a[1])==a[2] and FileAccess.get_sha256(a[3])==a[4]]
	print("HEAVEN_LATER_EARNED_COLD ",JSON.stringify({"checks":checks,"rank":r.get("rank"),"waves":waves.size(),"foes":foes,"payments":payments.size(),"gp":l.get("gp"),"points":q.get("spent"),"sha":FileAccess.get_sha256(a[3])}));quit(1 if checks.has(false) else 0)
