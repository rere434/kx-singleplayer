extends SceneTree
## Read the actual previously settled profile under the default strict policy.
## No gameplay replay, awarded levels, edited player state or writes.
const Rank=preload("res://game/ascension_authority.gd")
const Heaven=preload("res://game/heaven_ascension_record.gd")
const GP=preload("res://game/god_power.gd")
const Points=preload("res://game/heaven_points.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const School=preload("res://game/martial_school.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=3 or FileAccess.get_sha256(args[1])!=args[2]:quit(2);return
	var before=FileAccess.get_file_as_bytes(args[1]);var disk=JSON.parse_string(before.get_string_from_utf8())
	if not disk is Dictionary or not disk.get("profile") is Dictionary:quit(2);return
	var p=disk.profile;var a=Rank.effective_status(p,args[0]);var g=GP.authority(p,args[0]);var l=GP.ledger(p,g);var pt=Points.status(p,args[0]);var y=Yuan.status(p);var w=Mall.ledger(p);var m=School.new();m.setup_school(1)
	var ready=m.load_source(args[0]).ok;var cut=m.current_row(p,"100027") if ready else {}
	var r=a.get("heaven",{});var purchase=r.get("purchase",{});var waves=r.get("waves",[]);var checks=[not Heaven.settings().allow_local,a.ok and a.rank==21 and a.history.size()==8,r.get("phase")=="ascended" and r.get("consumed")==true and waves.size()==9,purchase.get("price")==980 and purchase.get("currency")=="source_spirit",g.get("cap")==2358 and g.get("rank")==21 and l.get("gp")==1744,pt.ok and pt.spent==5 and pt.remaining==0,y.ok and y.data.level==172,p.get("level")==282 and p.get("xp")==86,p.get("wins")==22 and p.get("gold")==6642,w.get("balance")==1544,ready and cut.get("rank")==12 and cut.get("hp_cut_pct")==70 and cut.get("hp_cut_cap")==70000 and cut.get("gp_cost")==500 and cut.get("cost")==121,before==FileAccess.get_file_as_bytes(args[1])]
	print("HEAVEN_EARNED_COLD ",JSON.stringify({"checks":checks,"rank":a.get("rank"),"gold":p.get("gold"),"gp":l.get("gp"),"heaven_waves":waves.size(),"skill_rank":cut.get("rank"),"sha":FileAccess.get_sha256(args[1])}));quit(1 if checks.has(false) else 0)
