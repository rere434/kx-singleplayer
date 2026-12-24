extends SceneTree
const Source=preload("res://quests/cultivation_followup/source.gd")
var good=0
var bad=[]
func check(v:bool,s:String)->void:
	if v:good+=1
	else:bad.append(s);push_error(s)
func _initialize()->void:
	var root=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root=arg.trim_prefix("--asset-root=")
	var s=Source.new()
	if not s.prepare(root):
		print("CULTIVATION_FOLLOWUP_GAPS ",s.gaps)
		quit(1);return
	check(s.source_ok and s.fresh(),"all selected original files pinned and current")
	check(s.quests.size()==10 and s.items.size()==12 and s.gear.size()==3 and s.species.size()==4,"10 original quests, nine materials and three reward armor types, four exact species")
	var total_xp=0;var total_gold=0;var total_gear=0
	for i in range(6133,6143):
		var id=str(i);var row:Dictionary=s.quests[id]
		check(row.predecessor==str(i-1),"strict predecessor "+id)
		check(int(row.lv)==(15 if i==6133 else 20),"source level "+id)
		total_xp+=int(row.xp);total_gold+=int(row.gold);total_gear+=row.gear.size()
		check(not s.readiness(id).ready,"read-only source must not claim live task "+id)
	check(total_xp==55000 and total_gold==48000 and total_gear==4,"source rewards (not local economy yet)")
	check(s.quests["6133"].pet_stars==10 and s.quests["6133"].species=="402100" and s.quests["6133"].quantity==2,"actual specific 10-star fox reward; two original crystals")
	check(s.quests["6133"].gear==["181011","180011"] and s.quests["6134"].gear==["160011","181011"],"repeat gear reward requires real inventory policy, not quietly discarded")
	check(s.items["2010952"].pack_limit==5 and s.items["2010952"].amount_limit==1,"original crystal pack limit preserved; no guessed generic stack")
	check(s.items["2010954"].action==9200000 and s.items["2010958"].action==9200000,"unknown original action IDs retained as inert evidence")
	check(s.items["2010959"].description.contains("酋长") and s.quests["6141"].row.content.contains("小龙女") and s.quests["6141"].kind=="conflict","documented real source contradiction")
	check(s.quests["6138"].kind=="courier" and s.quests["6140"].kind=="courier","exact courier stages, not monster drops")
	check(s.gear["180011"].slot=="boots" and s.gear["181011"].slot=="boots" and s.gear["160011"].slot=="belt","existing source armor consumers verify identity")
	check(s.species["402100"].pid==32 and s.species["402100"].look=="401" and s.species["402100"].template=="10003","reviewed specific fox crosswalk")
	check(s.species["101300"].pid==18 and s.species["101300"].look=="444" and s.species["101300"].template=="10028","reviewed specific dragon girl crosswalk")
	check(s.species["402900"].pid==17 and s.species["402900"].look=="415" and s.species["402900"].template=="10091","reviewed specific bear crosswalk")
	check(s.species["401800"].pid==35 and s.species["401800"].look=="480" and s.species["401800"].template=="10007","chief identity only, not used as dragon girl substitute")
	check(s.species["402100"].same_name_other_types==["420200","841600"] and s.species["101300"].same_name_other_types==["225700","841900"],"same-name rows not admitted")
	check(s.maps["2000"].domains==["2000"] and "2010" in s.maps["2010"].domains and "6010" in s.maps["2010"].domains,"physical map doesn't prove logical quest domain")
	check(not s.route.native_link and s.route.missing_destination=="2010-4","broken reciprocal native route not claimed")
	for id in ["2000","2010"]:
		if not s.maps[id].file_exists:
			check(not s.terrain(id).ok,"missing actual DMAP blocks real terrain "+id)
		else:
			print("TERRAIN_PRESENT ",id," (explicit scene audit required)")
	print("CULTIVATION_FOLLOWUP_SOURCE ",JSON.stringify({"checks":good,"failed":bad,"gaps":s.gaps,"body":s.species.keys().map(func(id):return {"id":id,"ready":s.species[id].model.ok,"missing":s.species[id].body_missing}),"original_rewards":{"xp":total_xp,"gold":total_gold,"gear_issues":total_gear}}))
	quit(0 if bad.is_empty() else 1)
