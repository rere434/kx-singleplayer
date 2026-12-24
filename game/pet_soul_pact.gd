extends RefCounted
## Authentic single-player identity + custody. No player trade, online clock or permanent stat bonus.
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const KEY="local_pet_soul_pact_v1"
const SIGN="8000022"
const BOOK="8000023"
const NAMES={SIGN:"幻兽灵魂血契",BOOK:"血契解约书"}
const WAIT=5*86400
const MAX_ROWS=24000
const WORDS={"160300":["不允许丢弃"],"160647":["绑定血契"],"160648":["待解除"],"161286":["已签订血契"],"161342":["不可作为副幻兽"],"190041":["不能贩卖"],"210144":["不允许交易"],"250980":["摆摊出售","丢弃"],"251051":["不能交易"],"251052":["不能摆摊"],"254089":["交易、出售或者丢弃"],"254090":["解除血契"],"260267":["无法上交"],"160649":["副幻兽"],"250977":["不可交易","丢弃"],"250978":["重新签订","取消待解除"],"250979":["解除血契"],"250981":["解除灵魂血契"],"251050":["不能放生"],"215273":["不能够提交"],"1150055":["待解血契","房屋伙伴仓库"]}
static var seen={}
const ECON={"uPrice":"300000","uEmoneyPrice":"5","unMonopoly":"53","uAmountLimit":"1","ucOnSale":"1","ucPackNumLimit":"0","ucUseRule":"0","uIDAction":"0","uGodBillPrice":"0","unMedalPrice":"0","unArenaTLPrice":"0","unContributionPrice":"0","uIntegralPrice":"0","unExploitPrice":"0"}
var source=""
var birth
var pending={}
var serial=0
var owner_ref={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func valid_time(t)->bool:return Role._exact_int(t,1,Rest.MAX_TIME)
static func table_row(row:Dictionary,id:String)->bool:
	if not NAMES.has(id) or row.get("szName")!=NAMES[id] or row.get("strTypeDesc")!="增值物品":return false
	for k in ECON:
		if row.get(k)!=ECON[k]:return false
	for term in (["只有通过圣物血契解约书才能解除"] if id==SIGN else ["指定的一只幻兽","5天之后","再次使用灵魂血契","取消血契解约"]):
		if not str(row.get("strDesc","")).contains(term):return false
	return true
static func source_sig(root:String)->String:
	if not root.is_absolute_path():return ""
	var db=DB.new();db.root_path=root;var paths=[];var hashes=[]
	for entry in [["version.dat",128],["ini/StrRes.ini",4194304],["ini/sdb_tsv/ItemType.tsv",33554432]]:
		var path=db._safe_file(Array(entry[0].split("/")))
		if path=="" or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>int(entry[1]):return ""
		var sha=FileAccess.get_sha256(path);if sha.length()!=64:return ""
		paths.append(path);hashes.append(sha)
	var sig=JSON.stringify(hashes).sha256_text()
	if seen.get("sig")==sig and seen.get("paths")==paths:return sig
	if FileAccess.get_file_as_string(paths[0]).strip_edges()!="5670":return ""
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var bytes=FileAccess.get_file_as_bytes(paths[1]);var utf=db._utf8_probe(bytes);var got={};var start=0
	while start<bytes.size():
		var end=bytes.find(10,start);if end<0:end=bytes.size()
		var eq=bytes.find(61,start)
		if eq>start and eq<end and eq-start in [6,7]:
			var id=bytes.slice(start,eq).get_string_from_ascii()
			if WORDS.has(id):
				if got.has(id):return ""
				var line=db._decode(bytes.slice(eq+1,end),utf)
				for kw in WORDS[id]:
					if not line.contains(kw):return ""
				got[id]=true
		start=end+1
	if got.size()!=WORDS.size():return ""
	var f=FileAccess.open(paths[2],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").split("\t");var ids={}
	if cols[0]!="uID":return ""
	while f.get_position()<f.get_length():
		var s=f.get_line();var id=s.get_slice("\t",0)
		if not NAMES.has(id):continue
		var a=s.split("\t");var r={}
		if ids.has(id) or a.size()!=cols.size():return ""
		for i in cols.size():
			if r.has(cols[i]):return ""
			r[cols[i]]=a[i]
		if not table_row(r,id):return ""
		ids[id]=true
	if ids.size()!=2:return ""
	seen={"sig":sig,"paths":paths};return sig
static func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"v":1,"owner":owner,"events":[]})
	if not d is Dictionary or d.size()!=3 or d.get("v")!=1 or d.get("owner")!=owner or not d.get("events") is Array or d.events.size()>MAX_ROWS:return {}
	var held={SIGN:0,BOOK:0};var states={};var last=0
	for e in d.events:
		if not e is Dictionary or e.size()!=7 or not valid_time(e.get("t")) or int(e.t)<last or not e.get("op") is String or not e.get("item") is String or not e.get("uid") is String or not e.get("type") is String or not Role._exact_int(e.get("cost"),0,1000000) or not e.get("src") is String or e.src.length()!=64 or not e.src.is_valid_hex_number():return {}
		last=int(e.t)
		if e.op=="buy":
			if not NAMES.has(e.item) or e.uid!="" or e.type!="" or e.cost<1 or held[e.item]!=0:return {}
			held[e.item]=1;continue
		if e.uid.is_empty() or e.uid.length()>160 or not e.type.is_valid_int() or e.cost!=0:return {}
		var st=states.get(e.uid,{"state":"free","due":0,"type":e.type})
		if st.type!=e.type:return {}
		if e.op=="mature":
			if e.item!="" or st.state!="pending" or last<int(st.due):return {}
			st.state="free";st.due=0
		else:
			if not NAMES.has(e.item) or held[e.item]!=1:return {}
			match e.op:
				"sign":
					if e.item!=SIGN or st.state!="free":return {}
					st.state="bound";st.due=0
				"release":
					if e.item!=BOOK or st.state!="bound" or last+WAIT>Rest.MAX_TIME:return {}
					st.state="pending";st.due=last+WAIT
				"renew":
					if e.item!=SIGN or st.state!="pending" or last>=int(st.due):return {}
					st.state="bound";st.due=0
				_:return {}
			held[e.item]=0
		states[e.uid]=st
	for id in NAMES:
		if not Role._exact_int(p.inventory.get(id,0),0,1) or int(p.inventory.get(id,0))!=held[id]:return {}
	return {"held":held,"states":states,"last":last,"data":d}
static func protection(p:Dictionary,pet)->String:
	if not p.has(KEY):return ""
	var h=ledger(p)
	if h.is_empty():return "血契账目不完整，无法安全移走个体。"
	if not pet is Dictionary or not pet.get("birth6",{}) is Dictionary:return "出生身份不明，无法核对血契。"
	var uid=pet.get("birth6",{}).get("uid","");var s=h.states.get(uid,{})
	if not s.is_empty() and (s.type!=str(pet.get("type_id","")) or s.state!="free"):return "该个体已签血契或仍在五日待解期，不允许此操作。"
	return ""
static func event(op:String,item:String,uid:String,type:String,cost:int,t:int,sig:String)->Dictionary:return {"op":op,"item":item,"uid":uid,"type":type,"cost":cost,"t":t,"src":sig}
static func buy_candidate(p:Dictionary,id:String,cost:int,sig:String)->Dictionary:
	var h=ledger(p);var t=Rest.now()
	if not NAMES.has(id) or sig=="" or h.is_empty() or h.data.events.size()>=MAX_ROWS or t<h.last or not valid_time(t) or h.held[id]!=0 or not Role._exact_int(cost,1,1000000) or not Role._exact_int(p.get("gold"),cost,1000000000):return no("正式人物、原物品、库存、资金或时间未能核对。")
	var x=p.duplicate(true);x.gold=int(x.gold)-cost;x.inventory[id]=1;x[KEY]=h.data.duplicate(true);x[KEY].events.append(event("buy",id,"","",cost,t,sig))
	return {"ok":true,"after":x} if not ledger(x).is_empty() else no("购买校验失败。")
static func next_due(p:Dictionary)->int:
	var h=ledger(p);var first=0
	for s in h.get("states",{}).values():
		if s.state=="pending" and (first==0 or int(s.due)<first):first=int(s.due)
	return first
static func matured(p:Dictionary,t:int)->Dictionary:
	if not p.has(KEY) or not valid_time(t):return {}
	var h=ledger(p)
	if h.is_empty() or t<h.last:return {}
	var exp=[]
	for uid in h.states:
		var s=h.states[uid]
		if s.state=="pending" and t>=int(s.due):exp.append(uid)
	if exp.is_empty() or exp.size()+h.data.events.size()>MAX_ROWS:return {}
	var x=p.duplicate(true);var d=x[KEY]
	for uid in exp:
		var sig=""
		for i in range(d.events.size()-1,-1,-1):
			if d.events[i].uid==uid and d.events[i].op=="release":sig=d.events[i].src;break
		d.events.append(event("mature","",uid,h.states[uid].type,0,t,sig))
	return x if not ledger(x).is_empty() else {}
static func settle(p:Dictionary,writer:Callable)->bool:
	if not writer.is_valid():return false
	var x=matured(p,Rest.now());if x.is_empty():return false
	var r=writer.call(x)
	if r is Dictionary and r.get("ok")==true:p.assign(x);return true
	return false
func check(p:Dictionary,key:String,item:String,deep:=true)->Dictionary:
	var h=ledger(p);var sig=source_sig(source) if deep else str(seen.get("sig",""))
	if not NAMES.has(item) or sig=="" or h.is_empty() or int(h.held[item])!=1 or h.data.events.size()>=MAX_ROWS or birth==null or birth.root_path!=source or p.get("pet_individual_schema")!=birth.SCHEMA:return no("需原版资料、本人从原杂货商实际购买的一份且可核对来源的道具。")
	var pet=p.get("pets",{}).get(key,{});var b=birth.inspect(pet)
	if not b.get("ok",false) or Custody.conflict(p,key,str(b.uid),"roster",key)!="":return no("仅能选择本人名册中唯一、已核出生记录的幻兽。")
	var s=h.states.get(b.uid,{"state":"free","due":0,"type":str(pet.type_id)});var t=Rest.now()
	if not valid_time(t) or t<h.last or s.type!=str(pet.type_id):return no("时间回退或物种身份不符，保留道具与旧约。")
	var op="sign" if item==SIGN and s.state=="free" else ("renew" if item==SIGN and s.state=="pending" and t<int(s.due) else ("release" if item==BOOK and s.state=="bound" else ""))
	if op=="" or (op=="release" and t+WAIT>Rest.MAX_TIME):return no("当前契约状态不能执行；道具未用。")
	return {"ok":true,"op":op,"item":item,"uid":b.uid,"key":key,"type":str(pet.type_id),"fp":b.rule_fingerprint,"serial":h.data.events.size(),"owner":h.data.owner,"source":sig,"message":{"sign":"签订后不能作为副宠或存入房屋宠仓；属性不变。","release":"解约书消耗一份，五整天后自动解除；等待期间仍受保护。","renew":"重新使用一份灵魂血契，取消待解除，不退回上一份解约书。"}[op]}
func cancel():pending={};owner_ref={}
func quote(p:Dictionary,key:String,item:String)->Dictionary:
	cancel();var r=check(p,key,item);if not r.ok:return r
	serial+=1;pending=r.duplicate(true);owner_ref=p;var out=r.duplicate(true);out.token=serial;return out
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	var q=pending;var same=is_same(owner_ref,p);cancel()
	if q.is_empty() or token!=serial or not same or not writer.is_valid() or check(p,q.key,q.item)!=q:return no("报价失效或个体/库存/时间/资料变化；未消耗。")
	var t=Rest.now();var h=ledger(p);var x=p.duplicate(true);x.inventory.erase(q.item);x[KEY].events.append(event(q.op,q.item,q.uid,q.type,0,t,q.source))
	if ledger(x).is_empty():return no("契约收据未通过，未消费。")
	var r=writer.call(x)
	if not r is Dictionary or r.get("ok")!=true:return no("写档未完成，道具与原契约都保留。")
	p.assign(x);return {"ok":true,"message":"已为「%s」%s。"%[str(p.pets[q.key].name),{"sign":"签订血契","release":"申请五日解除","renew":"取消待解并重新签订"}[q.op]]}
