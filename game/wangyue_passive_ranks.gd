extends "res://game/martial_ranks.gd"
## Original grades I–XII have independent rows; strict mode still stops IX.
## In X–XII the original client says star-scaled targets; the historical
## guide states three and also keeps star growth. Explicit local choices,
## never derive exact target count from MagicType area.
const PASSIVE_ID="500011"
const LAST=12
const STRICT_LAST=9
const CAPS=[60,100,150,210,300,420,600,850,1200,1300,1400,1500]
const POLICY="res://rules/wangyue_passive_ranks_policy.json"
const LOCAL_RANK="user://wangyue_passive_ranks.local.json"
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.wangyue-passive-ranks/1" or not p.get("pricing") is Array:return {}
	if FileAccess.file_exists(LOCAL_RANK):
		var f=FileAccess.open(LOCAL_RANK,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","pricing","target_mode"]:return {}
			p[k]=q[k]
	if not p.get("enabled") is bool or not p.get("pricing") is Array or p.pricing.size()!=2 or p.get("target_mode") not in ["strict","client_star","historical_base3"]:return {}
	for n in p.pricing:
		if not preload("res://game/school_training.gd").uint(n,50000):return {}
	return p
func load_policy()->void:
	price={};frozen=settings()
	if not frozen.is_empty() and frozen.enabled:price[PASSIVE_ID]=frozen.pricing.duplicate()
func unchanged(m)->bool:
	return not frozen.is_empty() and settings()==frozen and status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp and m.opening.unchanged(m)
func parse_passive(m)->void:
	levels={PASSIVE_ID:{}};limit={PASSIVE_ID:1};gap={PASSIVE_ID:""};status_path="";status_stamp=[];load_policy()
	if frozen.is_empty():gap[PASSIVE_ID]="本机开场进阶版本配置不符。";return
	if not m.rows.has(PASSIVE_ID):return
	var id=PASSIVE_ID;var ex=m.rows[id];var keys=[]
	for n in range(1,LAST+1):keys.append(id+"%02d"%n)
	var desc=m.sections(m.text(m.files[0]),[id])
	var t=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var raw={}
	for k in ["idType","uLevel","uArea","uTarget","dwCostMp","bHasHit","uHitCount","uAtkAction"]:
		if cols.count(k)!=1:return
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return
		var a=line.split("\t")
		if a.size()<=maxi(cols.find("idType"),cols.find("uLevel")):continue
		if a[cols.find("idType")]!=id:continue
		var r=a[cols.find("uLevel")]
		if not r.is_valid_int() or int(r) not in range(1,LAST+1):continue
		raw[r]=a if not raw.has(r) and a.size()==cols.size() else []
	var base=raw.get("1",[])
	if not desc.has(id) or base.size()!=cols.size():gap[id]="缺开场被动原一级来源";return
	# True status remains passive at each grade, verified across all columns.
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_path=path;status_stamp=m.stamp(path)
	var sf=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not sf or sf.get_length()>4*1024*1024:return
	var hdr=sf.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var status={}
	if hdr.count("dwSkillID")!=1 or hdr.count("strStatusDesc")!=1:return
	while sf.get_position()<sf.get_length():
		var line=sf.get_line()
		if line.length()>32768:return
		var a=line.split("\t")
		if a.size()<=hdr.find("dwSkillID"):continue
		var key=a[hdr.find("dwSkillID")]
		if key not in keys:continue
		status[key]=a if not status.has(key) and a.size()==hdr.size() else []
	var s0=status.get(id+"01",[])
	if s0.size()!=hdr.size() or s0[hdr.find("strStatusDesc")]!="被动技，进场阶段自动射击对方":gap[id]="缺实际原被动状态";return
	var re=RegEx.new();re.compile("^在战斗开始时向敌人发射数支箭矢，同时攻击多个敌人，每个敌人造成最多不超过([0-9]+)点的伤害，攻击个数随着原生宠星级的提升而提升。$")
	for tier in range(2,LAST+1):
		var key=id+"%02d"%tier;var nd=t.get(key,{});var r=raw.get(str(tier),[]);var actual=status.get(key,[])
		var text_=str(desc[id].get("Explain"+str(tier),""));var mat=re.search(text_)
		if mat==null or int(mat.get_string(1))!=CAPS[tier-1] or r.size()!=cols.size() or actual.size()!=hdr.size():gap[id]="第%d阶缺唯一真实说明、状态和法术行。"%tier;break
		var ok=nd.get("Level")==str(30+10*(tier-1)) and nd.get("ClanType")=="5" and nd.get("Page")==str(ex.page) and str(nd.get("Pos","")).is_valid_int() and int(nd.Pos)==ex.pos
		ok=ok and nd.get("Precondition0")=="50100101" and nd.get("Precondition1")==id+"%02d"%(tier-1)
		for k in ["Precondition2","Precondition3","Precondition4","Precondition5","Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if nd.get(k)!="0":ok=false
		var costs=[]
		for k in ["Money","EMoney","NeedExp"]:
			if not str(nd.get(k,"")).is_valid_int() or int(nd.get(k,-1))<0:ok=false;break
			costs.append(int(nd[k]))
		if not ok:gap[id]="第%d阶原学习门槛或额外字段未核实。"%tier;break
		for i in cols.size():
			var wanted=base[i]
			if cols[i]=="uLevel":wanted=str(tier)
			elif cols[i]=="uArea":wanted="10101" if tier<=3 else "10401" if tier<=6 else "10501"
			if r[i]!=wanted:ok=false;break
		for i in hdr.size():
			if hdr[i]!="dwSkillID" and actual[i]!=s0[i]:ok=false;break
		var source=provenance(cols,r)
		if not ok or source.is_empty() or not source.groups.is_empty() or not source.sounds.is_empty() or source.actions.get("uAtkAction")!="0" or source.actions.get("bHasHit")!="0":
			gap[id]="第%d阶原被动状态、视觉或服务器字段有未解释变化。"%tier;break
		if tier>STRICT_LAST and frozen.target_mode=="strict":
			gap[id]="官网X–XII写3目标且仍随星级增长，而5670仅说明星级，严格模式停止IX。选择client_star或historical_base3才可用。";break
		var n=ex.duplicate(true)
		n.merge({"rank":tier,"level":30+10*(tier-1),"cost":0,"description":text_+" 本机按原生宠已核星级、可配命中数，开战一次不占行动。","opening_cap":CAPS[tier-1],"opening_mode":frozen.target_mode if tier>STRICT_LAST else "client_star","source_costs":costs},true)
		if tier>STRICT_LAST:n.description+=" 历史3为单机解释最低初始数，继续按已配置的星级增量而非固定三；当前："+str(frozen.target_mode)
		levels[id][tier]=n;limit[id]=tier
	if limit[id]==LAST:gap[id]=""
