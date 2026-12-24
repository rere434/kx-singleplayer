extends SceneTree
## Actual previous daily purchases, separate owners, no rerun or writes.
const Rec=preload("res://game/active_practice_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Hero=preload("res://game/hero_growth.gd")
const Cook=preload("res://game/cooking.gd")
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=5 or FileAccess.get_sha256(a[1])!=a[2] or FileAccess.get_sha256(a[3])!=a[4]:quit(2);return
	var special=JSON.parse_string(FileAccess.get_file_as_string(a[1])).profile;var free=JSON.parse_string(FileAccess.get_file_as_string(a[3])).profile
	var s=Rec.status(special);var f=Rec.status(free);var h=Hero.new();var c=Cook.new()
	if not s.ok or not f.ok or not h.prepare(a[0]).ok or not c.prepare(a[0]):quit(3);return
	var h1=h.status(free);var plate=c.ledger(special)
	var checks=[s.special==1 and s.free==0 and s.potential==0 and s.reserve==0 and s.allocated[5]==1 and s.allocated_total==1,
		f.special==0 and f.free==1 and f.potential==0 and f.allocated_total==0,
		s.record.owner!=f.record.owner and s.last_day==f.last_day,
		s.record.history.size()==1 and f.record.history.size()==1 and s.record.history[0].purchase.uid!=f.record.history[0].purchase.uid,
		s.record.history[0].purchase.item=="2011869" and f.record.history[0].purchase.item=="2011869" and s.record.history[0].purchase.price==50 and f.record.history[0].purchase.price==50,
		Credit.balance(Credit.ledger(special))==572 and Credit.balance(Credit.ledger(free))==432,
		Rank.effective_status(special,a[0]).rank==19 and Rank.effective_status(free,a[0]).rank==19 and special.level==193 and special.wins==32 and free.level==282 and free.wins==19,
		Rec.cooking_score(special)==1 and plate.plates.size()==1 and plate.plates[0].item=="4251020" and plate.plates[0].practice_score_bonus==1 and special.singleplayer_cooking.profession_xp==240,
		Rec.cooking_score(free)==0 and h1.ok and h1.earned==757 and h1.alloc[2]==530 and h1.reserve==0 and h1.practice_points==1,
		FileAccess.get_sha256(a[1])==a[2] and FileAccess.get_sha256(a[3])==a[4]]
	print("ACTIVE_PRACTICE_EARNED_COLD ",JSON.stringify({"checks":checks,"durable_player_writes":0}));quit(1 if checks.has(false) else 0)
