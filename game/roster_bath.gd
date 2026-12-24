extends RefCounted
## A wash is one all-or-nothing transaction over actual roster individuals. It never invents dirt.
const Role=preload("res://game/role_creation.gd")
const Keeper=preload("res://game/city_pet_keeper.gd")
const Source=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const FIELD="local_hygiene_v1";const RECEIPT="local_roster_bath_v1";const RULE="res://rules/roster_bath.json";const OVER="user://roster_bath.local.json";const COIN=10000
var source="";var birth;var onsite=false;var anchor=false;var serial=0;var ticket={};var bound={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
const JOURNAL="local_roster_bath_price_history_v1"
static func local_cost(divisor:int)->int:return ceili(float(COIN)/float(divisor))
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!="kx.roster-bath/1":return {}
	var d=DirAccess.open("user://");if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>512:return {}
		var raw=f.get_as_text();var o=JSON.parse_string(raw)
		if not o is Dictionary or o.is_empty() or o.size()>2:return {}
		for k in o:
			if k not in ["allow_offsite_test_counter","original_coins_per_local_coin"] or raw.count('"'+str(k)+'"')!=1:return {}
			c[k]=o[k]
	if not c.get("allow_offsite_test_counter") is bool or not Role._exact_int(c.get("original_coins_per_local_coin"),1,10000):return {}
	return c
static func npc_identity(path:String)->bool:
	if path=="":return false
	var r=Source.new();r.open(path);var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var mark=Keeper.section(r,c,"ini/MapFlagNPC.ini","4189");var nav=Keeper.section(r,c,"ini/MapDestination.ini","幻兽洗澡")
	if mark.get("mapid")!="1000" or mark.get("pos")!="253,218" or not str(mark.get("Tips","")).contains("清洁幻兽") or nav.get("mapid")!="1000" or nav.get("npcid")!="4189" or nav.get("pos")!="256,218" or Keeper.section(r,c,"ini/NpcID.dat","4189").get("Nickname")!="陶莎莎" or str(Keeper.section(r,c,"ini/GameMap.dat","1000").get("File","")).to_lower()!="map/map/centercity03.dmap":return false
	var raw=r._bytes("ini/StrRes.ini",4*1024*1024);if raw.is_empty() or raw.has(0):return false
	var hit={};for ln in raw.get_string_from_ascii().split("\n",false):
		var key=ln.get_slice("=",0)
		if key in ["258134","258135","258136"]:
			if hit.has(key):return false
			hit[key]=ln.substr(ln.find("=")+1).strip_edges()
	# Check the original byte sequences under the source's GBK encoding; support UTF-8 too.
	for item in [["258134","金币不足","bdf0b1d2b2bbd7e3"],["258135","1万金币","31cdf2bdf0b1d2"],["258135","幻兽栏中所有幻兽的清洁度清0","bbc3cadec0b8d6d0cbf9d3d0bbc3cadeb5c4c7e5bde0b6c8c7e530"]]:
		var v=str(hit.get(item[0],""))
		if not v.contains(item[1].to_utf8_buffer().get_string_from_ascii()) and not v.contains(item[2].hex_decode().get_string_from_ascii()):return false
	return hit.get("258136")=="Wash_Pet_Npc:MapID:1000 PosX:256 PosY:218"
static func at_npc(w:Dictionary,talk:bool)->bool:
	return talk and w.get("map")=="centercity03" and w.get("external")==true and w.get("poi_domain")=="1000" and w.get("poi_npc_id")=="4189" and w.get("poi_cell")==[253,218]
func open(path:String,ledger,world:Dictionary={},talk:bool=false):
	source=path;birth=ledger;anchor=npc_identity(path);onsite=at_npc(world,talk);cancel()
func access(entry:String)->bool:
	var c=config();return anchor and not c.is_empty() and ((entry=="npc" and onsite) or (entry=="offsite" and c.allow_offsite_test_counter))
static func row(pet:Dictionary)->Dictionary:
	var uid=str(pet.get("birth6",{}).get("uid","")) if pet.get("birth6") is Dictionary else ""
	if not pet.has(FIELD):return {"ok":true,"known":false,"uid":uid,"text":"未记录"}
	var x=pet[FIELD]
	if not x is Dictionary or x.size()!=4 or not Role._exact_int(x.get("v"),1,1) or uid=="" or x.get("uid")!=uid or not Role._exact_int(x.get("value"),0,0) or not Role._exact_int(x.get("batch"),1,100000000):return no("清洁记录与个体不一致")
	return {"ok":true,"known":true,"uid":uid,"text":"焕然一新 · 0"}
static func price_row_ok(a,expected:int)->bool:
	return a is Array and a.size()==5 and Role._exact_int(a[0],expected,expected) and Role._exact_int(a[1],COIN,COIN) and Role._exact_int(a[2],1,COIN) and Role._exact_int(a[3],local_cost(int(a[2])),local_cost(int(a[2]))) and Role._exact_int(a[4],1,64)
static func last(p:Dictionary)->Dictionary:
	if not p.has(RECEIPT):return no("收费明细缺少前置收据。") if p.has(JOURNAL) else {"ok":true,"n":0,"history":[]}
	var t=p[RECEIPT];if not t is Dictionary or not Role._exact_int(t.get("v"),1,2) or not Role._exact_int(t.get("n"),1,100000000) or t.get("npc")!="4189" or not t.get("uids") is Array or t.uids.is_empty() or t.uids.size()>64:return no("上次收费收据不完整。")
	var seen={};for id in t.uids:
		if not id is String or id.strip_edges()=="" or id.length()>160 or seen.has(id):return no("上次清洁个体记录异常。")
		seen[id]=true
	if int(t.v)==1:
		if p.has(JOURNAL) or t.size()!=5 or not Role._exact_int(t.get("paid"),COIN,COIN):return no("旧版收费记录不完整。")
		return {"ok":true,"n":int(t.n),"history":[[int(t.n),COIN,1,COIN,t.uids.size()]]}
	var hist=p.get(JOURNAL);if t.size()!=7 or not hist is Array or hist.is_empty() or hist.size()>4096 or not Role._exact_int(t.get("original"),COIN,COIN) or not Role._exact_int(t.get("divisor"),1,COIN) or not Role._exact_int(t.get("paid"),local_cost(int(t.divisor)),local_cost(int(t.divisor))):return no("收费原价或实扣明细异常。")
	var start=int(t.n)-hist.size()+1
	if start<1:return no("收费明细序号异常。")
	for i in hist.size():
		if not price_row_ok(hist[i],start+i):return no("收费明细不完整。")
	var tail=hist.back()
	if int(tail[0])!=int(t.n) or int(tail[2])!=int(t.divisor) or int(tail[3])!=int(t.paid) or int(tail[4])!=t.uids.size():return no("收费凭证与最新一笔不符。")
	return {"ok":true,"n":int(t.n),"history":hist}
func batch(p:Dictionary)->Dictionary:
	var hist=last(p);if not hist.ok:return hist
	if Role.get_role(p).is_empty() or birth==null or not p.get("pets") is Dictionary or p.pets.is_empty() or p.pets.size()>64:return no("没有可核对的正式随身幻兽栏。")
	var result=[];var seen={};var change=false;var keys=p.pets.keys();keys.sort()
	for k in keys:
		var pet=p.pets[k]
		if not k is String or not pet is Dictionary:return no("随身栏不完整，不收费用。")
		var b=birth.inspect(pet);if not b.ok:return no("随身栏存在未核实出生的个体，保留旧数据，不整队扣款。")
		var uid=str(b.uid);var why=Custody.conflict(p,k,uid,"roster",k)
		if why!="" or seen.has(uid):return no(why if why!="" else "随身存在重复个体。")
		seen[uid]=true;var val=row(pet);if not val.ok or (val.known and int(pet[FIELD].batch)>hist.n):return no("历史清洁数据异常，不改任何个体。")
		change=change or not val.known
		result.append({"key":k,"uid":uid,"name":str(pet.get("name","")),"known":val.known})
	return {"ok":true,"n":hist.n,"rows":result,"change":change}
func quote(p:Dictionary,entry:String)->Dictionary:
	cancel()
	if not access(entry):return no("需到仙隐城陶莎莎处；异地代办默认关闭。")
	var q=batch(p);if not q.ok:return q
	if not q.change:return no("随身幻兽已全部核实焕然一新，不重复收费。")
	var c=config();if c.is_empty():return no("费用参数无效。")
	var rate=int(c.original_coins_per_local_coin);var fee=local_cost(rate)
	if not Role._exact_int(p.get("gold"),fee,2100000000):return no("普通币不足%d，未清洁也未扣费。"%fee)
	if q.n>=100000000 or last(p).history.size()>=4096:return no("本机收据序号已满，不能覆盖旧记录。")
	serial+=1;bound=p;ticket={"token":serial,"entry":entry,"rows":q.rows,"n":q.n+1,"before":p.duplicate(true),"fee":fee,"rate":rate}
	return {"ok":true,"token":serial,"rows":q.rows,"message":"原价10000金币；本机 %d:1，实付%d普通币，为当前随身%d只幻兽清洁。确认付款？"%[rate,fee,q.rows.size()]}
func cancel():ticket={};bound={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if ticket.is_empty() or ticket.token!=token or not is_same(p,bound) or not writer.is_valid():return no("没有有效确认，不扣钱。")
	var t=ticket;cancel();if p!=t.before or not npc_identity(source) or not access(t.entry):return no("角色、柜台或配置已变化；请重新确认。")
	var newcfg=config();if newcfg.is_empty() or int(newcfg.original_coins_per_local_coin)!=t.rate:return no("报价后本机折算已变，请重新确认。")
	var q=batch(p);if not q.ok or not q.change or q.rows!=t.rows or q.n+1!=t.n or not Role._exact_int(p.get("gold"),int(t.fee),2100000000):return no("随身名单、状态或余额已变，不扣钱。")
	var d=p.duplicate(true);var ids=[]
	for a in t.rows:
		d.pets[a.key][FIELD]={"v":1,"uid":a.uid,"value":0,"batch":t.n};ids.append(a.uid)
	var history=last(p).history.duplicate(true);history.append([t.n,COIN,t.rate,t.fee,ids.size()]);d[JOURNAL]=history
	d.gold=int(p.gold)-int(t.fee);d[RECEIPT]={"v":2,"n":t.n,"paid":t.fee,"original":COIN,"divisor":t.rate,"npc":"4189","uids":ids}
	var out=writer.call(d);if not out is Dictionary or not out.get("ok",false):return no("保存失败，未扣费亦未清洁。")
	p.assign(d);return {"ok":true,"message":"随身的%d只幻兽已清洁，清洁度归0；实付%d普通币。"%[ids.size(),t.fee]}
