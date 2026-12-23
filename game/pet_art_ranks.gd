extends RefCounted
## The local class is not ascension. Never convert any kind of stars into a divine skill rank.
const Role = preload("res://game/role_creation.gd")
const Journal = preload("res://game/pet_journal.gd")
const ID = "6101374"
const TYPE = "200110"
const KEY = "local_pet_art_progress"
const V = "kx.pet-art-rank/1"
const CFG = "res://rules/pet_art_ranks.json"
const OVERRIDE = "user://pet_art_ranks.local.json"
# Independently compared with the nine official compendium rows, not a tunable balance curve.
const EXPECTED = [[500,2,10],[550,2,12],[600,2,14],[650,2,16],[700,3,16],[750,3,18],[800,3,20],[850,3,22],[900,3,25]]
var grades:Dictionary={}
var policy:Dictionary={}
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}

static func policy_data()->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not base is Dictionary or base.get("schema")!=V or base.size()!=5:return {}
	var patch={}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		patch=JSON.parse_string(f.get_as_text())
	if not patch is Dictionary:return {}
	for k in patch:
		if k not in ["enabled","second_fee","extra_fee","wins_per_step"]:return {}
	base.merge(patch,true)
	if not base.get("enabled") is bool or not Role._exact_int(base.get("second_fee"),0,50000) or not Role._exact_int(base.get("extra_fee"),0,50000) or not Role._exact_int(base.get("wins_per_step"),0,1000):return {}
	return base

# Exact header, unique row at each grade. A bad grade locks every subsequent grade.
func index(base_skill:Dictionary,expl:Dictionary,magic:PackedStringArray,status:PackedStringArray)->void:
	grades={};policy=policy_data()
	if base_skill.get("id")!=ID or base_skill.get("species_id")!=TYPE or base_skill.get("appearance")!="monster_101" or magic.is_empty() or status.is_empty():return
	var head=magic[0].strip_edges().split("\t");var sh=status[0].strip_edges().split("\t")
	var mc={};var sc={}
	for k in ["idType","uLevel","dwCostMp","strUsrOrPet","uTarget","uHitCount","dwCostHp","dwCostGp","uSort","uArea","bHasAtk","bHasHit"]:
		if head.count(k)!=1:return
		mc[k]=head.find(k)
	for k in ["dwSkillID","dwTurnAmount","strStatusName","strStatusDesc"]:
		if sh.count(k)!=1:return
		sc[k]=sh.find(k)
	var mr={};var sr={}
	for l in magic:
		if l.get_slice("\t",mc.idType)!=ID:continue
		var a=l.strip_edges().split("\t",true);var r=l.get_slice("\t",mc.uLevel)
		if a.size()!=head.size() or mr.has(r):mr[r]=[];continue
		mr[r]=[a[mc.dwCostMp],a[mc.strUsrOrPet],a[mc.uTarget],a[mc.uHitCount],a[mc.dwCostHp],a[mc.dwCostGp],a[mc.uSort],a[mc.uArea],a[mc.bHasAtk],a[mc.bHasHit]]
	for l in status:
		var code=l.get_slice("\t",sc.dwSkillID)
		if not code.begins_with(ID) or code.length()!=ID.length()+2:continue
		var a=l.strip_edges().split("\t",true)
		if a.size()!=sh.size() or sr.has(code):sr[code]=[];continue
		sr[code]=[a[sc.dwTurnAmount],a[sc.strStatusName],a[sc.strStatusDesc]]
	for i in EXPECTED.size():
		var n=i+1;var a:Array=EXPECTED[i];var code=ID+str(n).pad_zeros(2)
		var tip="消耗%d点法力，使敌方%d个目标受到伤害增加%d%%，持续2回合。"%a
		if not mr.get(str(n))==[str(a[0]),"E","4","1","0","0","1002","0","1","1"]:break
		if expl.get("Explain"+str(n))!=tip or sr.get(code)!=["2","化骨伤筋","受到伤害增加%d%%，持续2回合。"%a[2]]:break
		var row=base_skill.duplicate()
		row.merge({"level":n,"rank":n,"targets":a[1],"percent":a[2],"turns":2,"cost":a[0],"description":"%s · 第%d阶：%d法力，%d个敌人受到伤害增加%d%%，持续2回合。"%[base_skill.name,n,a[0],a[1],a[2]]},true)
		grades[n]=row

static func uid(pet:Dictionary)->String:
	var birth=pet.get("birth6")
	if pet.get("type_id")!=TYPE or pet.get("avatar")!="monster_101" or not birth is Dictionary or not Journal.text_ok(birth.get("uid")) or Journal.proof(pet).is_empty():return ""
	return birth.uid

func trained(base:Dictionary,pet:Dictionary)->Dictionary:
	if not pet.has(KEY):return base
	var stamp=pet[KEY]
	if base.get("id")!=ID or not stamp is Dictionary or stamp.size()!=4 or stamp.get("v")!=V or stamp.get("skill")!=ID or not Role._exact_int(stamp.get("rank"),2,9):return {}
	var u=uid(pet);var n=int(stamp.rank)
	if u.is_empty() or stamp.get("uid")!=u or not grades.has(n):return {}
	return grades[n]

func offer(profile:Dictionary,key:String,base:Dictionary)->Dictionary:
	if policy.is_empty() or not policy.enabled:return fail("本机进修未开启或配置无效。")
	var pet=profile.get("pets",{}).get(key)
	if not pet is Dictionary or base.get("id")!=ID or (pet.has("id") and pet.id!=key):return fail("该个体未有可进修的本种神技。")
	var u=uid(pet);var prev=trained(base,pet)
	if u.is_empty() or prev.is_empty():return fail("缺本人获得或原阶记录。")
	var n=int(prev.level)+1
	if n>9:return fail("化骨伤筋已至九阶：%d法力，最多%d敌所受伤害+%d%%，持续%d回合。" % [prev.cost,prev.targets,prev.percent,prev.turns])
	if not grades.has(n):return fail("下一阶原表不完整或与宝典冲突。")
	var journal=profile.get(Journal.KEY)
	if not Journal.valid(journal):return fail("没有有效的个人实战行历。")
	var rec=journal.individuals.get(u,{})
	if not rec.get("released",false) or (int(rec.get("wins",0))>0 and not rec.get("entered",false)) or rec.get("key")!=key or rec.get("type")!=TYPE or rec.get("fp")!=pet.birth6.get("row_sha256") or rec.get("acq")!=Journal.proof(pet) or rec.get("born")!=pet.birth6.get("born"):return fail("无法对上此宠的出生及行历。")
	var goal=(n-1)*int(policy.wins_per_step);var wins=int(rec.wins)
	var wallet=profile.get("gold")
	if not Role._exact_int(wallet,0,100000000):return fail("银两无效。")
	var fee=int(policy.second_fee)+(n-2)*int(policy.extra_fee)
	var row:Dictionary=grades[n]
	var detail="%d阶→%d阶：法力%d→%d，目标%d→%d，受伤加成%d%%→%d%%，持续2回合。"%[n-1,n,prev.cost,row.cost,prev.targets,row.targets,prev.get("percent",10),row.percent]
	var need="本宠实战 %d/%d 胜，学费%d银；实际有%d银。"%[wins,goal,fee,int(wallet)]
	if wins<goal or int(wallet)<fee:return fail(detail+" "+need)
	return {"ok":true,"rank":n,"skill":ID,"key":key,"uid":u,"wins":wins,"wallet":int(wallet),"fee":fee,"base_fingerprint":pet.birth6.row_sha256,"acquisition":rec.acq.duplicate(true),"policy":policy.duplicate(),"owner":profile.get("created_role",{}).duplicate(true),"message":detail+" "+need+"\n本机进修，不赋予飞升；不改总星级、内丹或其它同种幻兽。"}
