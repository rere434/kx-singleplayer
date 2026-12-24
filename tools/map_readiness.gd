extends SceneTree
## Source preflight; no scene, account, quest reward, profile or player movement.
## Prints one JSON line; intended to run directly on the user's full loose asset directory.
const Maps=preload("res://world/map_library.gd")
const NPC=preload("res://world/map_labels.gd")
const Quests=preload("res://quests/newplayer/catalog.gd")
const Gates=preload("res://world/native_gate.gd")
var maps=Maps.new()
var terrain={}
func _initialize():call_deferred("run")
func coords(p:Vector2i)->Array:return [p.x,p.y]
func accessible(g:Dictionary,start:Vector2i)->PackedByteArray:
	var count:int=g.cols*g.rows
	var mask=PackedByteArray();mask.resize(count)
	if start.x<0 or start.y<0 or start.x>=g.cols or start.y>=g.rows:return mask
	var index:int=start.y*g.cols+start.x
	if not g.grid[index]:return mask
	var q=PackedInt32Array();q.resize(count);q[0]=index;var rd=0;var wr=1;mask[index]=1
	while rd<wr:
		var at:int=q[rd];rd+=1
		var x:int=at%g.cols;var y:int=at/g.cols
		for dest in [at-1 if x>0 else -1,at+1 if x+1<g.cols else -1,at-g.cols if y>0 else -1,at+g.cols if y+1<g.rows else -1]:
			if dest>=0 and not mask[dest] and g.grid[dest]:mask[dest]=1;q[wr]=dest;wr+=1
	return mask
func get_terrain(id:String)->Dictionary:
	if terrain.has(id):return terrain[id].note
	var s=maps.begin_check(id)
	while s.phase=="checking":s.step(32,20000)
	var good=s.phase=="ready" and s.unchanged()
	var note={"file":id,"dmap_exists":maps.rows.get(id,{}).get("present",false),"strict_terrain_ready":good,"reason":s.why,"floor_references":s.total,"floor_present":s.present,"decoded_distinct":s.decoded}
	var g={"cols":s.raw.cols,"rows":s.raw.rows,"grid":s.raw.grid} if good else {}
	var cells=accessible(g,s.start) if good else PackedByteArray()
	if good:note["spawn"]=coords(s.start);note["reachable_from_spawn"]=cells.count(1)
	terrain[id]={"note":note,"g":g,"cells":cells};return note
func can_walk(id:String,p:Vector2i)->bool:
	var v=terrain.get(id,{})
	if v.is_empty() or v.g.is_empty():return false
	return Gates.valid_landing(v.g,p) and v.cells[p.y*v.g.cols+p.x]==1
func run():
	var src="";var extra=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):src=a.trim_prefix("--source=").replace("\\","/")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=").replace("\\","/")
		else:quit(2);return
	if not src.is_absolute_path() or not DirAccess.dir_exists_absolute(src) or (extra!="" and not DirAccess.dir_exists_absolute(extra)):printerr("--source must be an existing absolute loose resource root");quit(2);return
	maps.build(src,extra)
	var f=NPC.new();f.scan(src)
	var qu=Quests.new();qu.scan(src,true)
	var c:Dictionary=qu.records.get("3752",{})
	var gate=Gates.new();var gate_tables=gate.read_tables(src)
	var city_id=str(f.maps.get("1000",""));var city={"logical":"1000","physical":city_id,"source_flags":f.flags.get("1000",[]).size(),"flags_reachable_from_spawn":null,"quest_table_found":not c.is_empty(),"source_npc":{},"visit_possible_without_reward":false,"reason":str(c.get("why","本机无可读首程任务3752"))}
	if city_id!="":
		var cd=get_terrain(city_id);city.terrain=cd
		var pt:Dictionary=c.get("end",{})
		if not pt.is_empty():
			city.source_npc={"id":pt.id,"name":pt.name,"cell":pt.cell,"matches_independent_flag":c.get("end_check",{}).get("addr",false)}
		if cd.strict_terrain_ready:
			var marks=0
			for flag in f.flags.get("1000",[]):
				if can_walk(city_id,flag.cell):marks+=1
			city.flags_reachable_from_spawn=marks
			if pt.get("id","")=="1744" and c.get("physical","")==city_id and not c.get("read_only",true) and city.source_npc.matches_independent_flag:
				city.visit_possible_without_reward=can_walk(city_id,Vector2i(int(pt.cell[0]),int(pt.cell[1])))
	var pairs=[]
	for key in ["11237-0","11238-0"]:
		var q=gate.proof.proof(key) if gate_tables else {"ok":false,"reason":"缺转场依赖原表"}
		var line={"key":key,"paired_source_tables":bool(q.ok),"source_data_ready":false,"not_live_player_test":true}
		if not q.ok:line.reason=q.reason;pairs.append(line);continue
		var origin=str(gate.maps.get(q.source_domain,""));var dest=str(gate.maps.get(q.dest_domain,""))
		line.target_key=q.destination_record;line.origin=origin;line.target=dest;line.origin_cell=coords(q.source_cell);line.target_cell=coords(q.dest_cell)
		if origin=="" or dest=="":line.reason="无唯一原图域物理映射";pairs.append(line);continue
		var a=get_terrain(origin);var b=get_terrain(dest)
		line.origin_strict_ready=a.strict_terrain_ready;line.target_strict_ready=b.strict_terrain_ready;line.origin_reason=a.reason;line.target_reason=b.reason
		line.origin_logical_aliases=gate.by_file.get(origin,[]);line.target_logical_aliases=gate.by_file.get(dest,[])
		line.origin_spawn_reaches_gate=can_walk(origin,q.source_cell);line.target_can_step_from_landing=Gates.valid_landing(terrain[dest].g,q.dest_cell)
		line.source_data_ready=line.origin_spawn_reaches_gate and line.target_can_step_from_landing
		pairs.append(line)
	print("MAP_READINESS ",JSON.stringify({"version":1,"city":city,"paired_gates":pairs,"physical_dmaps":maps.present_count,"logical_map_domains":maps.logical_count,"no_save_or_gameplay":true}))
	quit(0)
