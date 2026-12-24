extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
## Shared finite reviewed NPC handoff or exact task-item waypoint exchange. The old 3551/3552 prototype stays disabled.
## A real host supplies normal map admission, actual F contact and a trusted writer.
## Never interprets the opaque server check as a script.
const Source=preload("res://quests/hunt3557/source.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
const SQ=preload("res://game/source_quest.gd")
const BASE="res://rules/quest_handoff.json"
const LOCAL="user://quest_handoff.local.json"
const KEY="native_handoff_v1"
const OWNER_KEY="native_handoff_owner_uid_v1"
var src=Source.new()
var facts={}
var gaps=[]
var policy={}
var plan={}
var checks={}
var root_path=""
var extra_path=""
var level_step=100
var _receipt_stamp=""
var _settings_stamps={}
var _contact={}
var _admitted:Dictionary={}
var _definition_path=BASE
var _policy_path=LOCAL
var runtime_mounted=false
var _receipt_only=false
func _err(m:String)->Dictionary:return {"ok":false,"message":m}
func _num(x,lo:int,hi:int)->bool:return (x is int or x is float) and is_finite(float(x)) and x==floor(x) and x>=lo and x<=hi
func _gap(s:String):if s not in gaps:gaps.append(s)
func _doc(path:String)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<1 or f.get_length()>65536:return {}
	var raw=f.get_buffer(f.get_length());f.close()
	var j=JSON.new()
	if j.parse(raw.get_string_from_utf8())!=OK or not j.data is Dictionary:return {}
	_settings_stamps[path]=src._hash_bytes(raw)
	return j.data
func _rules(id:String,definition:String,overlay:String)->bool:
	var b=_doc(definition)
	if b.get("schema")!="kx.source-handoff/1" or not b.get("plans") is Array or b.plans.size()>512 or not b.get("enabled") is bool or not _num(b.get("hero_xp_divisor"),1,100000):return false
	policy={"enabled":b.enabled,"hero_xp_divisor":int(b.hero_xp_divisor),"entry_policy":b.get("entry_policy","original"),"local_min_level":b.get("local_min_level",1),"owner_bound":b.get("owner_bound",false)}
	if policy.entry_policy not in ["original","local_entry"] or not _num(policy.local_min_level,1,300) or not policy.owner_bound is bool:return false
	for r in b.plans:
		if not r is Dictionary or not r.get("id") is String:return false
		if r.id!=id:continue
		if not plan.is_empty():return false
		plan=r.duplicate(true)
	if plan.is_empty():return false
	for k in plan:
		if k not in ["id","book","start","end","kind","objective","previous","item","item_name","supply","reviewed","content_sha","note","title","allow_same_domain","local_entry_predecessor","start_flag","start_nickname","end_flag","end_nickname","waypoint","result_item","result_name","use_action"]:return false
	for k in ["id","book","start","end","kind","objective","previous","item","item_name","supply","content_sha","note"]:
		if not plan.get(k) is String or plan[k].length()>8192:return false
	for k in ["allow_same_domain","local_entry_predecessor"]:
		if plan.has(k) and not plan[k] is bool:return false
	for k in ["title","start_flag","start_nickname","end_flag","end_nickname"]:
		if plan.has(k) and (not plan[k] is String or plan[k].is_empty() or plan[k].length()>120):return false
	if plan.has("start_flag")!=plan.has("start_nickname") or plan.has("end_flag")!=plan.has("end_nickname"):return false
	if not plan.get("reviewed") is bool or plan.book not in ["Questinfo.dat","QuestInfo2.dat"] or plan.kind not in ["dialogue","transfer","waypoint_swap"] or plan.supply not in ["none","npc_grant","unresolved"] or not plan.previous.is_valid_int() or int(plan.previous)<0:return false
	for k in ["waypoint","result_item","result_name","use_action"]:
		if plan.kind=="waypoint_swap":
			if not plan.get(k) is String or plan[k].is_empty() or plan[k].length()>160:return false
		elif plan.has(k):return false
	if overlay!="":
		if FileAccess.file_exists(overlay):
			var o=_doc(overlay)
			if o.is_empty() and not _settings_stamps.has(overlay):return false
			for k in o:
				if k=="enabled" and o[k] is bool:policy[k]=o[k]
				elif k=="hero_xp_divisor" and _num(o[k],1,100000):policy[k]=int(o[k])
				elif k=="entry_policy" and b.has(k) and o[k] in ["original","local_entry"]:policy[k]=o[k]
				elif k=="local_min_level" and b.has(k) and _num(o[k],1,300):policy[k]=int(o[k])
				else:return false # user cannot promote or edit source proof
		else:_settings_stamps[overlay]=""
	return true
func _item_is_quest(id:String,label:String,action:String="")->bool:
	var rel="ini/sdb_tsv/ItemType.tsv";var path=src._files.locate(rel)
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>128*1024*1024:return false
	var sha=FileAccess.get_sha256(path);var hdr=f.get_line().trim_prefix("\uFEFF").split("\t")
	var i=hdr.find("uID");var n=hdr.find("szName");var k=hdr.find("strTypeDesc")
	if i<0 or n<0 or k<0 or hdr.count("uID")!=1 or hdr.count("szName")!=1 or hdr.count("strTypeDesc")!=1:return false
	var required=maxi(i,maxi(n,k))
	var extra={}
	if action!="":
		for field in ["uPrice","uIDAction","uAmountLimit","ucUseRule"]:
			var index=hdr.find(field)
			if index<0 or hdr.count(field)!=1:return false
			extra[field]=index;required=maxi(required,index)
	var found=false
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return false
		if i==0 and not line.begins_with(id+"\t"):continue
		var c=line.split("\t")
		if c.size()<=i or c[i]!=id:continue
		if c.size()<=required:return false
		if found or c[n].strip_edges()!=label or c[k].strip_edges()!="任务物品":return false
		if action!="" and (c[extra.uPrice]!="0" or c[extra.uIDAction]!=action or c[extra.uAmountLimit]!="1" or c[extra.ucUseRule]!="0"):return false
		found=true
	f.close()
	return found and FileAccess.get_sha256(path)==sha and src._remember(rel,sha)
func _map(n:Dictionary,r,side:String,waypoint:bool=false)->Dictionary:
	var m=src._section("ini/GameMap.dat",n.map,8*1024*1024)
	var path=str(m.get("file","")).replace("\\","/").to_lower()
	var id=path.get_file().get_basename()
	var info={"npc":n,"physical":id,"path":path,"flag":false,"terrain":"missing","reachable":false,"normal_entry":false,"waypoint":waypoint}
	if path!="map/map/"+id+".dmap" or not r.valid_stem(id):
		_gap("原逻辑域 "+n.map+" 没有唯一物理图映射");return info
	info.normal_entry=_admitted.get(n.map,"")==id
	if not info.normal_entry and not _receipt_only:_gap("原域 "+n.map+" / "+id+" 尚无已验证的正式地图入口（游览模式不算）")
	if waypoint:info["marker_proof"]="exact_quest_objective" # not an NPC flag
	else:
		var flag=src._section("ini/MapFlagNPC.ini",n.id,8*1024*1024)
		var same_label=flag.get("tips")==n.name
		if plan.has(side+"_flag"):
			var alias=src._section("ini/NpcID.dat",n.id,8*1024*1024)
			same_label=flag.get("tips")==plan[side+"_flag"] and alias.get("nickname")==plan[side+"_nickname"]
		info.flag=flag.get("mapid")==n.map and same_label and str(flag.get("pos","")).replace(" ","")=="%d,%d"%[n.cell[0],n.cell[1]]
		if not info.flag:_gap("原NPC "+n.id+" "+n.name+" 旗标缺失或身份/位置不符")
	var physical=src._files.locate(path)
	if physical=="":_gap("缺原物理地图 "+path);return info
	var map_file=FileAccess.open(physical,FileAccess.READ)
	if not map_file or map_file.get_length()<1 or map_file.get_length()>256*1024*1024:_gap("原地图源不可读或超限");return info
	map_file.close()
	if not src._remember(path,FileAccess.get_sha256(physical)):_gap("原地图文件不能取得签名");return info
	if _receipt_only:
		info.terrain="source_identity_only_for_existing_receipt";return info
	if not checks.has(id):
		var audit=Terrain.new();audit.begin(r,id)
		while audit.phase=="checking":audit.step(256,100000)
		checks[id]=audit
	var t=checks[id];info.terrain=t.phase
	if t.phase!="ready":_gap(id+" 原图层未通过实际解码："+t.why);return info
	info.reachable=not Travel.path(t.raw,t.start,Vector2i(int(n.cell[0]),int(n.cell[1]))).is_empty()
	if not info.reachable:_gap("从真实探测出生无法核到原目标格："+n.name)
	return info
func load_local(path:String,extra:String,id:String,admitted:Dictionary,xp_step:int=100,definition:String=BASE,overlay:String=LOCAL,receipt_only:bool=false)->bool:
	facts.clear();gaps.clear();policy.clear();plan.clear();checks.clear();_settings_stamps.clear();_contact.clear();_receipt_stamp="";_admitted=admitted.duplicate(true)
	root_path=path;extra_path=extra;level_step=xp_step;_definition_path=definition;_policy_path=overlay;_receipt_only=receipt_only
	src=Source.new();src.contract={"id":id,"legacy":false};src.root=path;src._files.open(path)
	src._codec.root_path=path;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not _num(level_step,1,1000000) or not _rules(id,definition,overlay):_gap("有限交接定义或本机规则无效");return false
	if not policy.enabled and not _receipt_only:_gap("默认关闭：尚未允许本机交接")
	if not plan.reviewed:_gap("来源与实际玩法未审核放行")
	if plan.supply=="unresolved":_gap("原任务道具取得方式尚无唯一证据")
	var primary=plan.book;var q=src._section("ini/"+primary,"quest_id:"+id,8*1024*1024)
	for field in SQ.FIELDS:
		if str(q.get(field,"")).is_empty():_gap("原任务缺字段 "+field);return false
	if not src.unique_in_other(id,primary):_gap(src.error);return false
	for k in q:
		if k not in ["type","name","canaccept","lv_min","lv_max","rank","auto","first","prequest","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"] and not (k=="useitem" and plan.kind=="waypoint_swap"):_gap("未知附加条件 "+k);return false
	if q.get("type")!="31" or q.get("canaccept")!="0" or q.get("auto")!="2" or q.get("first")!="1" or q.get("rank")!="1" or q.get("sex")!="0" or q.get("map")!="0" or q.intentamount!="1" or q.prequest!=plan.previous or q.beginnpcid!=plan.start or q.finishnpcid!=plan.end or q.intention0!=plan.objective or not q.lv_min.is_valid_int() or not q.lv_max.is_valid_int() or int(q.lv_min)<1 or int(q.lv_max)<int(q.lv_min):_gap("原类型、身份、等级、目标或前置与有限模板不符");return false
	var sq=SQ.new();var a=sq._endpoint(q.beginnpcid);var b=sq._endpoint(q.finishnpcid)
	if a.is_empty() or b.is_empty() or int(a.id)<=0 or int(b.id)<=0 or int(a.map)<=0 or int(b.map)<=0 or (a.map==b.map and not plan.get("allow_same_domain",false)):_gap("原端点无效或此契约没有同图放行");return false
	var target=q.finishnpcid.trim_prefix("[").trim_suffix("]");var point:Dictionary={}
	if plan.kind=="transfer":
		if not plan.item.is_valid_int() or int(plan.item)<1 or plan.item_name.is_empty() or q.intention0!="将%s带给[npc %s][chk_item 1 %s 1]"%[plan.item_name,target,plan.item]:_gap("不是唯一原任务物品的单次交付形状");return false
		if not _item_is_quest(plan.item,plan.item_name):_gap("原任务物品号、名称/类型不唯一或缺失")
		if plan.supply!="npc_grant":_gap("当前只支持已证明由起点NPC交出的单一任务物品")
	elif plan.kind=="waypoint_swap":
		var rx=RegEx.new();rx.compile("^\\[map ([^ \\[\\]]+) ([0-9]{1,9}) ([0-9]{1,4}) ([0-9]{1,4})\\]$")
		var m=rx.search(plan.waypoint)
		if m==null or int(m.get_string(2))<1 or int(m.get_string(3))>8191 or int(m.get_string(4))>8191:_gap("原使用坐标不合法");return false
		point={"name":m.get_string(1),"id":"","map":m.get_string(2),"cell":[int(m.get_string(3)),int(m.get_string(4))]}
		if not plan.item.is_valid_int() or int(plan.item)<1 or plan.item_name.is_empty() or not plan.result_item.is_valid_int() or int(plan.result_item)<1 or plan.result_item==plan.item or not plan.use_action.is_valid_int() or int(plan.use_action)<1 or q.get("useitem")!=plan.item or plan.supply!="npc_grant" or q.intention0!="前往%s使用%s，获得%s[chk_item 1 %s 1]"%[plan.waypoint,plan.item_name,plan.result_name,plan.result_item]:_gap("不是已审核的原单物件使用交换形状");return false
		if not _item_is_quest(plan.item,plan.item_name,plan.use_action) or not _item_is_quest(plan.result_item,plan.result_name,"0"):_gap("输入/产出原任务物品的动作、单份和零价源条件不符")
	else:
		if plan.item!="" or plan.item_name!="" or plan.supply!="none" or q.intention0!="与[npc %s]对话[chk_quest 4979 0 1 1]"%target:_gap("不是单一已知字面交谈条件");return false
	if plan.content_sha!=q.content.sha256_text():_gap("原正文没有匹配已审核的取得方式证据")
	var prize=src._prize(q.prize)
	if prize.is_empty():_gap("原人物/元婴奖不能严格分离");return false
	var r=Reader.new();r.open(path,extra)
	var from=_map(a,r,"start");var to=_map(b,r,"end")
	if a.map!=b.map and from.physical!="" and from.physical==to.physical:_gap("两个逻辑域共用实体图的真实转场尚未核验，不作为跨图交付")
	facts={"id":id,"row":q,"start":from,"end":to,"item":plan.item,"name":q.name,"original_hero":prize[0],"original_yuan":prize[1],"award":floori(float(prize[0])/int(policy.hero_xp_divisor)),"previous":plan.previous,"supply":plan.supply}
	if not point.is_empty():
		facts.waypoint=_map(point,r,"waypoint",true);facts.result_item=plan.result_item
		for n in [from,to]:
			if n.npc.map!=point.map and n.physical==facts.waypoint.physical:_gap("交换所在共图逻辑域缺正式原转场")
	src.data={"identity":id}
	if not src.is_current():_gap("原数据文件在核对期间变化")
	var stamp=[id,q.beginnpcid,q.finishnpcid,q.intention0,q.content,q.prequest,q.lv_min,q.lv_max,q.prize,plan.item,plan.supply,from.path,to.path,src.fingerprints.get(from.path,""),src.fingerprints.get(to.path,"")]
	# M65 signatures remain byte-identical; only new waypoint receipts include the extra evidence.
	if not point.is_empty():stamp.append_array([plan.kind,q.useitem,plan.waypoint,plan.result_item,plan.result_name,plan.use_action,facts.waypoint.path,src.fingerprints.get(facts.waypoint.path,"")])
	_receipt_stamp=JSON.stringify(stamp).sha256_text()
	return gaps.is_empty()
func readiness()->Dictionary:return {"ok":not _receipt_only and not facts.is_empty() and gaps.is_empty(),"gaps":gaps.duplicate(),"facts":facts.duplicate(true),"runtime_mounted":runtime_mounted and not _receipt_only,"receipt_identity_ready":_receipt_only and not facts.is_empty() and gaps.is_empty()}
func _hex_uid(s)->bool:
	if not s is String or s.length()!=64:return false
	for c in s:
		if c not in "0123456789abcdef":return false
	return true
func _owner_marker(p:Dictionary)->Dictionary:
	if not p.has(OWNER_KEY):return {}
	var m=p[OWNER_KEY];var owner=Yuan.owner(p)
	return m if m is Dictionary and m.size()==3 and m.get("v")==1 and _hex_uid(m.get("uid")) and not owner.is_empty() and Yuan.owner_matches(m.get("owner"),owner) else {}
func finished_phase()->int:return 3 if plan.get("kind")=="waypoint_swap" else 2
func paid_predecessor(p:Dictionary,check_current:bool=true)->bool:
	# This object has NO runtime admission, only a source-identity proof of a
	# previously paid, owner-bound receipt in the caller's current slot.
	if not readiness().receipt_identity_ready or not policy.owner_bound or Role.opening_mode(p)!="adventure":return false
	var a=_phase(p)
	if a.is_empty() or a.phase!=finished_phase():return false
	if not check_current:return true
	if not src.is_current():return false
	for path in _settings_stamps:
		var sig=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		if sig!=_settings_stamps[path]:return false
	return true
func fresh()->bool:
	if not readiness().ok or not src.is_current():return false
	for path in _settings_stamps:
		var stamp=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
		if stamp!=_settings_stamps[path]:return false
	for terrain in checks.values():
		if not terrain.unchanged():return false
	return true
func _phase(p:Dictionary)->Dictionary:
	var all=p.get(KEY,{})
	if not all is Dictionary or all.size()>512:return {}
	var marker=_owner_marker(p) if policy.owner_bound else {}
	if policy.owner_bound and p.has(OWNER_KEY) and marker.is_empty():return {}
	if not all.has(plan.id):
		var out={"v":1,"id":plan.id,"phase":0,"bag":{},"xp":0,"stamp":_receipt_stamp}
		if policy.owner_bound:out.owner=Yuan.owner(p)
		return out
	var s=all[plan.id]
	if not s is Dictionary or s.get("v")!=1 or s.get("id")!=plan.id or s.get("stamp")!=_receipt_stamp or not _num(s.get("phase"),1,finished_phase()) or not s.get("bag") is Dictionary or not _num(s.get("xp"),0,99999999) or (int(s.phase)<finished_phase() and s.xp!=0):return {}
	# JSON reads integer quantities as exact whole floats. Validate by value;
	# never require a representation-specific Dictionary equality.
	if policy.owner_bound:
		if s.size()!=(8 if s.has("owner_uid") else 7) or Yuan.owner(p).is_empty() or not Yuan.owner_matches(s.get("owner"),Yuan.owner(p)):return {}
		# M65 completed/active owner-signed receipts remain valid. Never invent a
		# historical UID for an existing receipt. New actions always use the ledger UID.
		if plan.kind=="waypoint_swap" and not s.has("owner_uid"):return {}
		if s.has("owner_uid") and (marker.is_empty() or s.owner_uid!=marker.uid):return {}
	if plan.kind in ["transfer","waypoint_swap"] and int(s.phase)==1:
		if s.bag.size()!=1 or not _num(s.bag.get(plan.item),1,1):return {}
	elif plan.kind=="waypoint_swap" and int(s.phase)==2:
		if s.bag.size()!=1 or not _num(s.bag.get(plan.result_item),1,1):return {}
	elif not s.bag.is_empty():return {}
	return s
func status(p:Dictionary,previous:Callable)->Dictionary:
	if not readiness().ok:return _err("交接未开放："+ "；".join(gaps))
	if policy.owner_bound and (Role.opening_mode(p)!="adventure" or Yuan.owner(p).is_empty()):return _err("只供本人正式创建的冒险角色办理。")
	var s=_phase(p)
	if s.is_empty() or not _num(p.get("level"),1,9999999) or not _num(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_step)-1):return _err("原签名或本机角色收据无效。")
	var swap_step=plan.kind=="waypoint_swap" and s.phase==1
	var st={"ok":true,"phase":int(s.phase),"done":s.phase==finished_phase(),"target":facts.start if s.phase==0 else (facts.waypoint if swap_step else facts.end),"bag":s.bag.duplicate(true),"step_kind":"done" if s.phase==finished_phase() else ("accept" if s.phase==0 else ("use" if swap_step else "deliver"))}
	if s.phase<finished_phase():
		var min_level=int(facts.row.lv_min) if policy.entry_policy=="original" else int(policy.local_min_level)
		if int(p.level)<min_level or int(p.level)>int(facts.row.lv_max):st.blocked="未达到当前配置的任务等级。"
		elif plan.previous!="0" and not (policy.entry_policy=="local_entry" and plan.get("local_entry_predecessor",false)) and (not previous.is_valid() or previous.call(plan.previous)!=true):st.blocked="尚无前置任务的真实结算收据。"
	return st
func _map_matches(w:Dictionary,target:Dictionary)->bool:
	var n=target.npc;var logical=str(w.get("known_travel_domain",""))
	# A blank arrival domain is allowed only when this trusted host admits
	# exactly one logical domain for the physical map.
	var domain_ok=logical==n.map or (logical=="" and _admitted.values().count(target.physical)==1)
	return w.get("external",false) and not w.get("tour",false) and not w.get("engaged",false) and w.get("source","")==root_path and str(w.get("supplement_root","")).replace("\\","/").trim_suffix("/")==extra_path.replace("\\","/").trim_suffix("/") and w.get("map","")==target.physical and domain_ok
func _here(world,target:Dictionary)->bool:
	if not is_instance_valid(world) or not world.has_method("can_talk_source_quest"):return false
	var waypoint:bool=target.get("waypoint",false)
	if not waypoint and not world.can_talk_source_quest():return false
	var w:Dictionary=world.state();var n=target.npc;var c=w.get("cell",[])
	return _map_matches(w,target) and world._loaded_dmap==src.fingerprints.get(target.path,"") and w.get("steps_left",-1)==0 and w.get("poi_domain","")==n.map and w.get("poi_npc_id","")==n.id and w.get("poi_cell",[])==n.cell and c is Array and c.size()==2 and _num(c[0],0,8191) and _num(c[1],0,8191) and maxi(absi(int(c[0])-n.cell[0]),absi(int(c[1])-n.cell[1]))<=(0 if waypoint else 1)
func route(p:Dictionary,world,previous:Callable)->bool:
	var s=status(p,previous)
	if not s.get("ok",false) or s.done or s.has("blocked") or not fresh() or not is_instance_valid(world):return false
	var w=world.state();var target=s.target;var n=target.npc
	_contact.clear()
	# Caller must separately use the verified normal travel entry. No teleport here.
	if not _map_matches(w,target) or world._loaded_dmap!=src.fingerprints.get(target.path,""):return false
	var cell=Vector2i(int(n.cell[0]),int(n.cell[1]))
	if s.step_kind=="use":
		if not world.is_reachable_cell(cell) or not world.move_to_cell(cell):return false
		world._apply_poi(n.map,cell,n.name+" · 任务物品","");return true
	return world.navigate_source_quest(n.map,n.id,cell)
func contact(p:Dictionary,world,logical:String,npc:String,cell:Vector2i,previous:Callable)->bool:
	# Wire from the actual world.source_quest_requested event, not a list selection.
	_contact.clear();var s=status(p,previous)
	if not s.get("ok",false) or s.done or s.has("blocked") or s.step_kind=="use" or not fresh() or not _here(world,s.target):return false
	var n=s.target.npc
	if logical!=n.map or npc!=n.id or [cell.x,cell.y]!=n.cell:return false
	_contact={"phase":s.phase,"world":world.get_instance_id()}
	return true
func confirm(p:Dictionary,world,expected:int,previous:Callable,writer:Callable)->Dictionary:
	var s=status(p,previous)
	if not s.get("ok",false):return s
	if s.done or s.has("blocked") or s.step_kind=="use" or s.phase!=expected or _contact.get("phase",-1)!=expected or not _here(world,s.target) or _contact.get("world",0)!=world.get_instance_id() or not writer.is_valid() or not fresh():return _err("须实际前往正确原NPC、完成前置且当面F确认。")
	return _advance(p,expected,writer)
func use_at_point(p:Dictionary,world,previous:Callable,writer:Callable)->Dictionary:
	var s=status(p,previous)
	if not s.get("ok",false):return s
	if s.done or s.has("blocked") or s.step_kind!="use" or not _here(world,s.target) or not writer.is_valid() or not fresh():return _err("须携带原任务袋中唯一空物件，在当前原域准确目标格停止后使用。")
	return _advance(p,s.phase,writer)
func _advance(p:Dictionary,expected:int,writer:Callable)->Dictionary:
	var candidate=p.duplicate(true);var a=_phase(candidate).duplicate(true);a.phase=expected+1
	if policy.owner_bound:
		var ledger=_owner_marker(candidate)
		if ledger.is_empty():
			if candidate.has(OWNER_KEY):return _err("本机任务账角色UID异常，旧收据保留。")
			ledger={"v":1,"owner":Yuan.owner(candidate),"uid":Crypto.new().generate_random_bytes(32).hex_encode()}
			if not _hex_uid(ledger.uid):return _err("无法建立本机任务账唯一UID。")
			candidate[OWNER_KEY]=ledger
		a.owner_uid=ledger.uid
	var award=int(facts.award) if a.phase==finished_phase() else 0
	a.bag={}
	if expected==0 and plan.kind in ["transfer","waypoint_swap"]:a.bag={plan.item:1}
	elif expected==1 and plan.kind=="waypoint_swap":a.bag={plan.result_item:1}
	a.xp=award
	if candidate.has(XPProgress.KEY):
		var acc=XPProgress.apply_hero(candidate,award,level_step,250)
		if not acc.ok:return _err(acc.message)
		award=acc.accepted;a.xp=award
	else:
		var total=int(candidate.xp)+award;candidate.level=int(candidate.level)+floori(float(total)/level_step);candidate.xp=total%level_step
	if candidate.level>9999999:return _err("角色等级越界。")
	if not candidate.has(KEY):candidate[KEY]={}
	candidate[KEY][plan.id]=a
	var result=writer.call(candidate)
	if not result is Dictionary or result.get("ok")!=true:return _err("写档失败；原材料与经验保留不动。")
	p.assign(candidate);_contact.clear()
	return {"ok":true,"phase":a.phase,"xp":award}
