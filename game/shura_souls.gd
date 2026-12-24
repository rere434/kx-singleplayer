extends RefCounted
## Source-backed 5670 Shura appointment and ordinary victory; original
## rates of defeated monsters and conversion were not present, so both are
## explicitly local configuration. No other battle, elapsed time or free grant.
const Office=preload("res://game/pet_offices.gd")
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const XP=preload("res://game/experience_progression.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const KEY="local_shura_souls_v1"
const RECEIPT="local_shura_soul_source"
const POLICY="res://rules/shura_souls.json"
const LOCAL="user://shura_souls.local.json"
const SCHEMA="kx.shura-souls/1"
const MAX=1000000000
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func settings()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not d is Dictionary or d.size()!=6 or d.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","souls_per_defeated_monster","xp_per_soul","local_exchange_fallback","max_owner_level"]:return {}
			d[k]=patch[k]
	if not d.get("enabled") is bool or not d.get("local_exchange_fallback") is bool or not Role._exact_int(d.get("souls_per_defeated_monster"),1,10000) or not Role._exact_int(d.get("xp_per_soul"),1,1000) or not Role._exact_int(d.get("max_owner_level"),1,250):return {}
	for k in ["souls_per_defeated_monster","xp_per_soul","max_owner_level"]:d[k]=int(d[k])
	return d
static func source(root:String)->Dictionary:
	var c=Codec.new();c.root_path=root;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if Role._read(c,"version.dat",128).get_string_from_ascii().strip_edges()!="5670":return {}
	var digests=[];var docs={}
	for file in ["NpcID.dat","MapFlagNPC.ini","StrRes.ini"]:
		var b=Role._read(c,"ini/"+file,16*1024*1024)
		if b.is_empty() or b.find(0)>=0:return {}
		var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(b);digests.append(hash_.finish().hex_encode())
		docs[file]=c._decode(b,c._utf8_probe(b)).replace("\r","")
	var npc="\n"+docs["NpcID.dat"];var marker="\n"+docs["MapFlagNPC.ini"];var strings="\n"+docs["StrRes.ini"]+"\n"
	if npc.count("\n[4790]\nNickname=暗修罗\n")!=1 or marker.count("\n[4790]\nmapid=3020\npos=96,89\nani=material1600\nTips=暗修罗\n")!=1:return {}
	if strings.count("\n160382=吸魂数量:%d\\n战斗获胜可以得到阵亡怪物灵魂.\n")!=1 or strings.count("\n201870=人物已达到最高级，无法获取魂魄。\n")!=1 or strings.count("\n254001=可以回到修罗山门中寻找暗修罗大人\\n(56,24),将魂魄兑换成升级经验\n")!=1:return {}
	return {"sha":"|".join(digests).sha256_text(),"npc":"4790","name":"暗修罗","domain":"3020","cell":[96,89],"historical_cell":[56,24]}
static func owner(p:Dictionary)->Dictionary:
	var id=Yuan.owner(p)
	return id if int(id.get("school",0))==3 else {}
static func ledger(p:Dictionary)->Dictionary:
	var id=owner(p)
	if id.is_empty():return {}
	if not p.has(KEY):return {"schema":SCHEMA,"owner":id,"balance":0,"earned":0,"redeemed":0,"last_battle":""}
	var l=p[KEY]
	if not l is Dictionary or l.size()!=6 or l.get("schema")!=SCHEMA or not Yuan.owner_matches(l.get("owner"),id) or not l.get("last_battle") is String or str(l.last_battle).length()>180:return {}
	for k in ["balance","earned","redeemed"]:
		if not Role._exact_int(l.get(k),0,MAX):return {}
	if int(l.balance)+int(l.redeemed)!=int(l.earned):return {}
	if (int(l.earned)>0 and str(l.last_battle).is_empty()) or (int(l.earned)==0 and not str(l.last_battle).is_empty()):return {}
	var out=l.duplicate(true);out.owner=id
	for k in ["balance","earned","redeemed"]:out[k]=int(out[k])
	return out
static func receipt(bonus:Dictionary,battle_id:String,root:String)->Dictionary:
	if battle_id.is_empty():return {}
	var cfg=settings()
	if cfg.is_empty() or not cfg.enabled:return {}
	for part in bonus.get("parts",[]):
		if part.get("role")!="113" or int(part.get("soul_cap",0))<=0:continue
		var r=source(root)
		if r.is_empty():return {}
		return {"schema":SCHEMA,"battle_id":battle_id,"source":r.sha,"cfg":cfg,"uid":part.uid,"key":part.key,"type":part.type,"stars":int(part.stars),"cap":int(part.soul_cap),"bp":int(part.soul_bp)}
	return {}
static func current_receipt(p:Dictionary,battle_id:String,book)->Dictionary:
	var e=book.pet_offices.reviewed_effect(p,"113")
	return receipt({"parts":[e]},battle_id,book.pet_offices.root_path) if not e.is_empty() else {}
static func killed_count(res:Dictionary)->int:
	if not res.get("units") is Array:return 0
	var seen={}
	for u in res.units:
		if not u is Dictionary or u.get("side")!="enemy" or u.get("original_monster_target")!=true or not Role._exact_int(u.get("hp"),0,0) or not str(u.get("id","")).begins_with("enemy") or not str(u.get("source_appearance","")).begins_with("monster_") or str(u.get("source_type","")).is_empty() or not str(u.get("source_pet_id","")).is_empty():continue
		seen[str(u.id)]=true
	return seen.size()
static func voluntary_owner_present(res:Dictionary)->bool:
	if not res.get("units") is Array:return false
	for u in res.units:
		if u is Dictionary and u.get("id")=="hero1" and u.get("side")=="ally" and u.get("source_type")!="yuan" and u.get("source_appearance") in Role.AVATARS:return int(u.get("hp",0))>0
	return false
static func gain_for(balance:int,cap:int,foes:int,per:int,bp:int)->int:
	return maxi(0,mini(cap-balance,Civil.rounded(float(foes*per)*(1.+float(bp)/10000.),"nearest")))
static func preview_reward(p:Dictionary,res:Dictionary,ordinary:bool,book)->Dictionary:
	var empty={"ok":true,"added":0}
	if not ordinary or not res.has(RECEIPT) or res.get("result")!="win" or str(res.get("battle_id","")).is_empty() or owner(p).is_empty():return empty
	var cfg=settings()
	if cfg.is_empty() or not cfg.enabled:return no("魂魄规则已改变，未执行未核结算。")
	var r=current_receipt(p,str(res.battle_id),book)
	if r.is_empty() or res[RECEIPT]!=r:return no("收魂将军取得凭据、星级或原来源已变，未执行未核结算。")
	var l=ledger(p)
	if l.is_empty() or l.last_battle==res.battle_id:return no("魂魄个人账本异常或重复收据。")
	if int(p.get("level",0))>=int(cfg.max_owner_level) or not voluntary_owner_present(res):return empty
	var count=killed_count(res);var amount=mini(MAX-int(l.earned),gain_for(l.balance,r.cap,count,cfg.souls_per_defeated_monster,r.bp))
	if amount<=0:return empty
	l.balance+=amount;l.earned+=amount;l.last_battle=str(res.battle_id)
	return {"ok":true,"added":amount,"count":count,"ledger":l}
static func near_npc(world:Dictionary,r:Dictionary)->bool:
	var a=world.get("cell",[])
	return world.get("logical_arrival")==r.get("domain") and a is Array and a.size()==2 and Role._exact_int(a[0],0,8192) and Role._exact_int(a[1],0,8192) and absi(int(a[0])-int(r.cell[0]))+absi(int(a[1])-int(r.cell[1]))<=2
static func exchange(p:Dictionary,world:Dictionary,root:String,values:Dictionary)->Dictionary:
	var cfg=settings();var r=source(root);var l=ledger(p)
	if cfg.is_empty() or not cfg.enabled or r.is_empty() or l.is_empty():return no("未核本人修罗、本机魂魄账或原暗修罗资料。")
	var near=near_npc(world,r)
	if not near and not cfg.local_exchange_fallback:return no("需完整本机原修罗门，并走至实际暗修罗原标记附近。")
	if Breeder.active(p) or int(p.get("level",0))>=cfg.max_owner_level:return no("保育中或本人最高等级不兑换魂魄。")
	if int(l.balance)<=0:return no("目前没有可兑换魂魄。")
	var xp=int(l.balance)*cfg.xp_per_soul
	if xp>MAX or not Role._exact_int(values.get("level_xp"),1,10000):return no("本机兑换公式超出有效范围。")
	var after=p.duplicate(true);var gain=XP.apply_hero(after,xp,int(values.level_xp),cfg.max_owner_level)
	if not gain.ok or int(gain.accepted)!=xp:return no("人物等级已接近上限；拒绝浪费已有魂魄。")
	var old=int(l.balance);l.redeemed+=old;l.balance=0;after[KEY]=l
	return {"ok":true,"after":after,"amount":old,"xp":xp,"source":r.sha,"near":near,"cfg":cfg,"message":"%s：实际魂魄%d → 本机本人经验%d，全部兑换？"%["原暗修罗标记附近" if near else "本机代办（非原NPC现场）",old,xp]}
static func commit_exchange(p:Dictionary,world:Dictionary,root:String,values:Dictionary,quote:Dictionary,writer:Callable)->Dictionary:
	if not quote.get("ok",false) or not writer.is_valid():return no("兑换确认无效。")
	var now=exchange(p,world,root,values)
	if not now.get("ok",false) or quote!=now:return no("实际魂魄、人物、配置或位置已经变化，未兑换。")
	var w=writer.call(now.after)
	if not w is Dictionary or not w.get("ok",false):return no("实际存档失败；经验、余额、已兑均保留。")
	p.clear();p.merge(now.after,true)
	return {"ok":true,"message":"已一次兑换%d魂魄，本机人物经验+%d。"%[now.amount,now.xp]}
