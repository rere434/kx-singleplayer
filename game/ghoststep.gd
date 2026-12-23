extends "res://game/trio_branch_lessons.gd"
## Permanent learned map-only passive. Never admitted to the battle skill map.
const Role=preload("res://game/role_creation.gd")
const ID="600002"
const FACT={"name":"鬼影步","level":70,"mp":0,"page":1,"pos":1,"pre":"600007","t":"world_passive","targets":0,"percent":50,"uTarget":"1","using":"2","hits":"1","interval":"0","tokens":["被动技能","罗刹独门身法","移动速度增加50%"],"description":"原一级永久被动：本门本人在地图上步行速度+50%，无需施法、无持续计时；不提高斗法敏捷。"}
const CONFIG="res://rules/ghoststep_policy.json"
const LOCAL="user://ghoststep.local.json"
var admitted_policy={}
static func settings()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not b is Dictionary or b.get("schema")!="kx.ghoststep/1" or b.size()!=4:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var p=JSON.parse_string(f.get_as_text())
		if not p is Dictionary:return {}
		for k in p:
			if k not in ["enabled","silver","map_speed_pct"]:return {}
		b.merge(p,true)
	if not b.get("enabled") is bool or not Role._exact_int(b.get("silver"),0,1000000) or not Role._exact_int(b.get("map_speed_pct"),0,100):return {}
	b.silver=int(b.silver);b.map_speed_pct=int(b.map_speed_pct)
	return b
func load_ghoststep(m)->Dictionary:
	error="";status_files=[];status_stamps=[];admitted_policy={}
	if m.sid!=6:return {}
	var p=settings()
	if p.is_empty():return fail("鬼影步参数无效；不会自动改回默认。")
	if not m.rows.has(FACT.pre):return fail("原百影I课程来源尚未核对。")
	var r=load_entry(m,ID,FACT,{"fees":{ID:p.silver}})
	if r.is_empty():return {}
	if r.source_fx!=["NULL","NULL"] or r.source_audio!=["NULL","NULL"] or r.source_costs[0]!=500 or r.source_costs[1]!=0 or r.source_costs[2]!=0:return fail("原技能额外消耗/演出或学费字段不同。")
	var f=FileAccess.open(m.files[2],FileAccess.READ);if not f:return fail("原法术表不可读。")
	var hdr=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for k in ["idType","uLevel","uObjType","uObjData","strNameEffect","strEffectInFighter","strIntoneEffect","strHitEffect"]:
		if hdr.count(k)!=1:return fail("缺原移动百分数字段或原事件列。")
	var count=0
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>32768:return fail("原行过长。")
		if l.get_slice("\t",0)!=ID:continue
		var a=l.split("\t")
		if a.size()!=hdr.size() or a[hdr.find("uLevel")]!="1" or a[hdr.find("uObjType")]!="0" or a[hdr.find("uObjData")]!="50":return fail("原鬼影步非唯一一级50%数据。")
		for k in ["strNameEffect","strEffectInFighter","strIntoneEffect","strHitEffect"]:
			if a[hdr.find(k)]!="NULL":return fail("原被动演出来源不同，不猜持续状态。")
		count+=1
	f.close()
	if count!=1:return fail("原鬼影步一级重复或缺失。")
	# The actual source has no skill-status row for this passive. Refuse a
	# changed incarnation instead of turning a different raw effect into walking.
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var sf=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not sf or sf.get_length()>4*1024*1024:return fail("原状态表不可核对。")
	var sh=sf.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if sh.count("dwSkillID")!=1:return fail("原状态编号字段不同。")
	while sf.get_position()<sf.get_length():
		var l=sf.get_line()
		if l.length()>32768:return fail("原状态行过长。")
		var a=l.split("\t")
		var k=sh.find("dwSkillID")
		if a.size()>k and a[k].begins_with(ID):return fail("当前版本存在另一鬼影步状态，未擅自套永久被动。")
	sf.close();status_files.append(path);status_stamps.append(m.stamp(path))
	# The original icon is a skill-source asset, not evidence of a timed HUD buff.
	var icon_path=m.db._safe_file(["ani","Magic.Ani"])
	var ani=m.sections(m.text(icon_path),[ID])
	if not ani.has(ID) or ani[ID].get("FrameAmount")!="3" or str(ani[ID].get("Frame0","")).to_lower()!="data/magic/600002.dds" or str(ani[ID].get("Frame1","")).to_lower()!="data/magic/600002grey.dds" or str(ani[ID].get("Frame2","")).to_lower()!="data/magic/600002max.dds":return fail("原鬼影步三态图标映射不同。")
	status_files.append(icon_path);status_stamps.append(m.stamp(icon_path))
	r.erase("route_proof");r.passive=true;r.world_passive=true;r.source_map_pct=50;r.map_pct=p.map_speed_pct if p.enabled else 0
	r.description=FACT.description+"\n本机实际步行 +%d%%；正式本人走路／寻路适用，跳跃及斗法不变。"%r.map_pct
	admitted_policy=p.duplicate(true)
	return r
func unchanged(m)->bool:return not admitted_policy.is_empty() and settings()==admitted_policy and super.unchanged(m)
static func active_pct(p:Dictionary,m,avatar:String)->int:
	var role=Role.get_role(p)
	if role.is_empty() or Role.opening_mode(p)!="adventure" or role.school_id!=6 or role.get("avatar","")!=avatar or m==null or m.sid!=6:return 0
	var row=m.current_row(p,ID)
	return int(row.map_pct) if row.get("world_passive",false) and row.get("source_map_pct")==50 and Role._exact_int(row.get("map_pct"),0,100) else 0
