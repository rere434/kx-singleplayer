extends RefCounted
## The original hidden row 400050 is not in the current official Zen course
## list. Strict is disabled. Local explicit mode changes only the owner's
## ordinary DEFEND-action multiplier, never armor, wards, status or dodge.
const ID="400050"
const NAME="防御破坏"
const DESC="强大的攻击能力，即使对手采用防御也无济于事。"
const KEY="local_hidden_guard_break"
const BASE="res://rules/local_hidden_defend.json"
const OVER="user://local_hidden_defend.local.json"
const Role=preload("res://game/role_creation.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
var frozen={}
var status_path=""
var status_stamp=[]
var payment_hashes={}
var gap="原隐藏术资料未证。"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.local-hidden-defend/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if h==null or h.get_length()>4096:return {}
		var q=JSON.parse_string(h.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	if p.get("mode") not in ["strict","local_basic_defend"] or not Role._exact_int(p.get("local_learning_fee"),1,100000000) or not Role._exact_int(p.get("guard_bypass_pct"),1,100):return {}
	return p
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==settings() and status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func deep_current(m)->bool:
	if not unchanged(m) or payment_hashes.size()!=4 or m.files.size()!=3:return false
	for i in m.files.size():
		var bits=["ini"];bits.append_array(m.SOURCE_FILES[i].split("/"))
		if m.db._safe_file(bits)!=m.files[i] or FileAccess.get_sha256(m.files[i])!=payment_hashes.get(m.files[i],""):return false
	return FileAccess.get_sha256(status_path)==payment_hashes.get(status_path,"")
func parse_hidden(m)->Dictionary:
	frozen=settings();status_path="";status_stamp=[];payment_hashes={};gap="原隐藏术资料未证。"
	if m.sid!=4 or frozen.is_empty():return {}
	var desc=m.sections(m.text(m.files[0]),[ID]).get(ID,{})
	if desc.get("Name")!=NAME or desc.get("Explain1")!=DESC or range(2,10).any(func(n):return desc.get("Explain"+str(n))!="NULL"):return {}
	var key=ID+"01";var node=m.sections(m.text(m.files[1]),[key]).get(key,{})
	var fields={"Level":"70","ClanType":"4","Money":"2000000","EMoney":"0","NeedExp":"0","Pos":"0","Page":"0","EMoneyLearn":"0","ClanProffer":"0","NeedGod":"0","GetType":"0"}
	for i in 6:fields["Precondition"+str(i)]="0"
	for i in range(1,4):fields["Crystal"+str(i)]="0"
	if not fields.keys().all(func(k):return node.get(k)==fields[k]):return {}
	var magic=Table.new().table(m.files[2],[ID],false)
	var status_file=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var status=Table.new().table(status_file,[ID],true)
	if magic.size()!=1 or not magic.has(key) or status.size()!=1 or not status.has(key):return {}
	var raw=magic[key].raw;var st=status[key].raw
	# Unlike positively known passives, 400050 has nUsingType=1, and stale
	# attack/hit instructions. We do not infer active original behavior.
	var required={"uSort":"1001","uSchoolMagic":"0","uTarget":"1","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"1","dwCostMp":"0","dwCostHp":"0","dwCostGp":"0","bHasIntone":"0","bHasAtk":"1","uAtkAction":"607","strAtkEffect":"magic_303","uAtkDelay":"1000","strAtkSound":"NULL","bHasFly":"0","bHasHit":"1","uHitCount":"1","uHitAction":"320","strHitEffect":"beat_303","strHitSound":"NULL","bHasBack":"0","strNameEffect":"NULL"}
	var known={"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"NULL","strEventEffect":"NULL","dwScreen":"0","dwCard":"0","eIsGoodStatus":"1","bShow":"1","dwTurnAmount":"0","strStatusName":NAME,"strStatusDesc":DESC}
	if not required.keys().all(func(k):return raw.get(k)==required[k]) or not known.keys().all(func(k):return st.get(k)==known[k]):return {}
	status_path=status_file;status_stamp=m.stamp(status_file)
	for f in m.files+[status_path]:
		var sha=FileAccess.get_sha256(f)
		if sha.length()!=64:payment_hashes={};return {}
		payment_hashes[f]=sha
	gap="原Page0/Pos0及实际触发、数值缺证；默认严格未开放。" if frozen.mode=="strict" else ""
	return {"id":ID,"name":NAME,"rank":1,"level":70,"cost":0,"target_kind":"passive","targets":0,"hits":0,"passive":true,"page":0,"pos":0,"prerequisite":"","local_only_hidden":true,"source_costs":[2000000,0,0],"source_recipe_class":"uSort1001_nUsingType1_unresolved","branch_fee":int(frozen.local_learning_fee),"source_original_mode":"unresolved","local_mode":frozen.mode,"local_guard_bypass_pct":int(frozen.guard_bypass_pct),"description":DESC+" 原隐藏槽0/0，现行官网课程无此项，原触发/概率/倍率不证；默认严锁。明确本机方案仅本人普通攻击抵消目标基础防御动作倍率的%d%%，不忽略装备防御、反击、闪避、护主、护盾、状态减伤。原MagicType残留动作不自动播（本机补充，不是原服规则）。"%int(frozen.guard_bypass_pct)}
func available(m)->bool:return unchanged(m) and frozen.mode=="local_basic_defend"
static func row_ok(row:Dictionary)->bool:
	return row.get("id")==ID and row.get("local_only_hidden")==true and row.get("local_mode")=="local_basic_defend" and row.get("source_original_mode")=="unresolved" and row.get("source_recipe_class")=="uSort1001_nUsingType1_unresolved" and row.get("rank")==1 and row.get("cost")==0 and row.get("passive")==true and row.get("level")==70 and row.get("page")==0 and row.get("pos")==0 and Role._exact_int(row.get("local_guard_bypass_pct"),1,100)
static func initial(u:Dictionary,identity:Dictionary,row:Dictionary)->void:
	if not row_ok(row) or identity.get("school_id")!=4 or identity.get("opening_mode")!="adventure" or u.get("id")!="hero1" or u.get("source_appearance")!=identity.get("avatar") or u.get("side")!="ally" or u.get("source_type")=="yuan":return
	u[KEY]={"schema":"kx.local-hidden-defend-proof/1","source_id":"hero1","source_body":str(u.source_appearance),"source_school":4,"id":ID,"rank":1,"mode":"local_basic_defend","pct":int(row.local_guard_bypass_pct)}
static func attempt(u:Dictionary,v:Dictionary)->Dictionary:
	var q=u.get(KEY)
	if not q is Dictionary or q.size()!=8 or q.get("schema")!="kx.local-hidden-defend-proof/1" or q.get("source_id")!="hero1" or u.get("id")!="hero1" or u.get("side")!="ally" or u.get("source_type")=="yuan" or q.get("source_body")!=u.get("source_appearance") or q.source_body not in Role.AVATARS or q.get("source_school")!=4 or q.get("id")!=ID or q.get("rank")!=1 or q.get("mode")!="local_basic_defend" or not Role._exact_int(q.get("pct"),1,100) or u.get("hp",0)<=0 or v.get("hp",0)<=0 or v.get("side")!="enemy" or v.get("guard")!=true or str(v.get("source_appearance","")).is_empty():return {}
	var out=q.duplicate(true);out.target_id=str(v.id);out.target_body=str(v.source_appearance)
	return out
static func basic_factor(proof:Dictionary,raw:float,base:float)->float:
	if proof.is_empty() or not is_finite(base) or base<0 or base>1:return base
	var changed=base+(1.-base)*float(proof.pct)*.01
	proof.original_basic_guard_factor=base;proof.local_basic_guard_factor=changed
	proof.with_original_basic_guard=maxi(1,roundi(raw*base));proof.with_local_basic_guard=maxi(1,roundi(raw*changed))
	return changed
static func tag(e:Array,start:int,proof:Dictionary)->bool:
	if proof.is_empty() or not proof.has("with_local_basic_guard") or proof.with_local_basic_guard<=proof.with_original_basic_guard:return false
	for i in range(start,e.size()):
		var r=e[i]
		if r.get("kind")=="damage" and r.get("skill")=="attack" and r.get("actor")==proof.source_id and r.get("target")==proof.target_id and r.get("amount",0)>0:
			r.local_guard_break=proof.duplicate(true);return true
	return false
