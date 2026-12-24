extends SceneTree
## Read-only source and optional chosen genuine player slot report. Prints
## ONLY the private JSON receipt; never creates tasks/rewards or mutates source.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const Disk=preload("res://app/persistence.gd")
const Native=preload("res://world/native_gate.gd")
func _initialize():call_deferred("run")
func fail(s:String):print("BULK_NATIVE_QUEST_REPORT ",JSON.stringify({"ok":false,"reason":s,"writes":0}));quit(2)
func key(n:Dictionary)->String:return "%s/%s/%s/%s"%[n.physical,n.domain,n.id,str(n.cell)]
func run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):fail("用 --asset-root=原资源根 [--supplement=补图] [--slot=选定slot-01.json]。");return
		args[a.get_slice("=",0)]=a.substr(a.find("=")+1)
	var root_=str(args.get("--asset-root",""));var extra=str(args.get("--supplement",""))
	if root_=="":fail("必须明确给实际原根。");return
	var c=C.new();if not c.prepare(root_,extra):fail(c.why);return
	var m=K.new();m.setup(c,100)
	var slot= str(args.get("--slot",""));var profile={};var saved_world={};var before=""
	if slot!="":
		var name_=RegEx.new();name_.compile("^slot-0[1-6]\\.json$")
		var dir=DirAccess.open(slot.get_base_dir())
		if not slot.is_absolute_path() or name_.search(slot.get_file())==null or dir==null or dir.is_link(slot.get_file()) or DirAccess.dir_exists_absolute(slot+".writing"):fail("须给本人一个选定正常档，不能扫描或读取写入中的档。");return
		var r=Disk.read_json(slot)
		if not r.ok:fail("选定档读取失败。");return
		before=r.sha256;var unpack=Disk.unpack_slot(r.value)
		profile=unpack.get("profile",{});saved_world=r.value.get("world",{})
		if profile.is_empty():fail("选定槽不是有效人物。");return
	var points={};var needs={};var ready_ids={};var roots=[];var type_counts={}
	for id in c.rows:
		var r=c.rows[id]
		if not r.blocked.is_empty():continue
		ready_ids[id]=r
		var k=r.type+"/"+r.kind
		type_counts[k]=int(type_counts.get(k,0))+1
		if r.previous=="0":roots.append(id)
		for n in [r.start,r.end]+r.get("reviewed",{}).get("goals",[]):
			var p=key(n)
			if not needs.has(n.physical):needs[n.physical]={}
			needs[n.physical][p]=n
	# Decode each original map only once per full report, all precise NPC
	# coordinates on that map. Keep small receipts, never all map images.
	for stem in needs:
		var q=m.map_proof(stem)
		for p in needs[stem]:
			points[p]=m.check_point(needs[stem][p]) if q.ok else q
	# Count source-only path connectivity; no synthetic predecessor.
	var connected={}
	for id in roots:connected[id]=true
	while true:
		var change=false
		for id in ready_ids:
			if connected.has(id) or not connected.has(ready_ids[id].previous):continue
			connected[id]=true;change=true
		if not change:break
	var tasks=[];var status_counts={};var terrain_count=0;var player_count=0
	for id in c.rows:
		var r=c.rows[id];var t={"id":id,"type":r.type,"name":r.name,"kind":r.kind,"previous":r.previous,"range":[r.lv_min,r.lv_max],"original_reward":r.reward,"source_stamp":r.stamp,"source_blockers":r.blocked}
		if r.blocked.is_empty():
			var a=points[key(r.start)];var b=points[key(r.end)]
			t["start"]=a;t["end"]=b
			var actions=[]
			for n in r.get("reviewed",{}).get("goals",[]):actions.append(points[key(n)])
			t["actions"]=actions
			if r.has("reviewed"):t["reviewed"]=r.reviewed
			var state="terrain_missing_or_unverified"
			if a.ok and b.ok and actions.all(func(z):return z.ok):
				terrain_count+=1;state="terrain_and_points_only"
				if slot!="":
					var q=m.status(profile,id,false)
					if not q.ok:state="player_invalid";t["player_reason"]=q.message
					elif q.phase==2:state="already_completed"
					elif q.blocked!="":state="player_or_predecessor_locked";t["player_reason"]=q.blocked
					else:
						player_count+=1;state="player_and_points_ready_not_contacted"
						var n=q.target;var exact= saved_world.get("map")==n.physical and Native.allows_domain(str(saved_world.get("logical_arrival","")),n.domain,c.by_map[n.physical])
						t["actual_domain_route"]="saved_domain_matches_not_live_contact" if exact else ("ordinary_unique_map_possible_runtime_gate_required" if c.by_map[n.physical].size()==1 else "shared_map_requires_actual_authenticated_arrival")
			t["status"]=state
			t["from_source_roots_only"]=connected.has(id)
		else:t["status"]="owned_legacy" if c.reserved.has(id) else "source_or_local_policy_locked"
		status_counts[t.status]=int(status_counts.get(t.status,0))+1
		tasks.append(t)
	var link=preload("res://quests/local_routes/cemetery_story_link.gd").new();link.prepare(root_,extra,true)
	var dragon=preload("res://quests/local_routes/dragon_gate_story_link.gd").new();dragon.prepare(root_,extra,true)
	if not c.current() or (slot!="" and FileAccess.get_sha256(slot)!=before):fail("原来源或选定人物在只读核验期间改变；回执作废。");return
	print("BULK_NATIVE_QUEST_REPORT ",JSON.stringify({"ok":true,"catalog":c.summary,"policy":c.policy,"by_type_kind":type_counts,"source_roots":roots,"source_root_chain_count":connected.size(),"maps_checked":needs.size(),"terrain_and_points":terrain_count,"player_and_points":player_count,"status_counts":status_counts,"slot_read_only":slot!="","source_fingerprints":c.src.fingerprints,"cemetery_story_link":link.summary(),"dragon_gate_story_link":dragon.summary(),"tasks":tasks,"writes":0,"caution":"就绪只证明当前原源、地形与脚格/前置；不等于本人实际接取、真实原服务端、地图落点来历或已完成."}))
	quit()
