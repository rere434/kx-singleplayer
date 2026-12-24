extends RefCounted
## Only the ordinary Water Crystal parcel. NEVER applies to a high-level, 20★, 100k or gift variant.
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const BOX="2001250"
const SPEC="109900"
const EGG="10109900"
const LOOK="418"
const PRICE=27
const NAME="水晶儿"
const KEY="local_crystal_parcel_v1"
const LOCAL="user://crystal_donor.local.json"
const BASE="res://rules/crystal_donor.json"
static func enabled()->bool:
	var d=DirAccess.open("user://");var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.get("schema")!="kx.crystal-donor/1" or d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return false
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>1024:return false
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary or q.size()!=1 or not q.get("allow_reviewed_egg") is bool:return false
		b.allow_reviewed_egg=q.allow_reviewed_egg
	return b.get("allow_reviewed_egg")==true
static func no(s):return {"ok":false,"message":s}
static func make_binding(mapping,dups,bad,rows,facts,listing,peer:String,egg_name_count:int,syn:String)->String:
	var f=facts.get(EGG,{});var r=rows.get(BOX,{})
	if egg_name_count!=1 or dups.has(BOX) or bad.has(BOX) or Array(mapping.get(BOX,[]))!=[BOX,"1",SPEC] or f.get("type_id")!=SPEC or f.get("look")!=LOOK or f.get("name")!=NAME or listing.get(EGG)!=[NAME,EGG,"27"] or r.get("szName")!="水晶儿蛋宠礼包" or r.get("strTypeDesc")!=r.szName or r.get("uIDAction")!="3000272" or r.get("uEmoneyPrice")!="27" or r.get("uAmountLimit")!="1":return ""
	for k in ["uGodBillPrice","uPrice","ucUseRule","ucPackNumLimit","unMonopoly","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unReqStatus"]:
		if r.get(k)!="0":return ""
	for word in ["打开后获得一只水晶儿幻兽蛋","可以给所有宠物做副宠","内丹修行","孵化器"]:
		if not r.strDesc.contains(word):return ""
	var same=[]
	for l in peer.split("\n",false):
		var v=l.strip_edges().replace("\t"," ").split(" ",false)
		if v.size()>0 and (v[0]==SPEC or (v.size()>1 and v[1]==NAME)):same.append(Array(v))
	if same!=[[SPEC,NAME,"27","5400000","2"]]:return ""
	for l in syn.split("\n",false):
		var v=l.strip_edges().replace("\t"," ").split(" ",false)
		if v.size()>0 and (v[0]==SPEC or (v.size()>3 and v[3]==EGG)) and (v.size()!=4 or v[0]!=SPEC or v[3]!=EGG):return ""
	return JSON.stringify([mapping[BOX],r,f.fingerprint,listing[EGG],same],"",true).sha256_text()
static func shelf(svc)->bool:
	var r=svc.goods.get(BOX,{})
	return r.get("price")==27 and r.get("szName")=="水晶儿蛋宠礼包" and r.get("list")==[{"cat":"101","flags":1,"old":0},{"cat":"304","flags":16,"old":0}]
static func account(p:Dictionary,binding:String,w:Dictionary)->Dictionary:
	var o=Rest.owner(p)
	if o=="" or not p.get("inventory") is Dictionary or w.is_empty():return {}
	var val=p.get(KEY,{"owner":o,"receipts":[]})
	if not val is Dictionary or val.size()!=2 or val.get("owner")!=o or not val.get("receipts") is Array or val.receipts.size()>10000:return {}
	if val.receipts.is_empty():return val.duplicate(true) if not p.has(KEY) else {}
	if binding.length()!=64 or int(w.spent)<val.receipts.size()*PRICE:return {}
	var prev=0;var ids={};var prior_t=0
	for r in val.receipts:
		if not r is Dictionary or r.size()!=6 or r.get("binding")!=binding or r.get("id")!=BOX or r.get("price")!=PRICE or not Role._exact_int(r.get("serial"),prev+1,int(w.count)) or not Role._exact_int(r.get("time"),maxi(prior_t,1),int(w.last)) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number() or ids.has(r.uid):return {}
		if int(r.serial)==int(w.count):
			for k in ["uid","id","price","time","serial"]:
				if w.purchase.get(k)!=r.get(k):return {}
		prev=int(r.serial);prior_t=int(r.time);ids[r.uid]=true
	return val.duplicate(true)
static func next_uid(p:Dictionary,egg:String)->String:
	if egg!=EGG or not p.get(KEY,{}) is Dictionary or not p.get("local_native_egg_packages",{}) is Dictionary:return ""
	var started=p.get("local_native_egg_packages",{}).get("started",{})
	if not started is Dictionary or not Role._exact_int(started.get(egg,0),0,10000):return ""
	var rs=p.get(KEY,{}).get("receipts",[]);var i=int(started.get(egg,0));return str(rs[i].get("uid","")) if rs is Array and i>=0 and i<rs.size() and rs[i] is Dictionary else ""
static func witness(p:Dictionary,egg:String,serial:int)->String:
	if egg!=EGG or not p.get(KEY,{}) is Dictionary or not p.get("local_native_egg_packages",{}) is Dictionary:return ""
	var rs=p.get(KEY,{}).get("receipts",[]);var jobs=p.get("local_native_egg_packages",{}).get("receipts",{});var n=0
	if not rs is Array or not jobs is Dictionary or not jobs.get(str(serial),{}) is Dictionary or jobs.get(str(serial),{}).get("egg")!=EGG:return ""
	for k in jobs:
		if not str(k).is_valid_int() or not jobs[k] is Dictionary:return ""
		if int(k)<serial and jobs[k].get("egg")==EGG:n+=1
	return str(rs[n].get("uid","")) if n<rs.size() and rs[n] is Dictionary else ""
static func can_buy(p:Dictionary,svc,eggs,deep:bool)->Dictionary:
	var w=svc.ledger(p);var h=load("res://game/egg_hatch.gd").rules()
	if not h.get("enabled",false):return no("本机孵化未启用，不能购买没有消费入口的蛋包。")
	if not enabled() or not shelf(svc) or eggs==null or eggs.crystal_binding=="" or not eggs.fresh(deep):return no("普通水晶儿：本机多源复核桥未就绪或已关闭。")
	var a=account(p,eggs.crystal_binding,w)
	if a.is_empty() or a.receipts.size()>=10000 or eggs.ledger(p).is_empty() or int(p.inventory.get(BOX,0))!=0:return no("未开封包、真实持蛋或签发账不一致，先处理现有包。")
	return {"ok":true,"binding":eggs.crystal_binding}
static func issue(p:Dictionary,svc,eggs,w:Dictionary)->Dictionary:
	var a=account(p,eggs.crystal_binding,svc.ledger(p))
	if a.is_empty() or w.purchase.get("id")!=BOX or w.purchase.get("price")!=PRICE or int(w.balance)!=int(svc.ledger(p).balance)-PRICE or not enabled():return no("原价27、收据或本机桥变化。")
	var r=w.purchase.duplicate(true);r.binding=eggs.crystal_binding;a.receipts.append(r)
	var c=p.duplicate(true);c[svc.KEY]=w;c[KEY]=a;c.inventory[BOX]=1
	if eggs.ledger(c).is_empty():return no("普通水晶儿包与持有记录未能核实。")
	return {"ok":true,"profile":c}
