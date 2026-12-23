extends RefCounted
## Historical ordinary-win opportunity; original verified Boss identity, explicit local probability/formation/reward.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Native=preload("res://game/source_encounters.gd")
const Fields=preload("res://game/field_encounters.gd")
const Sim=preload("res://game/battle_sim.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const XP=preload("res://game/experience_progression.gd")
const CFG="res://rules/local_world_boss.json"
const LOCAL="user://local_world_boss.local.json"
const KEY="local_world_boss"
const BOSS="25189"
const TYPE="841100"
const LOOK="101"
const NAME="烟魔老道"
const STATS=["hp","mp","atk","def","spd"]
static var cached_model
var source=""
var reader=Reader.new()
var settings={}
var signature=""
var stamps={}
var why=""
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.local-world-boss/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool:return {}
	for q in [["chance_bp",0,10000],["daily_limit",1,20],["min_wins",1,10000],["reward_xp",1,100000]]:
		if not Role._exact_int(b.get(q[0]),q[1],q[2]):return {}
		b[q[0]]=int(b[q[0]])
	if not stat_ok(b.get("boss_stats")):return {}
	for k in STATS:b.boss_stats[k]=int(b.boss_stats[k])
	return b
static func stat_ok(d)->bool:
	if not d is Dictionary or d.size()!=STATS.size():return false
	for k in STATS:
		if not Role._exact_int(d.get(k),1,100000):return false
	return true
func no(s:String)->bool:why=s;signature="";return false
func textfile(rel:String,cap:int)->String:
	var p=reader.locate(rel);var b=reader._bytes(rel,cap)
	if p=="" or b.is_empty() or b.find(0)>=0:return ""
	var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	stamps[p]=FileAccess.get_sha256(p)
	return codec._decode(b,codec._utf8_probe(b))
func prepare(root:String)->bool:
	source=root;reader.open(root);stamps={};signature="";settings=config()
	if settings.is_empty() or not settings.enabled:return no("本机原Boss挑战关闭或规则无效。")
	var seal=textfile("ini/Seal.ini",4*1024*1024)
	var monster=textfile("ini/monstertype.ini",4*1024*1024)
	var species=textfile("ini/EudemonType.ini",4*1024*1024)
	if seal=="" or monster=="" or species=="":return no("缺原Boss名录、原怪物或物种表。")
	var sec="";var ids=[]
	for line in seal.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty():continue
		if a[0].begins_with("["):sec=a[0]
		elif sec=="[Boss]" and a[0]==BOSS:ids.append(a)
	if ids.size()!=1:return no("原封印Boss名单没有唯一25189。")
	var monsters=[];var pets=[]
	for line in monster.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()>=3 and a[0]==BOSS:monsters.append(a)
	for line in species.split("\n",false):
		var a=line.strip_edges().split("\t",true)
		if a.size()>81 and a[0]==TYPE:pets.append(a)
	if monsters.size()!=1 or monsters[0][1]!=NAME or monsters[0][2]!=TYPE or pets.size()!=1 or pets[0][1]!=NAME or pets[0][79]!=LOOK or pets[0][80]!=LOOK:return no("原Boss键/物种/双外观链接不吻合。")
	var probe=Native.new();probe._codec.root_path=root
	var native=probe._check_model(LOOK)
	if not native.ok:return no("原Boss动作或原贴图未核："+str(native.message))
	for n in ["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]:
		var p=reader.locate("c3/monster/"+LOOK+"/"+n)
		if p=="":return no("原Boss必须动作实体缺失。")
		stamps[p]=FileAccess.get_sha256(p)
	var pot=Potion.new()
	if not pot.prepare(root):return no("原奖励药水未接："+pot.why)
	stamps.merge(pot.stamps)
	# Bind exact Boss/physical source and actual known reward identity, not entire unrelated package.
	var assets={}
	for p in stamps:
		if p.to_lower().contains("/c3/monster/"):assets[p.get_file()]=stamps[p]
	signature=JSON.stringify([Array(ids[0]),Array(monsters[0]),Array(pets[0]),assets,pot.signature]).sha256_text()
	why="原封印Boss "+NAME+"（25189 / 841100 / 101）与原动作已核；当前随机名单、战斗数据及队形未证，用独立本机参数。"
	return true
func fresh()->bool:
	if signature=="" or config()!=settings:return false
	for f in stamps:
		if FileAccess.get_sha256(f)!=stamps[f]:return false
	return true
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}
static func day()->String:return Time.get_date_string_from_system(false)
static func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="":return {}
	if not p.has(KEY):return {"schema":1,"owner":owner,"day":day(),"offered":0,"ticket":{}}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=1 or d.get("owner")!=owner or not d.get("day") is String or d.day.length()!=10 or d.day>day() or not Role._exact_int(d.get("offered"),0,20) or not d.get("ticket") is Dictionary:return {}
	var k=d.ticket
	if not k.is_empty():
		if k.size()!=10 or k.get("state") not in ["offered","engaged","spent","won"] or not k.get("id") is String or k.id.length()!=64 or not k.id.is_valid_hex_number() or not k.get("parent") is String or k.parent=="" or k.parent.length()>240 or not p.get("claimed") is Array or not k.parent in p.claimed or not k.get("source") is String or k.source.length()!=64 or not k.source.is_valid_hex_number() or not k.get("map") in Fields.MAPS or not k.get("companion") in Fields.CANON or not stat_ok(k.get("stats")) or not Role._exact_int(k.get("reward"),1,100000) or not Role._exact_int(k.get("paid"),0,int(k.reward)) or not Role._exact_int(k.get("created"),1,Rest.MAX_TIME):return {}
		if k.state!="won" and k.paid!=0:return {}
	return d.duplicate(true)
static func roll(receipt:String,who:String)->int:return int((receipt+"|"+who+"|boss-opportunity").sha256_text().left(8).hex_to_int()%10000)
## Part of the one existing ordinary reward write. Retry uses the same roll, never adds another reward or victory.
static func offer(before:Dictionary,candidate:Dictionary,snap:Dictionary,root:String,map:String,allowed:bool,field_catalog)->bool:
	if not allowed or snap.get("result")!="win" or not snap.get("battle_id") is String or snap.battle_id=="" or snap.battle_id in before.get("claimed",[]) or not snap.battle_id in candidate.get("claimed",[]) or int(candidate.wins)!=int(before.wins)+1 or field_catalog==null or field_catalog.root_path!=root:return false
	var cfg=config()
	if cfg.is_empty() or not cfg.enabled or candidate.wins<cfg.min_wins or roll(snap.battle_id,Rest.owner(before))>=cfg.chance_bp:return false
	var d=ledger(before)
	if d.is_empty() or (not d.ticket.is_empty() and d.ticket.state in ["offered","engaged"]):return false
	if d.day!=day():d.day=day();d.offered=0
	if int(d.offered)>=int(cfg.daily_limit):return false
	if cached_model==null or cached_model.source!=root or not cached_model.fresh():
		cached_model=load("res://game/local_world_boss.gd").new()
		if not cached_model.prepare(root):return false
	var row=field_catalog.inspect(map,false)
	if not row.ok or row.types.size()!=2:return false
	var token=Crypto.new().generate_random_bytes(32).hex_encode()
	d.ticket={"id":token,"parent":snap.battle_id,"source":cached_model.signature,"map":map,"companion":row.types[1],"stats":cfg.boss_stats.duplicate(true),"reward":cfg.reward_xp,"created":Rest.now(),"state":"offered","paid":0}
	d.offered+=1;candidate[KEY]=d
	return true
func admit(p:Dictionary,map:String)->Dictionary:
	if not fresh():return fail("原Boss/药水/本机规则未核或改变。")
	var d=ledger(p)
	if d.is_empty() or d.ticket.is_empty() or d.ticket.state not in ["offered","engaged"] or d.ticket.source!=signature or d.ticket.map!=map:return fail("没有此图的合法原Boss挑战机会。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(Potion.ID,0),0,98):return fail("原小瓶药水已满原一叠或背包不符，先使用。")
	return {"ok":true,"ledger":d,"ticket":d.ticket}
func battle(base,p:Dictionary,fields,map:String)->Dictionary:
	var q=admit(p,map)
	if not q.ok:return q
	var k=q.ticket;var row=fields.inspect(map,false)
	if not row.ok or row.types[1]!=k.companion:return fail("当前原普通陪衬敌资料与领取时不同。")
	var check=fields.make_battle(base,p,map,int(k.id.left(8).hex_to_int()%2147483000),false)
	if not check.ok:return check
	var book=check.sim.book;var a=book.encounter.units[4]
	a.name=NAME;a.source_type=TYPE;a.source_appearance="monster_"+LOOK;a.skills=[]
	for key in STATS:a[key]=int(k.stats[key])
	book.encounter.enemy_auto[a.id]=["attack"]
	var errors=book._validate_encounter(book.encounter,book.catalog)
	if not errors.is_empty():return fail("原Boss本机编排未过检："+str(errors))
	var sim=Sim.new().setup(book);sim.start(p.duplicate(true),int(k.id.left(8).hex_to_int()%2147483000));sim.battle_id="local-original-boss/"+k.id
	var avatars={};for id in sim.units:avatars[id]=sim.units[id].source_appearance
	var after=p.duplicate(true);q.ledger.ticket.state="engaged";after[KEY]=q.ledger
	return {"ok":true,"profile":after,"sim":sim,"avatars":avatars,"ticket":k}
func settle(p:Dictionary,snap:Dictionary,ticket:String,legacy:int)->Dictionary:
	if not fresh():return fail("原Boss或药水资料已变化，成果尚未领取。")
	var d=ledger(p)
	if d.is_empty() or d.ticket.is_empty() or d.ticket.state!="engaged" or d.ticket.id!=ticket or d.ticket.source!=signature or snap.get("battle_id")!="local-original-boss/"+ticket or snap.get("result")!="win" or not snap.get("units") is Array:return fail("独立Boss胜票未核或已领。")
	var found=false
	for u in snap.units:
		if u is Dictionary and u.get("id")=="enemy1" and u.get("source_type")==TYPE and u.get("source_appearance")=="monster_"+LOOK and int(u.get("hp",1))<=0:found=true
	if not found or not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(Potion.ID,0),0,98):return fail("没有真正击败原Boss或背包不符。")
	var out=p.duplicate(true)
	var xp=XP.apply_hero(out,int(d.ticket.reward),legacy,250 if p.has(XP.KEY) else 1000000)
	if not xp.ok:return xp
	d.ticket.state="won";d.ticket.paid=int(xp.accepted);out[KEY]=d
	out.inventory[Potion.ID]=int(out.inventory.get(Potion.ID,0))+1
	return {"ok":true,"profile":out,"xp":int(xp.accepted),"message":"本机原Boss胜利：人物经验 +%d、原小瓶双倍经验药水 ×1；不再发普通胜场/银/宠池。"%int(xp.accepted)}
static func abandon(p:Dictionary,id:String)->Dictionary:
	var d=ledger(p)
	if d.is_empty() or d.ticket.is_empty() or d.ticket.id!=id or d.ticket.state not in ["engaged","offered"]:return fail("无可放弃的独立挑战票。")
	d.ticket.state="spent";var out=p.duplicate(true);out[KEY]=d
	return {"ok":true,"profile":out}
