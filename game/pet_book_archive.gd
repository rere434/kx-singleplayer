extends RefCounted
## An archived original purchase remains spent; the archived specific coupon is never a current skill.
const R=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const KEY="local_pet_forgotten_books_v1"
const BASE="res://rules/pet_book_forget.json"
const OVER="user://pet_book_forget.local.json"
static func cfg()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not d is Dictionary or d.size()!=3 or d.get("schema")!="kx.pet-book-forget/1":return {}
	d.erase("schema");var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if not d.has(k):return {}
			d[k]=o[k]
	return d if d.enabled is bool and R._exact_int(d.gold_fee,0,1000000) else {}
static func hex(x)->bool:return x is String and x.length()==64 and x==x.to_lower() and x.is_valid_hex_number()
static func index(p:Dictionary,stock:Dictionary)->Dictionary:
	var own=Rest.owner(p);var data=p.get(KEY,{"v":1,"owner":own,"rows":[]})
	if own=="" or not data is Dictionary or data.size()!=3 or data.get("v")!=1 or data.get("owner")!=own or not data.get("rows") is Array or data.rows.size()>4096:return {}
	var by={};var i=0
	for r in data.rows:
		i+=1
		if not r is Dictionary or r.size()!=6 or r.get("seq")!=i or not hex(r.get("coupon")) or by.has(r.coupon) or not r.get("uid") is String or r.uid=="" or not r.get("book") is String or not R._exact_int(r.get("gold_fee"),0,1000000) or not R._exact_int(r.get("previous_fails"),0,4096):return {}
		if r.previous_fails>0 and not p.has("local_pet_health_tomes_v1"):return {}
		var t=stock.get(r.coupon,{})
		if not t is Dictionary or t.get("book")!=r.book or t.get("recipient")!=r.uid:return {}
		by[r.coupon]=r
	return {"rows":data.rows,"by":by}
static func retire(p:Dictionary,ticket:String,sku:String,uid:String,fee:int,fails:int,idx:Dictionary)->void:
	var a:Array=idx.rows.duplicate(true)
	a.append({"seq":a.size()+1,"coupon":ticket,"book":sku,"uid":uid,"gold_fee":fee,"previous_fails":fails})
	p[KEY]={"v":1,"owner":Rest.owner(p),"rows":a}
