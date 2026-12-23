extends "res://game/trio_branch_lessons.gd"
## Actually learned Penglai attack and ordinary reward passive. No invented
## officer appointment. Source target mismatch is explicit local policy.
const FLAME="200640"
const XP="200082"
const LESSONS=[FLAME,XP]
const FACT={
	FLAME:{"name":"星焰焚魔","level":3,"mp":1,"page":2,"pos":6,"pre":"200022","t":"enemy","targets":2,"percent":45,"uTarget":"1","hits":"1","interval":"0","tokens":["攻击2个地面敌人","45%","野鬼系幻兽或婴儿造成额外5%的伤害"],"description":"默认按官网与本机明文，两名地面敌人各受普通伤害45%；原表uTarget1单体可配置。真实已核野鬼族谱目标额外5%，未核类型无加成；真正标记空中单位不合法。"},
	XP:{"name":"灵兽心诀","level":34,"mp":0,"page":2,"pos":5,"pre":FLAME,"t":"passive","targets":0,"percent":2,"uTarget":"8","using":"1","hits":"1","interval":"1500","tokens":["被动技能","额外获得2%经验","回春将军10星","20星","40星"],"description":"被动：真正普通胜利后人物经验池增加2%，依原有保育员/元婴规则继续分配。本机未实现回春将军，原武官额外收益不发；不能主动施法。"}
}
const CONFIG="res://rules/penglai_offense_policy.json"
const LOCAL="user://penglai_offense.local.json"
const REVIEW="res://rules/reviewed_ghost_species.json"
var ghost_file=""
var ghost_stamp=[]
var ghost_reviewed={}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=6 or p.get("schema")!="kx.penglai-offense/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for key in q:
			if key=="fees" and q.fees is Dictionary:
				for id in q.fees:
					if id not in LESSONS:return {}
					p.fees[id]=q.fees[id]
			elif key in ["enabled","target_mode","ghost_bonus_mode","reward_rounding"]:p[key]=q[key]
			else:return {}
	if not p.get("enabled") is bool or p.get("target_mode") not in ["text_two","table_one"] or p.get("ghost_bonus_mode") not in ["relative","points"] or p.get("reward_rounding") not in ["nearest","floor","ceil"] or p.fees.size()!=2:return {}
	for id in LESSONS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_ghosts(m):
	ghost_reviewed={};ghost_file="";ghost_stamp=[]
	var version_path=m.db._safe_file(["version.dat"])
	if version_path=="" or FileAccess.get_file_as_string(version_path).strip_edges()!="5670":return
	var list_=JSON.parse_string(FileAccess.get_file_as_string(REVIEW))
	if not list_ is Dictionary or list_.get("schema")!="kx.reviewed-ghost-facts/1" or list_.get("client")!="5670" or not list_.get("rows") is Dictionary:return
	var path=m.db._safe_file(["ini","EudemonType.ini"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>8*1024*1024:return
	var data=f.get_buffer(f.get_length());var seen={};var offset=0
	while offset<data.size():
		var end=data.find(10,offset);if end<0:end=data.size()
		var raw=data.slice(offset,end);offset=end+1
		if raw.size()>65536:return
		var sep=raw.find(9)
		if sep<1 or sep>12:continue
		var id=raw.slice(0,sep).get_string_from_ascii()
		if not list_.rows.has(id):continue
		if seen.has(id):ghost_reviewed.erase(id);continue
		seen[id]=true;var rec=list_.rows[id]
		if not rec is Dictionary or not id.begins_with("3"):continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		if ctx.finish().hex_encode()!=str(rec.get("row_sha256","")):continue
		# Only the reviewed exact nonplaceholder row, not an ID prefix on
		# its own, a same-name placeholder or an inferred official PID.
		ghost_reviewed[id]=str(rec.look)
	ghost_file=path;ghost_stamp=m.stamp(path)
func current_ghosts(m)->Dictionary:
	return ghost_reviewed.duplicate() if ghost_file!="" and m.stamp(ghost_file)==ghost_stamp else {}
func load_offense(m)->Array:
	error="";status_files=[];status_stamps=[]
	var p=settings()
	if p.is_empty() or not p.enabled:fail("蓬莱攻击/经验本机规则关闭或无效。");return []
	if not m.rows.has("200022"):fail("缺先天愈伤术原前置。");return []
	var rows_=[];var r=load_entry(m,FLAME,FACT[FLAME],p)
	if r.is_empty():return []
	load_ghosts(m);r.targets=2 if p.target_mode=="text_two" else 1;r.ghost_bonus_mode=p.ghost_bonus_mode
	r.ghost_reviewed=current_ghosts(m);r.description+=" 当前%d个目标、%d个已复核野鬼类型；默认地面是现有单机站位，空中资料未知。"%[r.targets,r.ghost_reviewed.size()]
	rows_.append(r)
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺经验被动原状态表；攻击保留。");return rows_
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var want={"dwSkillID":"20008201","strStatusName":"灵兽心诀","dwTurnAmount":"0","eIsGoodStatus":"1"}
	for key in want:
		if cols.count(key)!=1:fail("经验状态表字段不符；攻击保留。");return rows_
	if cols.count("strStatusDesc")!=1:fail("经验被动缺明文；攻击保留。");return rows_
	var n=0
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("经验状态表行异常。");return rows_
		var a=line.split("\t")
		if a.size()<=cols.find("dwSkillID") or a[cols.find("dwSkillID")]!="20008201":continue
		n+=1
		if a.size()!=cols.size():fail("经验状态表记录不齐。");return rows_
		for k in want:
			if a[cols.find(k)]!=want[k]:fail("经验被动状态不符。");return rows_
		var desc=a[cols.find("strStatusDesc")]
		if not "额外获得2%经验" in desc or not "出征幻兽10星" in desc:fail("经验状态说明变更，不推测武官。");return rows_
	if n!=1:fail("经验状态记录不唯一。");return rows_
	var xp=load_entry(m,XP,FACT[XP],p)
	if xp.is_empty():return rows_
	xp.erase("route_proof");xp.passive=true;xp.rounding=p.reward_rounding
	rows_.append(xp);status_files.append(path);status_stamps.append(m.stamp(path));return rows_
static func ground(u:Dictionary)->bool:
	# The present local formation has no flight subsystem. Explicit true
	# flight state marks are refused; absent flag uses existing ground arena.
	return not bool(u.get("airborne",false)) and not bool(u.get("flying",false))
static func is_ghost(u:Dictionary,sk:Dictionary)->bool:
	var id=str(u.get("source_type",""));var mapped=str(sk.get("ghost_reviewed",{}).get(id,""))
	return mapped!="" and str(u.get("source_appearance",""))=="monster_"+mapped and (u.get("original_monster_target",false)==true or str(u.get("source_pet_id",""))!="")
static func hit_ratio(u:Dictionary,sk:Dictionary)->float:
	var power=float(sk.percent)*.01
	if is_ghost(u,sk):
		power=power+.05 if sk.ghost_bonus_mode=="points" else power*1.05
	return power
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,sk:Dictionary):
	var picks=[target]
	for id in legal:
		if id!=target and picks.size()<int(sk.targets):picks.append(id)
	for id in picks:
		var v=sim.units[id];var first=e.size();sim._apply(e,u,v,FLAME,maxi(1,roundi(sim._damage(u,v,1.)*hit_ratio(v,sk))))
		for j in range(first,e.size()):
			if e[j].kind=="damage" and e[j].target==id:e[j].ghost_bonus=is_ghost(v,sk)
