extends RefCounted
## Live 5670 book -> skill foreign key. The original textual percentage and the separate
## active status must agree; never qualify an inner core by its similar localized title.
const DB=preload("res://runtime/content_db.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const FILES=["version.dat","ini/EmoneyShop.dat","ini/sdb_tsv/ItemType.tsv","ini/sdb_tsv/MagicType.tsv","ini/MagicExplain.ini","ini/sdb_tsv/SkillStatus.tsv","ini/PetSkillSuggest.ini"]
const REF={
	"2000001":["6100021","忠心护主","承担所有伤害","active_guard",100,"当主人受到攻击时，由宠物承担全部伤害，直至宠物阵亡。","当主人受到攻击时,由宠物承担100％伤害",270,"3000112"],
	"2000041":["6100035","反击","反击几率和反击次数","second_counter",20,"幻兽第二次受击后有20%几率进行反击，最多可反击1次。","受击后可转守为攻,第二次受击20%的几率反击,反击次数+1",270,"3000187"],
	"2000060":["6100011","二连击","普通攻击","double_basic",10,"学习后幻兽普通攻击有10%几率进行2次连击。","幻兽如猛兽般追袭,使普通攻击有10%机率连击2次。",270,"3000206"],
	"2000017":["6100083","强化生命","HP上限","max_hp",10,"使幻兽自身生命上限提高10%。","可使宠物如沐春风,可使幻兽自身HP上限提高10%",25,"3000128"],
	"2000019":["6100087","强化敏捷","敏捷","spd",5,"使幻兽自身敏捷属性提升5%。","可使幻兽自身敏捷属性提升5%",25,"3000130"],
	"2000079":["6101084","强化法力","法力上限","max_mp",5,"使幻兽自身法力上限提高5%。","宠物如沐春风，顿感绵延之活力，可使幻兽自身MP值上限提5%",25,"9200000"],
	"2000071":["6100085","强化攻击","攻击属性","atk",10,"使幻兽自身攻击属性提升10%。","可以增加幻兽自身攻击属性10%",70,"3000217"],
	"2000072":["6100086","强化防御","防御属性","def",10,"使幻兽自身防御属性提升10%。","可使自身防御属性增加10%",70,"3000218"]}
var root="";var db=DB.new();var marks=[];var facts={};var why=""
func fail(s:String)->bool:why=s;facts={};marks=[];return false
func current(deep:bool=false)->bool:
	if marks.size()!=FILES.size() or facts.is_empty():return false
	for i in marks.size():
		var m=marks[i];var path=db._safe_file(Array(FILES[i].split("/")))
		if path!=m.path or FileAccess.get_size(path)!=m.bytes or FileAccess.get_modified_time(path)!=m.time or (deep and FileAccess.get_sha256(path)!=m.sha):return false
	return true
func subset(index:int,key:String,ids:Array,fields:Array)->Dictionary:
	var f=FileAccess.open(marks[index].path,FileAccess.READ);if f==null:return {}
	var hd=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in fields+[key]:
		if hd.count(k)!=1:return {}
		ix[k]=hd.find(k)
	var out={};var seen={}
	while f.get_position()<f.get_length():
		var ln=f.get_line();var id=ln.get_slice("\t",ix[key])
		if id not in ids:continue
		if seen.has(id):out.erase(id);continue
		seen[id]=true;var cols=ln.split("\t",true)
		if cols.size()!=hd.size():continue
		var r={}
		for k in fields:r[k]=cols[ix[k]].strip_edges()
		out[id]=r
	return out
func prepare(base:String)->bool:
	facts={};marks=[];why="";root=base;db.root_path=root
	if not base.is_absolute_path():return fail("未指定本机5670原资料。")
	for i in FILES.size():
		var f=db._safe_file(Array(FILES[i].split("/")));var sz=FileAccess.get_size(f) if f!="" else -1
		if sz<1 or sz>[64,2097152,67108864,33554432,8388608,16777216,262144][i]:return fail("缺失或错误的原表："+FILES[i])
		marks.append({"path":f,"time":FileAccess.get_modified_time(f),"bytes":sz,"sha":FileAccess.get_sha256(f)})
	if FileAccess.get_file_as_string(marks[0].path).strip_edges()!="5670":return fail("暂仅核准5670。")
	var sku={};var sec="";var cat=false
	for ln0 in FileAccess.get_file_as_bytes(marks[1].path).get_string_from_ascii().split("\n",false):
		var ln=ln0.strip_edges()
		if ln.begins_with("["):sec=ln;continue
		var w=ln.replace("\t"," ").split(" ",false)
		if sec=="[Sort]" and w.size()>=2 and w[0]=="305":cat=true
		if sec=="[Item]" and w.size()==5 and w[0] in REF and w[1]=="305":
			if w[2]!="16" or w[3]!="0" or w[4]!="null":sku[w[0]]=-100000;continue
			sku[w[0]]=int(sku.get(w[0],0))+1
	var can_learn={};var subgroup="";var headers=0
	for line in FileAccess.get_file_as_bytes(marks[6].path).get_string_from_ascii().split("\n",false):
		var trimmed=str(line).strip_edges()
		if trimmed.begins_with("["):subgroup=trimmed
		elif subgroup=="[CanLearn]" and trimmed.is_valid_int():
			can_learn[trimmed]=int(can_learn.get(trimmed,0))+1
		if trimmed=="[CanLearn]":headers+=1
	if headers!=1:return fail("缺幻兽原可学习标志。")
	var ids=REF.keys();var spell=[];var sts=[];var wanted={}
	for bid in ids:
		var sid=REF[bid][0];spell.append(sid);sts.append(sid+"01");wanted[sid]=true
	var items=subset(2,"uID",ids,["szName","uEmoneyPrice","strTypeDesc","strDesc","uAmountLimit","ucPackNumLimit","uIDAction","ucUseRule"])
	var magic=subset(3,"idType",spell,["uLevel","idBookItem","strUsrOrPet","dwCostMp","nUsingType","uBatTypeLimit","uSort"])
	var states=subset(5,"dwSkillID",sts,["strStatusName","strStatusDesc"])
	var h=Helper.new();h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var ex=h.sections(FileAccess.get_file_as_bytes(marks[4].path),wanted,["EffectStr"])
	for bid in ids:
		var r=REF[bid];var sid=r[0];var item=items.get(bid,{});var sk=magic.get(sid,{});var st=states.get(sid+"01",{});var exp_=ex.get(sid,{})
		if not cat or can_learn.get(sid,0)!=1 or sku.get(bid,0)!=1 or item.get("szName")!="兽诀·"+r[1] or item.get("strTypeDesc")!="技能书" or item.get("uEmoneyPrice")!=str(r[7]) or not str(item.get("strDesc","")).contains(r[2]) or item.get("uAmountLimit")!="1" or item.get("ucPackNumLimit")!="0" or item.get("uIDAction")!=r[8] or item.get("ucUseRule")!="4":continue
		if sk!={"uLevel":"1","idBookItem":bid,"strUsrOrPet":"E","dwCostMp":"0","nUsingType":("1" if bid in ["2000060","2000041"] else "2"),"uBatTypeLimit":"1","uSort":("1002" if bid=="2000001" else "1001")} or (bid=="2000001" and exp_.get("EffectStr")!="伤害减免0%") or exp_.get("Name")!="1级"+r[1] or exp_.get("Explain1")!=r[5] or st.get("strStatusName")!=r[1] or st.get("strStatusDesc")!=r[6]:continue
		facts[bid]={"id":bid,"name":item.szName,"price":r[7],"skill":sid,"title":r[1],"attr":r[3],"percent":r[4],"desc":r[5],"sig":(bid+":"+sid+":"+item.szName+":"+str(exp_.Explain1)+":"+st.strStatusDesc).sha256_text()}
	if facts.is_empty():return fail("没有原货架、物品、技能书外键和原效果均匹配的兽诀。")
	return current(true)
