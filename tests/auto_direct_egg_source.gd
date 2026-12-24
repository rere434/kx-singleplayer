extends SceneTree
const Packs=preload("res://game/egg_package.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Links=preload("res://game/direct_egg_sources.gd")
var checks=0;var errors=[]
func _initialize():call_deferred("run")
func ck(state:bool,text:String)->bool:
	checks+=1
	if not state:errors.append(text)
	return state
func run():
	var src="";var test_source="";var seed="";var historical=[]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--legacy-slot="):historical.append(a.trim_prefix("--legacy-slot="))
		elif a.begins_with("--fixture-root="):test_source=a.trim_prefix("--fixture-root=")
		elif a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-auto-direct-") and ProjectSettings.globalize_path(Links.OVER).begins_with(home+"/") and not FileAccess.file_exists(Links.OVER),"isolated settings for QA; never touch a player override"):end();return
	var b=Birth.new();if not ck(b.open(src,"").ok,"genuine birth source"):end();return
	var model=Packs.source(src,b,true);var summary={}
	for e in model.direct_rows:
		var f=model.facts[e];summary[e]=[f.name,f.type_id,f.look,model.direct_rows[e].price]
	print("AUTO_SOURCE_ACCEPTED ",summary.size()," original rows; static-5 plus verified bridges.")
	ck(model.direct_rows.size()==31 and model.direct_ids().size()==31,"genuine sample 26 source-eligible explicit rows plus five individually reviewed exceptions; four unsupported uAmountLimit=1 left out")
	ck(Packs.DIRECT_CHOICES.all(func(e):return model.direct_rows.has(e)) and model.direct_rows.get("10100300",{}).get("price",-1)==2 and model.direct_rows.get("10100800",{}).get("price",-1)==3 and model.egg_for_type("100800")=="10100800","previous nine preserved and newly discovered original rows")
	ck(["10101400","10400400","10100910","10402300","10212900","10412900","10211300","10101900","10211900","10311900","10413500"].all(func(e):return not model.direct_rows.has(e)),"two zero prices, two conflicting and three unsupported nonmapped rows cannot be bought")
	var syn="98765432\t1\t150\t908070601";var buy="MadeUp 908070601 4"
	ck(Links.parse(syn,buy).bridge.get("908070601",[])==["98765432","1","150","908070601"],"unrelated fictional new identifiers are discoverable with explicit key")
	ck(Links.parse(syn+"\n"+syn,buy).bridge.is_empty() and Links.parse(syn,buy+"\n"+buy).bridge.is_empty() and Links.parse(syn,buy.replace(" 4"," 0")).bridge.is_empty(),"duplicate external keys and zero price rejected")
	ck(Links.parse(syn+"\nbad_species\t1\t150\t908070601",buy).bridge.is_empty() and Links.parse(syn+"\n98765432\t1\t150\tbad_egg",buy).bridge.is_empty(),"conflicting malformed mate of either source key rejects otherwise valid automatic mapping")
	if FileAccess.file_exists(seed):
		var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var before=FileAccess.get_sha256(seed)
		var q=model.quote_direct(p,"10100300")
		ck(q.ok and q.price==2 and model.quote_direct(p,"10100800").get("price",-1)==3,"actual known earned wallet quoted correctly without a per-ID list")
		if not ck(q.ok,"require actual payable offer before proceeding"):end();return
		var next=model.purchase_direct(p,q)
		ck(next.ok and next.profile.inventory.get("10100300")==1 and next.profile.local_spirit_shop.balance==46,"direct dynamically found actual original candidate debits earned wallet")
		var f=FileAccess.open(Links.OVER,FileAccess.WRITE);f.store_string('{"mode":"reviewed_only"}');f.close()
		ck(not model.quote_direct(p,"10100300").ok and model.quote_direct(p,"10200600").ok and not model.ledger(next.profile).is_empty(),"reviewed-only blocks new dynamic quotes, does not erase earned holdings")
		f=FileAccess.open(Links.OVER,FileAccess.WRITE);f.store_string('{"mode":"disabled"}');f.close()
		ck(not model.purchase_direct(p,q).ok and not model.quote_direct(p,"10200600").ok and not model.ledger(next.profile).is_empty(),"disabled prevents even uncommitted former quotes, retains proved stock")
		f=FileAccess.open(Links.OVER,FileAccess.WRITE);f.store_string('{"invalid":"yes"}');f.close()
		ck(not model.quote_direct(p,"10200600").ok and not model.ledger(next.profile).is_empty(),"invalid override freezes new sales, no default fallback or lost earned stock")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Links.OVER))
		ck(FileAccess.get_sha256(seed)==before,"source save byte-identical")
	for each in historical:
		if not ck(FileAccess.file_exists(each),"previously earned purchase archive supplied"):end();return
		var frozen=FileAccess.get_sha256(each);var loaded=JSON.parse_string(FileAccess.get_file_as_string(each)).profile
		var economy=model.ledger(loaded);var established=model.direct_ledger(loaded)
		if not ck(not economy.is_empty() and not established.is_empty() and established.counts.size() in [3,6],"old 3/6 actual receipts still match original binding including each price"):end();return
		var valid=0
		for pet in loaded.pets.values():
			var a=pet.get("birth6",{}).get("acquired",{});var old_egg=a.get("egg_item_id","")
			if established.counts.has(old_egg) and a.get("egg_binding","")!="" and a.egg_binding==model.facts.get(old_egg,{}).get("fingerprint") and a.type_id==pet.type_id:valid+=1
		ck(valid==established.counts.size() and FileAccess.get_sha256(each)==frozen,"old original birth fingerprints, cold read and no mutation")
	if test_source!="":
		var fb=Birth.new()
		if ck(fb.open(test_source,"").ok,"independent fictional-ID fixture has valid local typed birth row"):
			var fm=Packs.source(test_source,fb,true)
			ck(fm.direct_rows.size()==1 and fm.facts.get("908070601",{}).get("type_id","")=="98765432" and fm.direct_rows.get("908070601",{}).get("price",-1)==2 and fm.portrait("908070601")!=null and fm.egg_for_type("98765432")=="908070601","new unrelated species AND egg IDs pass full actual file parsing, raw price/double look/face without code changes")
	end()
func end():
	print("AUTO_DIRECT_SOURCE_GUARD ",JSON.stringify({"passed":checks-errors.size(),"failed":errors}));quit(0 if errors.is_empty() else 1)
