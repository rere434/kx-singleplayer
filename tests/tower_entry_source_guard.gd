extends SceneTree
const S=preload("res://quests/tower_entry/source.gd")
var good=0;var bad=[]
func check(ok:bool,s:String):
	if ok:good+=1
	else:bad.append(s);push_error(s)
func _initialize():
	var root=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root=a.trim_prefix("--asset-root=")
	var s=S.new()
	if not s.prepare(root):
		print("TOWER_SOURCE_FAIL ",s.gaps);quit(1);return
	check(s.source_ok and s.fresh(),"actual original source current")
	check(s.quests.size()==7 and s.items.size()==13,"seven exact original rows, thirteen original objects")
	check(s.quests["6175"].pre=="" and s.quests["6175"].level==45 and s.quests["6175"].row.canaccept=="1" and s.quests["6175"].reward_ids.is_empty(),"independent current source 45, no old implied prior or extra material")
	check(s.quests["6175"].xp==12400 and s.quests["6175"].gold==10000,"exact original entry rewards only (no contribution)")
	check(s.quests["6182"].pre=="6175" and s.quests["6182"].xp==26740 and s.quests["6182"].gold==10000,"actual tower sequential chest quest")
	check(s.quests["6182"].row.intention0=="点击[npc 通灵宝箱 1782 2060 113 130]，获得通灵宝签[chk_item 1 2011036 1]","original chest actual ID, position and quantity")
	check(s.items["2011036"].desc.contains("通灵宝箱") and s.items["2011036"].action==0 and s.items["2011036"].pack==0,"precise one task token, not generic random reward")
	check(s.quests["6184"].pre=="6182" and s.quests["6184"].row.content.contains("他可以送你上去"),"original later NPC transfer text only")
	check(s.quests["6185"].use_item=="2011037" and s.items["2011037"].action==9200000 and s.quests["6185"].kind=="strict_trial","unknown active item action remains inert")
	check(s.quests["6186"].pre=="6185" and s.items["2011038"].desc.contains("通过八宝赤莲"),"can't receive later reward without trial")
	check(s.quests["6160"].pre=="" and s.quests["6160"].level==35 and s.quests["6160"].kind=="readonly" and s.quests["6161"].pre=="6160","independent Lv35 original data read-only, not prerequisite inferred")
	check(s.items["2006263"].action==9200000 and s.items["2006263"].pack==99 and s.items["2006263"].desc.contains("本门派"),"sealed book-box source only")
	var wanted={"1":["8001420"],"2":["8001560","8001564"],"3":["8001431","8001440"],"4":["8001410","8001561"],"5":["8001500"],"6":["8001570"]}
	for key in wanted:
		var a=s.candidates.get(key,[]).duplicate();a.sort()
		check(a==wanted[key],"actual class family school and small book set "+key)
	var expected={"2020":[1155,190],"2050":[1008,1008],"2060":[990,270],"10080":[140,81]}
	for d in expected:
		check(int(s.maps[d].refs)==expected[d][0] and int(s.maps[d].unique)==expected[d][1],"actual original PUL uses/distinct refs "+d)
	check(s.maps["2020"].declared_base=="puzzlesave/q-decharge01.pux" and s.maps["2020"].candidate_pul=="map/puzzle/q-decharge01.pul","PUX base not same-stem PUL")
	check(s.maps["2050"].domains==["2050"] and s.maps["2060"].domains==["2060","6060"] and s.maps["10080"].domains.size()==20,"logical domain must be actual unique/confirmed")
	check(not s.native.proof.proof("2050-2").ok and not s.native.proof.proof("2060-0").ok and not s.native.proof.proof("2060-2").ok,"nonreciprocal native routes not claimed")
	check(not s.terrain("2020").ok and "6184" in S.LIVE_IDS,"data-only PUX refused; source-specified NPC transfer only conditional")
	if not s.maps["10080"].file_exists:check(not s.terrain("10080").ok,"missing actual tower top refuses transfer even with indexed PUL")
	if not s.maps["2050"].file_exists or not s.maps["2060"].file_exists:check(s.receipt_stamp()=="" and (not s.maps["2050"].file_exists or not s.terrain("2050").ok or not s.maps["2060"].file_exists or not s.terrain("2060").ok),"current missing whole maps cannot sign real receipt")
	print("TOWER_ENTRY_SOURCE ",JSON.stringify({"checks":good,"failed":bad,"gaps":s.gaps,"maps":s.maps,"school_candidates":s.candidates}))
	quit(0 if bad.is_empty() else 1)
