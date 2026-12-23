extends RefCounted
## Real blessing proof from 5670 items and StrRes; one independent daily state-1 grant.
const Practice=preload("res://game/online_practice.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const Rest=Practice.Rest
const Role=Practice.Role
const KEY="local_blessing_double"
const BASE="res://rules/blessing_experience.json"
const LOCAL="user://blessing_experience.local.json"
static var cache
var source=""
var practice=Practice.new()
var cfg={}
var stamps=[]
var potion_model
var why=""
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func n(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.blessing-experience/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if not c.has(k) or k=="schema":return {}
			c[k]=v[k]
	for k in ["enabled","daily_enabled"]:
		if not c.get(k) is bool:return {}
	for lim in [["battle_pct",0,400],["daily_duration_seconds",1,86400],["daily_bonus_pct",0,400]]:
		if not n(c.get(lim[0]),lim[1],lim[2]):return {}
		c[lim[0]]=int(c[lim[0]])
	return c
func fail(s:String)->bool:why=s;stamps=[];return false
func prepare(path:String)->bool:
	source=path;cfg=config();stamps=[]
	if cfg.is_empty() or not practice.prepare(source,true):return fail("原祝福或本机经验规则未核。")
	for id in practice.rows:
		if not practice.rows[id].get("hero_battle20_daily1h",false):return fail("原祝福缺确切20%与每天1小时条文。")
	var reader=practice.reader;var codec=Practice.DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=reader._bytes("ini/StrRes.ini",8388608)
	var state=reader._bytes("ini/statustype_outside_battle.ini",1048576)
	var art=reader._bytes("ani/Control.Ani",8388608)
	if text.is_empty() or state.is_empty() or art.is_empty():return fail("缺原祝福权益或双倍状态表。")
	var q=[]
	for line in codec._decode(text,codec._utf8_probe(text)).split("\n",false):
		if line.get_slice("=",0)=="180264":q.append(line.strip_edges())
	if q.size()!=1 or not q[0].contains("每天1小时双倍经验") or not q[0].contains("战斗经验增加20%"):return fail("原祝福额外权益语义不符。")
	var s=[]
	for line in codec._decode(state,codec._utf8_probe(state)).split("\n",false):
		if line.strip_edges().get_slice(" ",0)=="1":s.append(line.strip_edges())
	if s.size()!=1 or not s[0].contains("双倍经验\\b double_exp") or not s[0].contains("获得双倍经验"):return fail("缺已核原双倍状态1。")
	var a=reader._ani("ani/Control.Ani")
	if a.get("double_exp")!=Potion.BUTTON or a.get("statusicon_doubleexpico")!=Potion.STATUS:return fail("原状态1图标映射不符。")
	for f in ["ini/StrRes.ini","ini/statustype_outside_battle.ini","ani/Control.Ani"]:
		var p=reader.locate(f);stamps.append({"p":p,"size":FileAccess.get_size(p),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	why="原祝福20%战斗经验及每日1小时双倍状态1已核。";return true
func fresh(deep:bool=false)->bool:
	if stamps.size()!=3 or cfg!=config() or not practice.fresh(deep):return false
	for r in stamps:
		if FileAccess.get_size(r.p)!=r.size or FileAccess.get_modified_time(r.p)!=r.mtime or (deep and FileAccess.get_sha256(r.p)!=r.sha):return false
	return true
static func cached(path:String):
	if cache==null or cache.source!=path or not cache.fresh():
		cache=load("res://game/blessing_experience.gd").new()
		if not cache.prepare(path):return null
	return cache
func status(p:Dictionary,t:int)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or stamps.size()!=3 or not n(t,1,Rest.MAX_TIME-86400):return no("原每日双倍状态或人物未核。")
	if not p.has(KEY):return {"ok":true,"exists":false,"active":false,"remain":0,"day":-1}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=10 or d.get("schema")!=1 or d.get("owner")!=owner or not practice.rows.has(d.get("id","")) or practice.rows[d.id].sig!=d.get("source") or not d.get("uid") is String or d.uid.length()!=64 or not d.uid.is_valid_hex_number() or not n(d.get("pct"),0,400):return no("每日双倍来源或收据不符。")
	for k in ["start","end","last"]:
		if not n(d.get(k),1,Rest.MAX_TIME):return no("每日双倍时间无效。")
	if not n(d.get("day"),0,50000) or int(d.start/86400)!=int(d.day) or d.end<=d.start or d.end-d.start>86400 or d.last<d.start or t<d.last:return no("日领取记录或本机时钟回拨。")
	return {"ok":true,"exists":true,"active":t<d.end,"remain":maxi(0,int(d.end)-t),"day":int(d.day),"record":d.duplicate(true)}
func potion_status(p:Dictionary,t:int,deep:bool=false)->Dictionary:
	if not p.has(Potion.KEY):return {"ok":true,"remain":0}
	if not p[Potion.KEY] is Dictionary:return no("双倍药水收据无效。")
	var id=str(p[Potion.KEY].get("item",Potion.ID))
	if potion_model==null or potion_model.root!=source or potion_model.item_id!=id or potion_model.settings!=Potion.config() or (deep and not potion_model.fresh()):
		potion_model=Potion.new()
		if not potion_model.prepare(source,id):return no("原双倍药水未核。")
	return potion_model.status(p,t)
func available(p:Dictionary,t:int,deep:bool=false)->Dictionary:
	if not fresh():return no("来源或本机规则已变化。")
	if not cfg.enabled or not cfg.daily_enabled:return no("本机每日双倍已关闭。")
	var b=practice.inspect(p,t)
	if not b.ok or not b.active:return no("领取每日双倍须真实原祝福仍有效。")
	var d=status(p,t)
	if not d.ok:return d
	if d.active:return no("已有每日双倍经验，不叠加。")
	if d.day>=int(t/86400):return no("本机UTC今日已领，不重复。")
	var potion=potion_status(p,t,deep)
	if not potion.ok:return potion
	if potion.remain>0:return no("现有大小瓶双倍药仍有效，先等原时限结束。")
	return {"ok":true,"bless":b.record,"message":"领取当日本机祝福双倍%d秒，日一次。"%cfg.daily_duration_seconds}
func grant(p:Dictionary,t:int)->Dictionary:
	if not fresh(true):return no("原祝福或原状态1已变化。")
	var r=available(p,t,true)
	if not r.ok:return r
	var c=p.duplicate(true)
	c[KEY]={"schema":1,"owner":Rest.owner(p),"id":r.bless.id,"source":r.bless.source,"uid":Crypto.new().generate_random_bytes(32).hex_encode(),"day":int(t/86400),"start":t,"end":t+int(cfg.daily_duration_seconds),"last":t,"pct":int(cfg.daily_bonus_pct)}
	return {"ok":true,"profile":c,"message":"已领取本机当日祝福双倍。与双倍经验药共状态1，不叠。"}
static func permit_potion(p:Dictionary,root:String,t:int)->bool:
	if not p.has(KEY):return true
	var m=cached(root)
	if m==null:return false
	var r=m.status(p,t)
	return r.ok and not r.active
static func stage(p:Dictionary,root:String,ordinary:bool,base_hero:int,diverted:bool,completed_at:int=-1)->Dictionary:
	var out={"bless":0,"daily":0}
	if not ordinary or diverted or base_hero<=0 or (not p.has(KEY) and not p.has(Practice.KEY)):return out
	var m=cached(root)
	if m==null or not m.cfg.enabled:return out
	var wall=Rest.now();var t=wall if completed_at==-1 else completed_at
	if t>wall:return out
	var b=m.practice.inspect(p,t)
	if b.ok and b.active:
		out.bless=floori(float(base_hero)*int(m.cfg.battle_pct)/100.)
		var r=b.record;r.last=t;p[Practice.KEY]=r
	var d=m.status(p,t)
	if d.ok and d.exists:
		var r=d.record;r.last=t;p[KEY]=r
		if d.active and m.cfg.daily_enabled:
			var potion=m.potion_status(p,t,true)
			# Fail closed on malformed overlaps; no extra from a second state-1 source.
			if potion.ok and potion.remain==0:out.daily=floori(float(base_hero)*int(r.pct)/100.)
	return out
