extends RefCounted
## Two different systems: this module activates only ordinary traits. Separate PetCore owns individual Dao advancement.
const Role=preload("res://game/role_creation.gd")
const LocalStar=preload("res://game/local_star_assessment.gd")
const Codec=preload("res://runtime/content_db.gd")
const SPECIES=Role.TYPE_BY_SCHOOL
const POLICY="res://rules/native_traits_policy.json"
const OVERRIDE="user://native_traits.local.json"
const StarMelee=preload("res://game/pet_star_melee.gd")
var star_melee=StarMelee.new()
const StarBite=preload("res://game/pet_star_bite.gd")
var star_bite=StarBite.new()
const StarEnvironment=preload("res://game/pet_star_environment.gd")
var star_environment=StarEnvironment.new()
const StarFirecloud=preload("res://game/pet_star_firecloud.gd")
var star_firecloud=StarFirecloud.new()
var root_path="";var error="";var rows:Dictionary={};var traits:Dictionary={};var spells:Dictionary={};var cores:Dictionary={};var conflicts:Dictionary={};var stats:Dictionary={}
var policy:Dictionary={};var c=Codec.new();var guardian=preload("res://game/native_pet_guard.gd").new()
static func _bad(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func rules(base,over):
	if not base is Dictionary or base.get("schema")!="kx.native-traits/1" or base.size()!=2 or not over is Dictionary:return _bad("特性规则格式无效")
	var d={"splash_damage_percent":base.get("splash_damage_percent")}
	for k in over:
		if not d.has(k):return _bad("特性规则不认识字段 "+str(k))
		d[k]=over[k]
	if not Role._exact_int(d.splash_damage_percent,0,200):return _bad("波及倍率须为0至200的整数百分比")
	d.splash_damage_percent=int(d.splash_damage_percent);return {"ok":true,"value":d}
func _policy()->Dictionary:
	var patch={}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if f==null or f.get_length()>16384:return _bad("本机特性配置无法读取或过大")
		patch=JSON.parse_string(f.get_as_text())
	return rules(JSON.parse_string(FileAccess.get_file_as_string(POLICY)),patch)
func blob(path:String)->PackedByteArray:
	return Role._read(c,path,6*1024*1024)
## Read non-ASCII descriptions only for explicitly wanted section keys. No source is executable.
func sections(bytes:PackedByteArray,keys:Dictionary,extra_fields:Array=[])->Dictionary:
	var out={};var pos=0;var key="";var dup={};var utf=c._utf8_probe(bytes)
	while pos<bytes.size():
		var end=bytes.find(10,pos);if end<0:end=bytes.size()
		var start=pos;pos=end+1
		if end<=start or end-start>16384:continue
		if bytes[start]==91:
			var ln=bytes.slice(start,end).get_string_from_ascii().strip_edges()
			key=ln.substr(1,ln.length()-2) if ln.ends_with("]") else ""
			if not keys.has(key):key="";continue
			if out.has(key) or dup.has(key):dup[key]=true;out.erase(key);key="";continue
			out[key]={};continue
		if key=="" or not ((bytes[start]>=65 and bytes[start]<=90) or (bytes[start]>=97 and bytes[start]<=122)):continue
		var ln=c._decode(bytes.slice(start,end),utf).strip_edges();var j=ln.find("=")
		if j<1:continue
		var field=ln.left(j)
		if not (field in extra_fields or field=="Name" or field=="NameChild" or field=="SkillAmount" or field.begins_with("Skill") or field.begins_with("Explain")):continue
		if out[key].has(field):dup[key]=true;out.erase(key);key="";continue
		out[key][field]=ln.substr(j+1)
	return out
func nodes(bytes:PackedByteArray,inner:bool,needed:Dictionary)->Dictionary:
	var found={};var seen={};var active=inner
	for line in bytes.get_string_from_ascii().split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("["):active=(s=="[Character]" and not inner);continue
		if not active:continue
		var a=s.replace("\t"," ").split(" ",false);if a.size()<3 or not a[0] in SPECIES or a[0]=="":continue
		if not a[1].is_valid_int() or a.size()!=(17 if inner else 26):continue
		var id=a[0];var star=int(a[1]);if star<(1 if inner else 0) or star>(15 if inner else 150):continue
		if not found.has(id):found[id]={}
		var token=id+":"+str(star);if seen.has(token):found[id].erase(star);continue
		seen[token]=true
		var codes=[];var valid=true
		for i in range(2,17 if inner else 22):
			var x=a[i];if x=="0":continue
			if not x.is_valid_int() or x.length()>12 or int(x)<1:valid=false;break
			if not x in codes:codes.append(x)
		if valid:
			found[id][star]=codes
			for x in codes:needed[x]=true
	return found
func load_local(root:String)->Dictionary:
	c.root_path=root;root_path=root;star_melee=StarMelee.new();star_bite=StarBite.new();star_environment=StarEnvironment.new();star_firecloud=StarFirecloud.new();rows={};traits={};spells={};cores={};conflicts={};stats={};error="";policy={}
	if not root.is_absolute_path():error="没有可用客户端目录";return _bad(error)
	guardian.load_rules()
	var pol=_policy()
	if not pol.ok:error=pol.message;return _bad(error)
	policy=pol.value;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	star_melee.index(root,self)
	star_bite.index(self,star_melee)
	star_environment.index(self,star_melee)
	star_firecloud.index(self)
	var need_traits={};var need_packed={};rows=nodes(blob("ini/EudemonCharacter.ini"),false,need_traits)
	traits=sections(blob("ini/EudemonCharacterExplain.ini"),need_traits)
	for id in traits:
		var row:Dictionary=traits[id];var n=str(row.get("SkillAmount","")).to_int();if n<0 or n>40:continue
		var linked=[]
		for i in range(1,n+1):
			var code=str(row.get("Skill"+str(i),"0"))
			if code!="0" and code.is_valid_int() and code.length()>2 and not code in linked:linked.append(code);need_packed[code]=true
		row["links"]=linked
	var inner_rows=nodes(blob("ini/EudemonDaoSkill.ini"),true,need_packed)
	var tags={}
	for id in inner_rows:
		for lv in inner_rows[id]:tags[id+str(lv).pad_zeros(2)]=true
	var dto=sections(blob("ini/EudemonDaoLevExplain.ini"),tags)
	var n_inner=0;var n_conf=0
	for id in inner_rows:
		cores[id]={};conflicts[id]={}
		for lv in inner_rows[id]:
			var key=id+str(lv).pad_zeros(2);var ref:Dictionary=dto.get(key,{});var alt=[];var n=int(ref.get("SkillAmount","0"));if n>40 or n<=0:continue
			for i in range(1,n+1):alt.append(str(ref.get("Skill"+str(i),"")))
			if alt==inner_rows[id][lv]:cores[id][lv]=alt;n_inner+=1
			else:conflicts[id][lv]={"table":inner_rows[id][lv],"tips":alt};n_conf+=1
	var magic_keys={};var accepted={}
	for code in need_packed:magic_keys[code.left(-2)]=true
	var meta=sections(blob("ini/MagicExplain.ini"),magic_keys)
	var data=blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if not data.is_empty():
		var head=data[0].strip_edges().split("\t");var id_i=head.find("idType");var lv_i=head.find("uLevel")
		if id_i>=0 and lv_i>=0:
			for l in data:
				var cells=l.split("\t",true);if cells.size()<=maxi(id_i,lv_i):continue
				var id=cells[id_i];var lv=cells[lv_i];var k=id+lv.pad_zeros(2)
				if need_packed.has(k):accepted[k]=int(accepted.get(k,0))+1
	for code in need_packed:
		if accepted.get(code)!=1:continue
		var id=code.left(-2);var lv=int(code.right(2));var ref:Dictionary=meta.get(id,{})
		var name=str(ref.get("Name",""));var desc=str(ref.get("Explain"+str(lv),""));if name=="" or name=="NULL":continue
		spells[code]={"id":id,"level":lv,"name":name,"desc":"" if desc=="NULL" else desc}
	var n_steps=0
	for id in rows:n_steps+=rows[id].size()
	stats={"species":rows.size(),"ordinary_steps":n_steps,"confirmed_core_steps":n_inner,"core_conflicts":n_conf,"linked_codes":spells.size()}
	if rows.is_empty() or traits.is_empty() or spells.is_empty():error="未核对到足够本机物种、特性及技能明文资料";return _bad(error)
	return {"ok":true,"message":"已读%d种原生宠，普通特性与内丹分别索引"%rows.size(),"counts":stats}
func view(id:String,stars:int)->Dictionary:
	if not error.is_empty() or not rows.has(id) or stars<0 or stars>150:return {}
	var now=-1;var next=-1
	for s in rows[id]:
		if s<=stars and s>now:now=s
		if s>stars and (next==-1 or s<next):next=s
	if now==-1:return {}
	return {"type":id,"stars":stars,"gate":now,"next":next,"current":listing(rows[id][now]),"upcoming":listing(rows[id].get(next,[]))}
func listing(trait_ids:Array)->Array:
	var result=[]
	for id in trait_ids:
		var ref:Dictionary=traits.get(id,{});var links=[]
		for code in ref.get("links",[]):
			if spells.has(code):
				var entry:Dictionary=spells[code].duplicate();entry.code=code;links.append(entry)
		result.append({"trait_id":id,"name":str(ref.get("Name","未解特性 "+id)),"skills":links})
	return result
## Only exact source-linked effects. Unproved melee/ranged accuracy is not classified by filename or artwork.
func implemented(tid:String,star:int)->Dictionary:
	var v=view(tid,star);var fx={}
	for tr in v.get("current",[]):
		for sk in tr.skills:
			if tid=="402500" and sk.code=="619915001" and tr.trait_id in ["100","101","102","103"] and sk.desc=="被动：主人被攻击时,会自动为主人承担伤害":fx.cover_id=sk.id
			if tid in ["201600","312000"]:
				if tr.trait_id=="4002" and sk.code=="619908701" and sk.desc=="幻兽或婴儿被动技能，使自身敏捷属性提高1%。":fx.spd=1
				if tr.trait_id=="4003" and sk.code=="629908701" and sk.desc=="被动：敏捷属性增加2%":fx.spd=2
			if tid=="402700" and tr.trait_id=="3700" and sk.code=="619908301" and sk.desc=="幻兽或婴儿被动技术，使自身生命值上限提高5%。":fx.hp=true
			if (tid=="402600" and tr.trait_id=="10310" and sk.code=="610302401" or tid=="301800" and tr.trait_id=="10210" and sk.code=="610202401") and sk.desc=="有40%几率额外对旁边的目标造成伤害。":fx.splash_id=sk.id
	return fx
func apply_start(unit:Dictionary,pet:Dictionary)->void:
	if unit.get("auto_template")!="local_starter" or not pet.get("deployed",false) or Role.unit_pet(pet).is_empty() or not Role._exact_int(pet.get("total_stars"),0,150):return
	var stars=LocalStar.effective(pet)
	if stars<0 or stars>150:return
	var fx=implemented(str(pet.type_id),stars)
	if fx.has("hp") and not unit.has("native_hp_percent"):
		unit.max_hp=maxi(1,roundi(int(unit.max_hp)*1.05));unit.hp=unit.max_hp;unit.native_hp_percent=5
	if fx.has("splash_id"):unit.native_splash_id=fx.splash_id
	if fx.has("spd") and not unit.has("native_spd_percent"):
		unit.spd=maxi(1,roundi(float(unit.spd)*(1.+int(fx.spd)/100.)));unit.native_spd_percent=fx.spd
	if fx.has("cover_id") and not guardian.values.is_empty() and int(guardian.values.share_percent)>0:unit.native_guard_id=fx.cover_id
func after_basic(sim,events:Array,u:Dictionary,v:Dictionary,_original_damage:int)->void:
	if not u.has("native_splash_id") or u.get("auto_template")!="local_starter" or policy.get("splash_damage_percent",0)<=0 or v.side!="enemy":return
	var count_=sim.units.values().filter(func(t):return t.side=="enemy").size()
	var adj=preload("res://game/local_battle_formation.gd").horizontal_neighbor(str(v.id),count_);var other:Dictionary=sim.units.get(adj,{})
	if other.is_empty() or int(other.hp)<=0 or other.side!=v.side or other.side==u.side:return
	if sim.rng.randi_range(0,99)>=40:return
	var id:String=u.native_splash_id;var n=maxi(1,roundi(float(sim._damage(u,other,1.0))*int(policy.splash_damage_percent)/100.))
	sim._ev(events,"native_splash",u.id,adj,id);sim._apply(events,u,other,id,n)
