extends RefCounted
## Rewards are a reserve of this individual's allocatable points. Not hero points,
## raw birth/current six, recorded star score, learned-book credit or training XP.
const B=preload("res://game/pet_book_study.gd")
const N=preload("res://game/pet_nickname.gd")
const DB=preload("res://runtime/content_db.gd")
const FIELD="local_pet_skill_achievements_v1"
const FILES=["ini/EudemonAchieveType.dat","ini/StrRes.ini"]
const WANT={"66":["6100083","2000017","春风吹啊吹","强化生命","002800251"],"67":["6100087","2000019","曼妙的身法","强化敏捷","002900251"],"68":["6100085","2000071","一拳裂地球","强化攻击","003000251"],"69":["6100086","2000072","无敌软猥甲","强化防御","003100251"]}
const WORDS={"215253":"幻兽已学会%s技能","215254":"幻兽还未学会%s技能","215255":"该成就已完成","215256":"幻兽等级不够","215597":"完成成就，该只幻兽可获得属性点等奖励","256229":"幻兽名称：","256231":"属性点成就"}
var valid=false;var db=DB.new();var rows={};var marks=[];var src;var base="";var why="";var q={};var bound={};var serial=0
static func no(t:String)->Dictionary:return {"ok":false,"message":t}
static func on()->bool:
	var f="user://pet_skill_achievements.local.json";var value=JSON.parse_string(FileAccess.get_file_as_string("res://rules/pet_skill_achievements.json"))
	if not value is Dictionary or value.size()!=2 or value.get("schema")!="kx.owned-pet-skill-achievements/1" or not value.get("enabled") is bool:return false
	if not FileAccess.file_exists(f):return value.enabled
	var stream=FileAccess.open(f,FileAccess.READ);if stream==null or stream.get_length()>1024:return false
	var p=JSON.parse_string(stream.get_as_text());return p is Dictionary and p.size()==1 and p.get("enabled") is bool and p.enabled
func current(deep:=false)->bool:
	if not valid or rows.size()!=WANT.size() or marks.size()!=2 or src==null or not src.current(deep):return false
	for m in marks:
		if db._safe_file(Array(m.rel.split("/")))!=m.f or FileAccess.get_size(m.f)!=m.bytes or FileAccess.get_modified_time(m.f)!=m.time or (deep and FileAccess.get_sha256(m.f)!=m.sha):return false
	return true
func prepare(path:String)->bool:
	valid=false;rows={};marks=[];base=path;why="本机缺成就表、文字或已验证的兽诀对应。";src=B.source(path);db.root_path=path
	if src==null or not path.is_absolute_path():return false
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var texts=[]
	for i in FILES.size():
		var r=str(FILES[i]);var f=db._safe_file(Array(r.split("/")));var sz=FileAccess.get_size(f) if f!="" else -1
		if sz<=0 or sz>[131072,4194304][i]:return false
		var bytes=FileAccess.get_file_as_bytes(f);var s=db._decode(bytes,db._utf8_probe(bytes))
		if s.contains("�"):return false
		texts.append(s);marks.append({"rel":r,"f":f,"bytes":sz,"time":FileAccess.get_modified_time(f),"sha":FileAccess.get_sha256(f)})
	var header=str(texts[0]).get_slice("\n",0)
	if not header.contains("幻兽类型 序号 成就类型 参数1 参数2 等级要求 成就名称 成就描述 奖励点数 开放标记"):return false
	var seen={}
	for ln_ in str(texts[1]).split("\n",false):
		var ln=ln_.strip_edges();var id=ln.get_slice("=",0)
		if not WORDS.has(id):continue
		if seen.has(id) or not ln.trim_prefix(id+"=").contains(WORDS[id]):return false
		seen[id]=true
	if seen.size()!=WORDS.size():return false
	for ln_ in str(texts[0]).split("\n",false):
		var a=ln_.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or not WANT.has(a[1]):continue
		var id=a[1];var d=WANT[id]
		if rows.has(id) or a.size()!=13 or Array(a)!=["0",id,"9",d[0],"0","100",d[2],"学会【兽决·"+d[3]+"】技能","1","1","Eud_Achieve8","可分配点数+1",d[4]] or src.facts.get(d[1],{}).get("skill")!=d[0]:return false
		rows[id]={"id":id,"skill":d[0],"book":d[1],"name":d[2],"desc":a[7],"level":int(a[5]),"points":int(a[8]),"fp":" ".join(a).sha256_text()}
	valid=true
	if not current(true):valid=false;return false
	why="";return true
func reserve(pet:Dictionary,profile:Dictionary={})->Dictionary:
	var uid=pet.get("birth6",{}).get("uid","")
	if str(uid).is_empty():return {}
	var d=pet.get(FIELD,{"version":1,"uid":uid,"type":pet.get("type_id",""),"points":0,"claims":{}})
	if not d is Dictionary or d.size()!=5 or d.get("version")!=1 or d.get("uid")!=uid or d.get("type")!=pet.get("type_id") or not d.get("claims") is Dictionary or not B.Role._exact_int(d.get("points"),0,WANT.size()) or int(d.points)!=d.claims.size():return {}
	for k in d.claims:
		if not rows.has(k):return {}
		var claim=d.claims[k];var r=rows[k]
		if not claim is Dictionary:return {}
		var paid=claim.get("book_ticket","");var retained=(paid==pet.get(B.MARK,{}).get(r.book))
		if not retained and not profile.is_empty():
			var stock=B.wallet(profile);var archive=B.Archive.index(profile,stock.get("tickets",{})) if not stock.is_empty() else {}
			var old=archive.get("by",{}).get(paid,{})
			retained=old.get("uid")==uid and old.get("book")==r.book
		if not claim is Dictionary or claim.size()!=5 or claim.get("fingerprint")!=r.fp or claim.get("skill")!=r.skill or not B.hexkey(claim.get("book_ticket")) or not retained or claim.get("points")!=r.points or not B.Role._exact_int(claim.get("level"),r.level,100000):return {}
	return d.duplicate(true)
func inspect(p:Dictionary,key:String,a:String,ledger)->Dictionary:
	if not on() or not current() or not rows.has(a):return no("规则关闭或原成就/书号未核，不领奖。")
	var who=N.subject(p,key,ledger);if not who.ok:return who
	var pet=p.pets[key];var stock=B.learned(p,pet,src);var account=reserve(pet,p);var row=rows[a]
	if not stock.ok or account.is_empty() or not B.Role._exact_int(pet.get("level"),1,100000):return no("个体、学书、等级或成就账本不一致；保留原档。")
	var learnt=stock.rows.has(row.book) and stock.rows[row.book].skill==row.skill
	var claimed=account.claims.has(a);var enough=int(pet.level)>=row.level
	var msg="本宠已领取，不能重复。" if claimed else "请先让这只幻兽学会对应一级兽诀。" if not learnt else ("本宠 Lv.%d，需 Lv.%d，还差 %d 级。"%[int(pet.level),row.level,row.level-int(pet.level)] if not enough else "符合原等级和技能条件，可以确认领取。")
	return {"ok":true,"ready":learnt and enough and not claimed,"claimed":claimed,"learned":learnt,"pet_level":int(pet.level),"uid":who.uid,"name":who.name,"points":int(account.points),"row":row.duplicate(true),"message":msg}
func cancel():q={};bound={}
func preview(p:Dictionary,k:String,a:String,l)->Dictionary:
	cancel();var v=inspect(p,k,a,l)
	if not v.ok or not v.ready:return no(v.message)
	serial+=1;bound=p;q={"token":serial,"key":k,"a":a,"v":v,"before":p.duplicate(true)}
	return {"ok":true,"token":serial,"message":"确认将1点可分配点数记在%s名下？不扣货币，不改出生属性。"%v.name}
func submit(p:Dictionary,token:int,l,writer:Callable)->Dictionary:
	if q.is_empty() or q.token!=token or not is_same(p,bound) or not writer.is_valid():return no("请重新预览，尚未发点。")
	var draft=q;cancel()
	if p!=draft.before or not current(true) or inspect(p,draft.key,draft.a,l)!=draft.v:return no("个体、来源、学习状态或领奖资格改变，未写入。")
	var row=rows[draft.a];var c=p.duplicate(true);var pet=c.pets[draft.key];var account=reserve(pet,c)
	account.claims[draft.a]={"skill":row.skill,"fingerprint":row.fp,"book_ticket":pet[B.MARK][row.book],"points":row.points,"level":int(pet.level)}
	account.points=int(account.points)+row.points;pet[FIELD]=account
	if reserve(pet,c).is_empty():return no("候选成就凭据校验失败。")
	var saved=writer.call(c);if not saved is Dictionary or not saved.get("ok",false):return no("存档写入失败，未发点。")
	p.assign(c);return {"ok":true,"points":account.points,"message":"%s获得1点幻兽可分配点数。"%draft.v.name}
