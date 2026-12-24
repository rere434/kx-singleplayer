extends SceneTree
## Read actual previously paid production-model profile. Missing body means
## not a real battle claim; never simulate a new purchase or write this file.
const T=preload("res://game/pet_thorns_art.gd")
const A=preload("res://game/pet_arts.gd")
const B=preload("res://game/pet_birth_stats.gd")
const J=preload("res://game/pet_journal.gd")
const E=preload("res://game/egg_catalog.gd")
const W=preload("res://game/local_spirit_shop.gd")
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=3 or FileAccess.get_sha256(a[1])!=a[2]:quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(a[1]));var keys=p.pets.keys().filter(func(k):return p.pets[k].get("type_id")==T.TYPE)
	if keys.size()!=1:quit(2);return
	var k=keys[0];var v=p.pets[k];var uid=v.birth6.uid;var b=B.new();var valid=b.open(a[0],"").ok;var art=A.new();art.load_local(a[0]);var index=E.new();index.configure(a[0],b)
	var checks=[valid and b.inspect(v).ok,art.thorn.grades.size()==9 and art.thorn.has_species(T.TYPE),art.thorn.rank_of(v)==1 and v[T.KEY].uid==uid,v.origin=="local_egg_hatch" and v.avatar==T.BODY and v.birth6.get("acquired",{}).get("egg_item_id")=="10100700",p[J.KEY].individuals[uid].wins==0 and not art.next_rank(p,k,b).ok,index.combat_pet(v).is_empty() and not v.deployed and v.total_stars==0,W.ledger(p).balance==1542 and p.gold==6174 and p.wins==33,FileAccess.get_sha256(a[1])==a[2]]
	print("THORNS_EARNED_COLD ",JSON.stringify({"checks":checks,"paid_grade":art.thorn.rank_of(v),"actual_owned_wins":p[J.KEY].individuals[uid].wins,"source_body_available":not index.combat_pet(v).is_empty(),"sha":FileAccess.get_sha256(a[1])}));quit(1 if checks.has(false) else 0)
