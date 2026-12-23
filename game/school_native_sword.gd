extends "res://game/martial_ranks.gd"
## Formal 100003 is not the old borrowed demonstration action. Each
## original rank must match its own raw tree, text, mana and exact route.
const ID="100003"
const POLICY="res://rules/school_native_sword_policy.json"
const OVERRIDE="user://school_native_sword.local.json"
const LEVELS=[85,95,105,115,125,135,145,155,165,170,175,180]
const MP=[48,65,70,82,93,102,111,121,131,141,156,170]
const DAMAGE=[105,108,111,114,118,122,126,130,135,136,137,138]
const REQUIRE={"idType":"100003","strUsrOrPet":"U","uTarget":"1","uArea":"0","dwCostHp":"0","dwCostGp":"0","nUsingType":"1","uBatTypeLimit":"1","uUseLimit":"0","uUseAmount":"0",
	"bHasIntone":"0","bHasAtk":"1","uAtkAction":"618","uAtkDelay":"1000","strAtkEffect":"magic_100003_1","bHasFly":"0","bHasHit":"1","uHitCount":"3","uHitInterval":"800","uHitAction":"320","strHitEffect":"magic_100003_3","bHasBack":"0","uNextDelay":"1000",
	"strCameraTrack_0":"Camera21","strCameraTrack_1":"EnterBattle","strCameraTrack_2":"Camera20","strCameraTrack_3":"EnterBattle","lChangeCameraRate":"0","strAtkSound":"sound\\Skill-yjs.wav"}
const CAMERA_KEYS=["strCameraTrack_0","strCameraTrack_1","strCameraTrack_2","strCameraTrack_3","lChangeCameraRate"]
var gap={}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.native-sword/1":return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","fee","upgrade","require_formation"]:return {}
			p[k]=o[k]
	var B=preload("res://game/school_training.gd")
	if not p.get("enabled") is bool or not p.get("require_formation") is bool or not B.uint(p.get("fee"),1000000) or not p.get("upgrade") is Array or p.upgrade.size()!=2:return {}
	for v in p.upgrade:
		if not B.uint(v,50000):return {}
	return p
func parse_sword(m)->Dictionary:
	levels={};limit={};gap={};price={}
	if m.sid!=1:return {}
	var p=settings()
	if p.is_empty() or not p.enabled:gap[ID]="本机正式御剑术课程关闭或参数错误。";return {}
	if not m.rows.has("100701"):gap[ID]="缺原技能前置万剑诀。";return {}
	# Original spell has no persistent status row, rather than fabricating
	# a buff or copying another skill's animation state.
	var desc=m.sections(m.text(m.files[0]),[ID])
	var keys=[]
	for n in range(1,MAX+1):keys.append(ID+"%02d"%n)
	var trees=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	if not desc.has(ID) or desc[ID].get("Name")!="御剑术":gap[ID]="缺唯一原御剑说明。";return {}
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:gap[ID]="缺原法术表。";return {}
	var hdr=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for k in REQUIRE.keys()+["uLevel","dwCostMp"]:
		if hdr.count(k)!=1:gap[ID]="原御剑法术表缺列。";return {}
	var raw={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:gap[ID]="原法术行异常。";return {}
		if ln.get_slice("\t",0)!=ID:continue
		var a=ln.split("\t")
		if a.size()<=hdr.find("uLevel"):continue
		var key=a[hdr.find("uLevel")]
		if not key.is_valid_int() or int(key) not in range(1,MAX+1):continue
		raw[key]=a if not raw.has(key) and a.size()==hdr.size() else []
	var base=raw.get("1",[]);var first={}
	if base.size()!=hdr.size():gap[ID]="原一级法术不唯一。";return {}
	for k in REQUIRE:
		if base[hdr.find(k)]!=REQUIRE[k]:gap[ID]="原一级字段不符："+k;return {}
	var rx=RegEx.new();rx.compile("^消耗([0-9]+)点法力，放出神兵仙剑攻击单个敌人，造成([0-9]+)%(?:点|的)?伤害，在任何剑阵下都可使用。$")
	var base_route=provenance(hdr,base)
	if base_route.is_empty():gap[ID]="缺原术式演出。";return {}
	var camera={}
	for k in CAMERA_KEYS:camera[k]=base[hdr.find(k)]
	price[ID]=p.upgrade
	levels[ID]={};limit[ID]=0;gap[ID]=""
	for tier in range(1,MAX+1):
		var row=raw.get(str(tier),[]);var nd=trees.get(ID+"%02d"%tier,{})
		var spell_text=str(desc[ID].get("Explain"+str(tier),""));var mat=rx.search(spell_text)
		var pre=["10070101"];if tier>1:pre.append(ID+"%02d"%(tier-1))
		var pres=[];var ok=true
		for j in 6:
			var v=nd.get("Precondition"+str(j))
			if v==null:ok=false
			elif v!="0":pres.append(v)
		for key in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
			if nd.get(key)!="0":ok=false
		var fees=[]
		for key in ["Money","EMoney","NeedExp"]:
			if not str(nd.get(key,"")).is_valid_int() or int(nd.get(key,-1))<0:ok=false;break
			fees.append(int(nd[key]))
		if not ok or pres!=pre or nd.get("ClanType")!="1" or nd.get("Level")!=str(LEVELS[tier-1]) or nd.get("Pos")!="34" or nd.get("Page")!="1" or mat==null or int(mat.get_string(1))!=MP[tier-1] or int(mat.get_string(2))!=DAMAGE[tier-1] or row.size()!=hdr.size():
			gap[ID]="原%d阶等级、前置、位置、说明、费用或唯一施法行不符。"%tier;break
		for i in hdr.size():
			var want=base[i]
			if hdr[i]=="dwCostMp":want=str(MP[tier-1])
			elif hdr[i]=="uLevel":want=str(tier)
			if row[i]!=want:ok=false;break
		var proof=provenance(hdr,row)
		if not ok or proof!=base_route:
			gap[ID]="原%d阶法术、动作或相机字段有未证差异。"%tier;break
		var out={"id":ID,"name":"御剑术","level":LEVELS[tier-1],"cost":MP[tier-1],"page":1,"pos":34,"prerequisite":"100701","requires":pre,
			"target_kind":"enemy","targets":1,"hits":1,"rank":tier,"presentation_rank":tier,"percent":DAMAGE[tier-1],"learned_sword":true,"require_formation":p.require_formation,"source_costs":fees,
			"source_fx":[row[hdr.find("strAtkEffect")],row[hdr.find("strHitEffect")]],"source_audio":[row[hdr.find("strIntoneSound")],row[hdr.find("strAtkSound")]],"route_proof":proof,"source_camera":camera.duplicate(true),"branch_fee":int(p.fee),
			"description":spell_text+(" 本机要求己方当前实际剑阵；原三个演出拍共享一次总伤害公式，不乘三。" if p.require_formation else " 已显式关闭本机阵法要求，非原词义默认；原三个演出拍不重复总伤害。")}
		if tier==1:first=out
		else:levels[ID][tier]=out
		limit[ID]=tier
	return first
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary):
	var first=e.size()
	var raw=sim._damage(u,v,1.)
	var total=maxi(1,roundi(raw*.01*int(sk.percent)))
	# One target, one actual calculation and hit decision. Original 3-shot
	# timeline is presentation. A lethal target cannot be damaged again.
	sim._apply(e,u,v,ID,total)
	for evt in e.slice(first):
		if evt.get("skill")==ID and evt.get("kind")=="damage" and evt.get("actor")==u.id and evt.get("target")==v.id:
			evt.rank=int(sk.rank);evt.learned_sword=true;evt.source_body=str(u.get("source_appearance",""))
