extends SceneTree
const Fee=preload("res://game/altar_spirit_grass.gd")
const Shop=preload("res://game/local_spirit_shop.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var b=JSON.parse_string(FileAccess.get_file_as_string(args[0])).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(args[1])).profile
	var w=Shop.ledger(p);var h=Fee.history(p,w);var m="hatched_10";var d="hatched_7"
	var checks={"typed_payment":w.get("balance")==38 and w.get("earned")==48 and w.get("spent")==10 and w.get("purchase",{}).get("kind")=="altar_grass_fee","history":h.get("data",{}).get("entries",[]).size()==1,"held":p.inventory==b.inventory and p.fusion_grass==b.fusion_grass,"no_vessel_change":p.local_immortal_vessel==b.local_immortal_vessel and p.local_immortal_grass_purchases==b.local_immortal_grass_purchases,"first_six":b.pets[m].fusion_daily.used==6 and b.local_immortal_grass_purchases.used==1,"uid":p.pets[m].birth6.uid==b.pets[m].birth6.uid and not p.pets.has(d) and h.get("consumed",{}).has(b.pets[d].birth6.uid),"seventh":p.pets[m].fusion_daily.used==7 and p.pets[m].fusion_practice-b.pets[m].fusion_practice==10}
	checks.only_donor_removed=d in b.pets and not d in p.pets and b.pets.size()==10 and p.pets.size()==9 and p.pets[m].level==51
	checks.other_individuals=true
	for key in b.pets:
		if key not in [m,d] and b.pets[key]!=p.pets.get(key):checks.other_individuals=false
	checks.zero_numerical_gain_expected=true
	for key in ["hp","mp","atk","def","agi","luck"]:
		if b.pets[d].birth6.current[key]>b.pets[m].birth6.current[key] or p.pets[m].birth6.current[key]!=b.pets[m].birth6.current[key]:checks.zero_numerical_gain_expected=false
	checks.owner_money_xp_untouched=b.gold==p.gold and b.xp==p.xp and b.wins==p.wins and b.wins==10 and p.level==b.level
	checks.no_unrelated_primary_mutation=true
	for key in b.pets[m]:
		if key not in ["birth6","fusion_practice","fusion_daily","local_initial_star"] and b.pets[m][key]!=p.pets[m].get(key):checks.no_unrelated_primary_mutation=false
	checks.fee_quantity=not h.is_empty() and h.data.entries[0].ordinal==7 and h.data.entries[0].currency=="spirit" and h.data.entries[0].cost==10 and h.data.entries[0].main==b.pets[m].birth6.uid and h.data.entries[0].aux==[b.pets[d].birth6.uid] and h.data.entries[0].receipt==w.purchase.uid

	var changed=[]
	for key in p:
		if p.get(key)!=b.get(key):changed.append(key)
	changed.sort()
	checks.only_fields=changed==["local_altar_spirit_grass_v1","local_spirit_shop","pets"]
	print("ALTAR_SPIRIT_COLD ",JSON.stringify({"checks":checks,"changed_fields":changed}));quit(1 if false in checks.values() else 0)
