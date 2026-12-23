extends RefCounted
## One-time personal practice commissions, not capture chances in general encounters.
const CAP=preload("res://game/capture_system.gd")
const BOOK_KEY="local_taming_contracts"
const POLICY="res://rules/taming_contracts.json"
const TYPE_LOOK={"100110":"400","401800":"480"}
const SKILL="6101360"
var birth_issuer
var cfg:Dictionary={}
var table:Dictionary={}
var unavailable:Dictionary={}
var source:=""
var pool
var book
var profile:Dictionary={}
var writer:Callable
var sim
var avatars:Dictionary={}
var target_id:=""
var token:=""
var evidence=""
var _ready=false
func _r(ok:bool,code:String,msg:String)->Dictionary:return {"ok":ok,"code":code,"message":msg}
static func _int_ok(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(v)) and float(v)==floor(float(v)) and v>=lo and v<=hi
static func battle_pet(p:Dictionary,slot:String="")->Dictionary:
	# An unknown pet cannot supply arbitrary skills, resources or actor paths via its save fields.
	var id=p.get("type_id","")
	var info=p.get("birth6",{}).get("acquired",{}) if p.get("birth6",{}) is Dictionary else {}
	var wild=p.get("origin")=="ordinary_local" and info is Dictionary and info.get("route")=="ordinary_local" and info.get("type_id")==id and str(info.get("receipt","")).begins_with("ordinary:southgate:")
	var egg=id=="100110" and p.get("origin")=="local_egg_hatch" and info is Dictionary and info.get("route")=="local_egg_hatch" and info.get("egg_item_id")=="10100110" and info.get("type_id")==id and info.get("avatar")=="monster_400" and str(info.get("receipt","")).begins_with("egg:hatched_")
	if not id is String or not TYPE_LOOK.has(id) or (not wild and not egg and (p.get("taming_contract")!=id or p.get("origin")!="local_taming_contract")) or p.get("avatar")!="monster_"+str(TYPE_LOOK[id]):return {}
	var mp=p.get("contract_mp")
	if not _int_ok(mp,1,500):return {}
	return {"name":str(p.get("name","")),"source_type":id,"source_appearance":"monster_"+str(TYPE_LOOK[id]),"skills":[SKILL],"mp":int(mp),"auto_template":"tamed_local_"+id,"id":slot}
func _cfg(c)->bool:
	if not c is Dictionary or c.get("schema")!="kx.local-taming/1" or c.get("mode")!="offline_win_then_manual_tame" or not _int_ok(c.get("minimum_level"),1,100) or not c.get("types") is Dictionary or c.types.size()!=2:return false
	for id in TYPE_LOOK:
		var t=c.types.get(id)
		if not t is Dictionary or t.get("look")!=TYPE_LOOK[id] or t.get("skill")!=SKILL or not t.get("local") is Dictionary:return false
		for key in ["name","monster_id","marker_map","marker_xy","home"]:
			if not t.get(key) is String or t[key].is_empty():return false
		for key in ["level","loyalty","base_mp","hp","atk","def","spd"]:
			var lim=int({"level":99,"loyalty":100,"base_mp":500}.get(key,5000))
			if not _int_ok(t.local.get(key),1,lim):return false
	cfg=c.duplicate(true);return true
func setup(root_path:String,cat,rb,p:Dictionary,commit_candidate:Callable)->Dictionary:
	source=root_path;pool=cat;book=rb;profile=p;writer=commit_candidate;sim=null;target_id="";token="";table.clear();unavailable.clear();_ready=false;cfg={}
	if source.is_empty() or pool==null or book==null or not writer.is_valid() or root_path.simplify_path()!=str(cat.root_path).simplify_path():return _r(false,"setup","没有本机原目录或可靠的存档写入接口。")
	if not _cfg(JSON.parse_string(FileAccess.get_file_as_string(POLICY))):return _r(false,"config","本地驯兽规则不兼容。")
	if not _valid_save(profile):return _r(false,"save","旧档或委托记录不兼容；不会覆盖。")
	var txt=pool._read("ini/MapDestination.ini",3*1024*1024)
	var cats=pool._read("ini/MapDesType.ini",256*1024)
	var correct_marker=false
	for ln in cats.split("\n"):
		if ln.strip_edges()=="13=抓蛋宠区域":correct_marker=true
	for id in cfg.types:
		var expected:Dictionary=cfg.types[id];var me:Dictionary=pool.rows.get(id,{});var marker="["+expected.name+"蛋宠乐园]"
		var active=false;var fields={};var matches=0
		for line in txt.split("\n"):
			var l=line.strip_edges()
			if l.begins_with("["):active=l==marker;matches+=1 if active else 0;continue
			if not active or not l.contains("="):continue
			var key=l.get_slice("=",0);fields[key]=l.substr(key.length()+1)
		if me.is_empty() or me.name!=expected.name or me.look!=expected.look or me.second_look!=me.look or me.actions.size()!=7 or not expected.monster_id in me.monster_ids or me.practice_skill!=SKILL or not book.catalog.skills.has(SKILL):
			unavailable[id]="缺少同名物种、指定怪物连接、七段动作或已支持源术法。";continue
		if not correct_marker or matches!=1 or fields.get("type")!="13" or fields.get("mapid")!=expected.marker_map or fields.get("pos")!=expected.marker_xy or not str(fields.get("mark","")).contains(expected.name+"蛋宠"):
			unavailable[id]="对应蛋宠乐园的原导航记录不吻合。";continue
		table[id]=expected.duplicate(true)
	_ready=table.size()==2
	return _r(_ready,"ready" if _ready else "source","仅本机委托，每种可收服一次。" if _ready else "双目标训练编队缺少已核原资料，不替换。")
func _valid_save(p:Dictionary)->bool:
	if not p.get("pets") is Dictionary or not _int_ok(p.get("level"),1,9999):return false
	if not p.has(BOOK_KEY):return true
	var state=p[BOOK_KEY]
	if not state is Dictionary or state.get("version")!=1 or not state.get("records") is Dictionary or state.records.size()>2:return false
	for id in state.records:
		var a=state.records[id]
		if not TYPE_LOOK.has(id) or not a is Dictionary or a.get("phase") not in ["won","claimed"] or not a.get("receipt") is String or not str(a.receipt).begins_with("tame-"+id+"-"):return false
		if a.phase=="claimed" and (not a.get("pet_id") is String or not str(a.pet_id).begins_with("captured_")):return false
	return true
func state(id:String)->String:
	if not _valid_save(profile):return "invalid"
	var all:Dictionary=profile.get(BOOK_KEY,{}).get("records",{})
	return str(all.get(id,{}).get("phase","new"))
func start(id:String,seed_value:int)->Dictionary:
	if not _ready or not table.has(id) or not _valid_save(profile) or not is_instance_valid(book):return _r(false,"source","未验证对应本机原件。")
	if sim!=null:return _r(false,"active","已在委托战斗中。")
	if state(id)!="new":return _r(false,"already","这个物种已有待收服或已领取记录。")
	if int(profile.level)<int(cfg.minimum_level):return _r(false,"level","未达到本机委托等级。")
	var lineup=[id,"401800" if id=="100110" else "100110"]
	var fight=pool.make_battle(book,profile,lineup,seed_value)
	if not fight.get("ok",false):return _r(false,"battle","无法用已核模型组成委托试战。")
	sim=fight.sim;avatars=fight.avatars;target_id=id;token="tame-"+id+"-"+str(int(Time.get_unix_time_from_system()*1000))+"-"+str(Time.get_ticks_usec())
	return _r(true,"started",str(table[id].name)+"委托已开战；不会结算普通战利品。")
func leave():
	sim=null;avatars={};target_id="";token=""
func _commit(next:Dictionary)->bool:
	if not writer.is_valid() or not _valid_save(next):return false
	var res=writer.call(next.duplicate(true))
	if not res is Dictionary or res.get("ok",false)!=true:return false
	profile.clear();profile.merge(next,true);return true
func record_win()->Dictionary:
	if not _ready or sim==null or target_id=="" or state(target_id)!="new" or sim.result!="win" or sim.units.enemy1.source_type!=target_id or int(sim.units.enemy1.hp)>0 or int(sim.units.enemy2.hp)>0:return _r(false,"battle","只有本委托的真实胜场可登记。")
	var next=profile.duplicate(true)
	if not next.has(BOOK_KEY):next[BOOK_KEY]={"version":1,"records":{}}
	next[BOOK_KEY].records[target_id]={"phase":"won","receipt":token}
	if not _commit(next):return _r(false,"disk","胜利尚未写入，未发笼；可重试登记。")
	var n=table[target_id].name;leave();return _r(true,"won",str(n)+"胜利已保存。点「收服入笼」可领本物种一次。")
func claim(id:String)->Dictionary:
	if not _ready or not table.has(id) or not _valid_save(profile) or state(id)!="won":return _r(false,"claim","没有该物种的待领胜场，或已领取。")
	var next=profile.duplicate(true);var c=CAP.new()
	var attached=c.attach_profile(next)
	if not attached.ok:return _r(false,"save","已有捕兽记录不兼容，未改档。")
	if next.capture.cages.size()>=int(c.cfg.local.cage_capacity):return _r(false,"full","牢笼已满；先从牢笼取宠，待领记录不会丢。")
	var a:Dictionary=table[id];var local:Dictionary=a.local;var serial=int(next.capture.serial);var kid=""
	while true:
		serial+=1;kid="captured_"+str(serial)
		if not next.capture.cages.has(kid) and not next.pets.has(kid):break
	var rec:Dictionary=next[BOOK_KEY].records[id]
	var pet={"name":a.name,"type_id":id,"avatar":"monster_"+a.look,"origin":"local_taming_contract","taming_contract":id,"level":int(local.level),"loyalty":int(local.loyalty),"total_stars":0,"contract_mp":int(local.base_mp),"attrs":{"hp":int(local.hp),"atk":int(local.atk),"def":int(local.def),"spd":int(local.spd)}}
	if birth_issuer!=null:birth_issuer.issue(next,pet,kid,"contract",str(rec.receipt))
	next.capture.cages[kid]={"pet":pet,"battle_id":rec.receipt};next.capture.serial=serial;rec.phase="claimed";rec.pet_id=kid
	if not _commit(next):return _r(false,"disk","入笼尚未写入；保留待领，未发宠。")
	var out=_r(true,"claimed",str(a.name)+"已保存到牢笼。去「牢笼」取出，再到「出征」选择空席。");out.pet_id=kid;return out
