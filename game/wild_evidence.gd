extends RefCounted
## Read-only: four well-known ordinary/plaintext resources. Never supplies runtime stat defaults or mutates a fight.
const Codec=preload("res://runtime/content_db.gd")
var db=Codec.new()
var source_path:=""
var species:Dictionary={}
var monster:Dictionary={}
var by_species:Dictionary={}
var magic:Dictionary={}
var name_:Dictionary={}
var explain:Dictionary={}
var duplicate_s:Dictionary={}
var duplicate_m:Dictionary={}
var duplicate_k:Dictionary={}
var duplicate_desc:Dictionary={}
var columns=0
var diagnostics:Array=[]
var magic_target_rows=-1
var kind_rows=[]
var table_facts={}
var reference_files:Dictionary={}
func _num(s:String)->bool:return s.length()<=10 and s.is_valid_int() and str(int(s))==s and int(s)>0
func _read(key:String,components:Array,limit:int=8388608)->String:
	var p=db._safe_file(components);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()==0 or f.get_length()>limit:diagnostics.append(key+" 缺失、歧义或超限。");return ""
	var b=f.get_buffer(f.get_length())
	if b.find(0)>=0:diagnostics.append(key+" 不是本功能支持的明文。");return ""
	reference_files[key]={"size":b.size(),"path":"/".join(components)}
	return db._decode(b,db._utf8_probe(b)).trim_prefix("\uFEFF")
func load_local(root_path:String)->bool:
	source_path=root_path;db.root_path=root_path
	for d in [species,monster,by_species,magic,name_,explain,duplicate_s,duplicate_m,duplicate_k,duplicate_desc,reference_files,table_facts]:d.clear()
	kind_rows=[];columns=0;magic_target_rows=-1;diagnostics=[]
	if root_path.is_empty():return false
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var idx=0
	for raw in _read("EudemonType.ini",["ini","EudemonType.ini"]).split("\n"):
		idx+=1;var a=raw.trim_suffix("\r").split("\t",true)
		if a.size()<81 or not _num(a[0]) or a[1]=="" or not _num(a[79]) or not _num(a[80]):continue
		var id=a[0]
		if species.has(id):duplicate_s[id]=true;continue
		species[id]={"species_id":id,"name":a[1].left(72),"look":a[79],"look2":a[80],"linked_skill":a[77],"source_line":idx}
	idx=0
	for raw in _read("monstertype.ini",["ini","monstertype.ini"]).split("\n"):
		idx+=1;var a=raw.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<3 or not _num(a[0]) or (not _num(a[2]) and a[2]!="0"):continue
		if a.size()==7:columns+=1
		if monster.has(a[0]):duplicate_m[a[0]]=true;continue
		monster[a[0]]={"key":a[0],"alias":a[1].left(72),"type":a[2],"line":idx}
	for key in monster:
		var t=monster[key].type
		if duplicate_m.has(key) or not species.has(t) or duplicate_s.has(t):continue
		if not by_species.has(t):by_species[t]=[]
		by_species[t].append(key)
	var header=PackedStringArray()
	for raw in _read("MagicType.tsv",["ini","sdb_tsv","MagicType.tsv"],16777216).split("\n",false):
		var a=raw.trim_suffix("\r").split("\t",true)
		if header.is_empty():
			header=a
			if not header.has("idType") or not header.has("uLevel") or not header.has("dwCostMp") or not header.has("strUsrOrPet"):diagnostics.append("MagicType.tsv 表头变动，不能核技能。");break
			continue
		if a.size()!=header.size():continue
		var k=a[header.find("idType")]
		if a[header.find("uLevel")]!="1" or not _num(k):continue
		if magic.has(k):duplicate_k[k]=true;continue
		var mp=str(a[header.find("dwCostMp")])
		if not mp.is_valid_int() or str(int(mp))!=mp or int(mp)<0:continue
		magic[k]={"id":k,"mp":int(mp),"user_pet":a[header.find("strUsrOrPet")]}
	var key_="";var sections={}
	for raw in _read("MagicExplain.ini",["ini","MagicExplain.ini"]).split("\n",false):
		var ln=raw.strip_edges()
		if ln.begins_with("["):
			key_=ln.trim_prefix("[").trim_suffix("]") if ln.ends_with("]") else ""
			if not _num(key_):key_="";continue
			if sections.has(key_):duplicate_desc[key_]=true
			sections[key_]=true
		elif key_!="" and ln.begins_with("Name="):name_[key_]=ln.substr(5).left(80)
		elif key_!="" and ln.begins_with("Explain1="):explain[key_]=ln.substr(9).left(420)
	var x=_read("MagicToMonster.tsv",["ini","sdb_tsv","MagicToMonster.tsv"]).strip_edges().split("\n",false)
	if not x.is_empty() and x[0].begins_with("uTypeLev\tuMonsterID_0"):magic_target_rows=x.size()-1
	var sec={}
	for raw in _read("Monster.dat",["ini","Monster.dat"]).split("\n",false):
		var ln=raw.strip_edges()
		if ln.begins_with("[") and ln.ends_with("]"):
			if not sec.is_empty():kind_rows.append(sec)
			sec={"section":ln.substr(1,ln.length()-2).left(80)}
		elif not sec.is_empty():
			var k=ln.get_slice("=",0);var v=ln.get_slice("=",1)
			if k in ["TypeID","MaxLife","Level"] and _num(v):sec[k]=v
	if not sec.is_empty():kind_rows.append(sec)
	for p in [["ini","MonsterSkill.ini"],["ini","sdb_tsv","MonsterSkill.tsv"],["ini","sdb_tsv","MonsterType.tsv"]]:
		table_facts["/".join(p)]=not db._safe_file(p).is_empty()
	return not by_species.is_empty()
func describe(id:String)->Dictionary:
	if not species.has(id) or duplicate_s.has(id):return {"ok":false,"error":"无唯一可读的物种行。"}
	var s=species[id].duplicate(true);var refs=by_species.get(id,[])
	s.monster_count=refs.size();s.keys=[];s.names=[];s.matching_names=[];s.wild_stats=null;s.wild_ai=null;s.rank=null
	for key in refs:
		var r=monster[key];s.keys.append(key)
		if r.alias==s.name:s.matching_names.append(key)
		if r.alias not in s.names:s.names.append(r.alias)
	var k=s.linked_skill;s.skill={}
	if magic.has(k) and not duplicate_k.has(k) and not duplicate_desc.has(k):
		s.skill=magic[k].duplicate(true);s.skill.name=name_.get(k,"");s.skill.effect=explain.get(k,"")
	s.ok=true;return s
func combat_report(unit:Dictionary)->String:
	var id=str(unit.get("source_type",""));var s=describe(id)
	var a=["【本场】%s　物种 %s　外观 %s"%[str(unit.get("name","?")),id,str(unit.get("source_appearance","?"))]]
	a.append("本机战斗快照：生命 %d/%d　法力 %d/%d　攻 %d　防 %d　速 %d"%[unit.get("hp",0),unit.get("max_hp",0),unit.get("mp",0),unit.get("max_mp",0),unit.get("atk",0),unit.get("def",0),unit.get("spd",0)])
	var equipped=unit.get("skills",[])
	a.append("本场可用招式：普攻"+("；"+"、".join(equipped) if not equipped.is_empty() else "（未配置其它法术）"))
	if not s.ok:a.append(s.error);return "\n".join(a)
	a.append("【原表】%s（行 %d）→ 外观 %s / %s。怪物表连到 %d 个实例类型键；同名键 %d。"%[s.name,s.source_line,s.look,s.look2,s.monster_count,s.matching_names.size()])
	a.append("实例/别名举例："+", ".join(s.keys.slice(0,3))+" / "+"、".join(s.names.slice(0,3)) if s.monster_count else "未找到唯一关联的怪物实例键。")
	if not s.skill.is_empty():
		a.append("物种技能字段→ %s %s · 一级耗蓝 %d。%s"%[s.linked_skill,s.skill.name,s.skill.mp,"本场配置了这招，但野怪的原施法AI未知。" if s.linked_skill in equipped else "仅原物种技能关联，本场没配置；不等于野怪会用。"])
		if s.skill.effect not in ["","NULL"]:a.append("一级说明："+s.skill.effect)
	elif s.linked_skill in ["0",""]:a.append("原物种技能字段为0；不证明原怪只会普攻，也不能给它套同模型宠物的技能。")
	else:a.append("物种字段 "+s.linked_skill+" 未在本地表唯一解析为一级技能。")
	return "\n".join(a)
func summary()->Dictionary:
	return {"monster_keys":monster.size(),"seven_columns":columns,"species_rows":species.size(),"linked_species":by_species.size(),"level1_skills":magic.size(),"magic_to_monster_rows":magic_target_rows,"named_sections":kind_rows,"candidate_file_presence":table_facts.duplicate(),"diagnostics":diagnostics.duplicate()}
