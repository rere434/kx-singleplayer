extends SceneTree
## Read both actual bought, hatched and paid source pets. This is a model
## receipt only, not a native-body genuine encounter or new profile write.
const H=preload("res://game/pet_spring_heal_art.gd")
const A=preload("res://game/pet_arts.gd")
const B=preload("res://game/pet_birth_stats.gd")
const J=preload("res://game/pet_journal.gd")
const E=preload("res://game/egg_catalog.gd")
const W=preload("res://game/local_spirit_shop.gd")
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=3 or FileAccess.get_sha256(a[1])!=a[2]:quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(a[1]));var keys=p.pets.keys().filter(func(k):return p.pets[k].get("type_id") in ["100300","101500"])
	if keys.size()!=2:quit(2);return
	var b=B.new();var valid=b.open(a[0],"").ok;var art=A.new();art.load_local(a[0]);var index=E.new();index.configure(a[0],b);var ids={};var checks=[valid and art.spring.species.size()==2 and art.spring.grades.size()==9]
	for k in keys:
		var v=p.pets[k];var uid=v.birth6.uid;var is_bubu=v.type_id=="100300";ids[uid]=true
		checks.append(b.inspect(v).ok and art.spring.rank_of(v)==1 and v[H.KEY].uid==uid and v.origin=="local_egg_hatch")
		checks.append(v.avatar==("monster_431" if is_bubu else "monster_493") and v.birth6.get("acquired",{}).get("egg_item_id")==("10100300" if is_bubu else "10101500"))
		checks.append(p[J.KEY].individuals[uid].wins==0 and not art.next_rank(p,k,b).ok and index.combat_pet(v).is_empty() and not v.deployed and v.total_stars==0)
	checks.append(ids.size()==2 and W.ledger(p).balance==1540 and p.gold==6138 and p.wins==33 and FileAccess.get_sha256(a[1])==a[2])
	print("SPRING_EARNED_COLD ",JSON.stringify({"checks":checks,"owned_pets":keys.size(),"source_body_available":false,"sha":FileAccess.get_sha256(a[1])}));quit(1 if checks.has(false) else 0)
