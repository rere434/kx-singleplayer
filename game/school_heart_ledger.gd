extends RefCounted
## Independent native school quest heart inventory. Never substitutes spirit,
## silver, secret expedition, or previous coin purchase receipts.
const Role=preload("res://game/role_creation.gd")
const Owner=preload("res://game/local_rest.gd")
const KEY="native_school_hearts_v1"
const PACK="2011777"
const HEART="2011659"
const FIRST={1:"3856",2:"3857",3:"3858",4:"3859",5:"3860",6:"5534"}
const SECOND={1:"3776",2:"3777",3:"3778",4:"3779",5:"3780",6:"5535"}
const BOXES={"2001219":{"name":"椰子熊","species":"402900","egg":"10402900","action":"3000241","minimum":2,"minimum_gold":400000,"grade":0},"2001235":{"name":"海贼羊","species":"401700","egg":"10401700","action":"3000257","minimum":2,"minimum_gold":400000,"grade":0}}
const MAX=100000000
static func int_(x,lo:int=0,hi:int=MAX)->bool:return Role._exact_int(x,lo,hi)
static func hex(x)->bool:return x is String and x.length()==64 and x.is_valid_hex_number() and x==x.to_lower()
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func school(p:Dictionary)->int:return int(Role.get_role(p).get("school_id",0))
static func quest_id(s:int,second:bool)->String:return str((SECOND if second else FIRST).get(s,""))
static func receipt_uid(d:Dictionary,id:String)->String:return JSON.stringify([d.owner,d.uid,id,PACK,1]).sha256_text()
static func trade_uid(d:Dictionary,n:int,box:String)->String:return JSON.stringify([d.owner,d.uid,n,box,HEART]).sha256_text()
static func blank(p:Dictionary)->Dictionary:return {"v":1,"owner":Owner.owner(p),"school":school(p),"uid":"","phase":0,"map_stamp":"","grants":{},"trades":{}}
static func count(p:Dictionary,id:String,exact:int)->bool:return p.get("inventory") is Dictionary and int_(p.inventory.get(id,0),exact,exact)
static func set_count(p:Dictionary,id:String,amount:int)->void:
	if amount==0:p.inventory.erase(id)
	else:p.inventory[id]=amount
static func bulk_earned(p:Dictionary)->Dictionary:
	# Dynamic dependency avoids a preload cycle; receipt validation does not
	# depend on this wallet. New story sources do not impersonate school packs.
	if not p.has("native_bulk_quest_v1"):return {"total":0,"claims":{}}
	var b=load("res://quests/bulk_native/contract.gd")
	return {} if b==null else b.heart_earned(p)
static func stage_bulk_heart_reward(before:Dictionary,candidate:Dictionary,id:String)->bool:
	var old=inspect(before);var a=bulk_earned(before);var b=bulk_earned(candidate)
	if old.is_empty() or a.is_empty() or b.is_empty() or a.claims.has(id) or not b.claims.has(id) or b.claims.size()!=a.claims.size()+1 or b.total!=a.total+b.claims[id].units:return false
	for prior in a.claims:
		if a.claims[prior]!=b.claims.get(prior,{}):return false
	if not count(candidate,HEART,old.hearts) or not count(candidate,PACK,old.packs) or candidate.get(KEY)!=before.get(KEY) or candidate.get("inventory")!=before.get("inventory"):return false
	set_count(candidate,HEART,int(old.hearts)+int(b.claims[id].units))
	var q=inspect(candidate)
	return not q.is_empty() and q.hearts==old.hearts+b.claims[id].units
static func inspect(p:Dictionary,bindings=null,starts=null)->Dictionary:
	if Owner.owner(p)=="" or not FIRST.has(school(p)) or not p.get("inventory") is Dictionary:return {}
	var earned=bulk_earned(p);if earned.is_empty():return {}
	var d=p.get(KEY,blank(p));var s=school(p)
	if not d is Dictionary or d.size()!=8 or not int_(d.get("v"),1,1) or d.get("owner")!=Owner.owner(p) or not int_(d.get("school"),s,s) or not int_(d.get("phase"),0,4) or not d.get("grants") is Dictionary or not d.get("trades") is Dictionary:return {}
	var phase=int(d.phase)
	if phase==0:
		if p.has(KEY) or d.get("uid")!="" or d.get("map_stamp")!="" or not d.grants.is_empty() or not d.trades.is_empty() or not count(p,PACK,0) or not count(p,HEART,earned.total):return {}
		for box in BOXES:
			if not count(p,box,0):return {}
		return {"record":d,"packs":0,"hearts":earned.total,"counts":{},"started_by_egg":{},"serials":{},"boxes":{},"opened":0}
	if not hex(d.get("uid")) or not hex(d.get("map_stamp")) or d.grants.size()!=(0 if phase==1 else (2 if phase==4 else 1)) or d.trades.size()>10:return {}
	if s==5 and phase==4:return {}
	var opened_packs=0;var held_packs=0
	for id in d.grants:
		var rec=d.grants[id];var original=300 if id==FIRST[s] else (750 if phase==4 and id==SECOND[s] else -1)
		if original<0 or not rec is Dictionary or rec.size()!=6 or rec.get("quest")!=id or rec.get("uid")!=receipt_uid(d,id) or not int_(rec.get("original_xp"),original,original) or not int_(rec.get("xp_divisor"),1,100000) or not int_(rec.get("xp"),0,floori(float(original)/int(rec.xp_divisor))) or not rec.get("opened") is bool:return {}
		if rec.opened:opened_packs+=1
		else:held_packs+=1
	if phase>=2 and not d.grants.has(FIRST[s]):return {}
	if phase==4 and not d.grants.has(SECOND[s]):return {}
	var spent=0;var egg_counts={};var started={};var serials={};var held_boxes={};var hatch_uids={}
	for i in range(1,d.trades.size()+1):
		var rec=d.trades.get(str(i),{});if not rec is Dictionary or rec.size()!=9 or not BOXES.has(rec.get("box")):return {}
		var box=rec.box;var f=BOXES[box]
		if rec.get("uid")!=trade_uid(d,i,box) or rec.get("egg")!=f.egg or not int_(rec.get("cost"),f.minimum,99) or rec.get("price_basis")!="local_minimum_configured" or not hex(rec.get("binding")) or not rec.get("opened") is bool or not int_(rec.get("hatch_serial")) or not rec.get("hatch_uid") is String:return {}
		if bindings!=null and (not bindings is Dictionary or bindings.get(box,{}).get("binding")!=rec.binding):return {}
		spent+=int(rec.cost)
		if not rec.opened:
			held_boxes[box]=int(held_boxes.get(box,0))+1
			if rec.hatch_serial!=0 or rec.hatch_uid!="":return {}
		else:
			egg_counts[f.egg]=int(egg_counts.get(f.egg,0))+1
			if int(rec.hatch_serial)==0:
				if rec.hatch_uid!="":return {}
			else:
				var serial=str(int(rec.hatch_serial));var uid=rec.hatch_uid
				if uid.length()!=68 or not uid.begins_with("egg-") or not hex(uid.substr(4)) or serials.has(serial) or hatch_uids.has(uid):return {}
				if starts!=null:
					if not starts is Dictionary or starts.get(serial,{}).get("egg")!=f.egg or starts.get(serial,{}).get("uid")!=uid:return {}
				serials[serial]=rec.uid;hatch_uids[uid]=true;started[f.egg]=int(started.get(f.egg,0))+1
	if phase<3 and not d.trades.is_empty():return {}
	if phase>=3 and d.trades.is_empty():return {}
	if phase==4 and not d.trades.values().any(func(r):return r.opened):return {}
	var hearts=opened_packs*5+int(earned.total)-spent
	if hearts<0 or not count(p,PACK,held_packs) or not count(p,HEART,hearts):return {}
	for box in BOXES:
		if int(held_boxes.get(box,0))>1 or not count(p,box,int(held_boxes.get(box,0))):return {}
	return {"record":d,"packs":held_packs,"hearts":hearts,"counts":egg_counts,"started_by_egg":started,"serials":serials,"boxes":held_boxes,"opened":opened_packs}
static func next_box(p:Dictionary,box:String)->Dictionary:
	var d=inspect(p);if d.is_empty():return {}
	for i in range(1,d.record.trades.size()+1):
		var r=d.record.trades[str(i)]
		if r.box==box and not r.opened:return {"index":str(i),"uid":r.uid,"record":r.duplicate(true)}
	return {}
static func held_receipt(p:Dictionary,egg:String)->Dictionary:
	var d=inspect(p);if d.is_empty():return {}
	for i in range(1,d.record.trades.size()+1):
		var r=d.record.trades[str(i)]
		if r.egg==egg and r.opened and int(r.hatch_serial)==0:return {"index":str(i),"uid":r.uid,"record":r.duplicate(true)}
	return {}
static func claimed_nonce(p:Dictionary,serial:int)->String:
	var d=inspect(p);return str(d.get("serials",{}).get(str(serial),""))
static func stage_hatch(p:Dictionary,egg:String,serial:int,uid:String,nonce:String)->bool:
	var d=inspect(p);var q=held_receipt(p,egg)
	if d.is_empty() or q.is_empty() or nonce!=q.uid or not int_(serial,1,MAX) or d.serials.has(str(serial)) or not uid.begins_with("egg-") or not hex(uid.substr(4)):return false
	var c=d.record.duplicate(true);c.trades[q.index].hatch_serial=serial;c.trades[q.index].hatch_uid=uid;p[KEY]=c
	return not inspect(p).is_empty()
