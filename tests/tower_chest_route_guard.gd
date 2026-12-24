extends SceneTree
const K=preload("res://quests/tower_entry/contract.gd")
const S=preload("res://quests/tower_entry/source.gd")
const Index=preload("res://world/poi_index.gd")
var n=0;var errors=[]
func ck(v:bool,msg:String):
	if v:n+=1
	else:errors.append(msg);push_error(msg)
func _initialize():
	var root_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_path=a.trim_prefix("--asset-root=")
	var source=S.new();var idx=Index.new()
	if not source.prepare(root_path):push_error(str(source.gaps));quit(1);return
	idx.load_local(root_path)
	var chest=[]
	for point in idx.points.get("2060",[]):
		if point.get("kind")=="原NPC图标" and str(point.get("npc_id"))=="1782":chest.append(point)
	ck(chest.size()==1,"actual original NPC flag unique")
	if chest.size()!=1:quit(1);return
	var found:Dictionary=chest[0].duplicate(true)
	ck(found.cell==[113,130] and found.get("quests",[]).is_empty(),"actual original flag has no Begin/Finish quest links")
	ck(source.quests["6182"].row.intention0=="点击[npc 通灵宝箱 1782 2060 113 130]，获得通灵宝签[chk_item 1 2011036 1]","actual objective binds only this chest")
	found.map_id="2060";found.reachable=true # actual group plus detached routing predicate; NOT original terrain
	ck(K.chest_card(found),"exact source flag is eligible only at a truly reachable original objective")
	for pair in [["reachable",false],["map_id","6060"],["npc_id","1778"],["kind","原导航点"],["cell",[116,129]]]:
		var wrong=found.duplicate(true);wrong[pair[0]]=pair[1]
		ck(not K.chest_card(wrong),"reject controlled wrong flag "+pair[0])
	print("TOWER_CHEST_ROUTE ",JSON.stringify({"checks":n,"failed":errors,"actual_source_flag":true,"reachable_is_fixture":true}))
	quit(0 if errors.is_empty() else 1)
