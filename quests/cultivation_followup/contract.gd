extends RefCounted
const S=preload("res://quests/cultivation_followup/source.gd")
const Prior=preload("res://quests/cultivation_story/contract.gd")
const Role=preload("res://game/role_creation.gd")
const Owner=preload("res://game/local_rest.gd")
const XP=preload("res://game/experience_progression.gd")
const Add=preload("res://game/addition_state.gd")
const Depot=preload("res://game/personal_item_depot.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Resale=preload("res://game/ordinary_resale.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://quests/cultivation_followup/sim.gd")
const Fox=preload("res://game/cultivation_fox_reward.gd")
const Native=preload("res://world/native_gate.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Flags=preload("res://world/map_labels.gd")
const Station=preload("res://quests/local_routes/desert_story_link.gd")
const KEY="native_cultivation_followup_v1"
const BASE="res://rules/cultivation_followup.json"
const LOCAL="user://cultivation_followup.local.json"
const MAX=999999999
var source=S.new()
var prior=Prior.new()
var birth
var step=100
var config={}
var _contact={}
var _travel={}
var _active
var _before={}
var _profile={}
var _ticket=""
func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func integer(n,lo:int,hi:int)->bool:return Role._exact_int(n,lo,hi)
static func hex(s)->bool:return Fox.hex(s)
static func policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=6 or c.get("schema")!="kx.local-cultivation-followup/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var t=f.get_as_text();var a=JSON.parse_string(t)
		if not a is Dictionary:return {}
		for k in a:
			if k=="schema" or not c.has(k) or t.count('"'+str(k)+'"')!=1:return {}
			if k in ["fox","enemy"]:
				if not a[k] is Dictionary:return {}
				var re=RegEx.new();re.compile('"'+k+'"\\s*:\\s*\\{([^{}]*)\\}')
				var members=re.search(t)
				if members==null:return {}
				for fkey in a[k]:
					if not c[k].has(fkey) or members.get_string(1).count('"'+str(fkey)+'"')!=1:return {}
					c[k][fkey]=a[k][fkey]
			else:c[k]=a[k]
	for k in ["enabled","local_battle_enabled","local_link_enabled"]:
		if not c.get(k) is bool:return {}
	if not c.enemy is Dictionary or c.enemy.size()!=5 or not c.fox is Dictionary or c.fox.size()!=7:return {}
	for k in ["hp","mp","atk","def","spd"]:
		if not integer(c.enemy.get(k),1,100000):return {}
		c.enemy[k]=int(c.enemy[k])
	for k in ["hp","atk","def","spd","base_mp"]:
		if not integer(c.fox.get(k),1,5000):return {}
		c.fox[k]=int(c.fox[k])
	if not integer(c.fox.get("loyalty"),60,100) or not integer(c.fox.get("level"),1,20):return {}
	c.fox.loyalty=int(c.fox.loyalty);c.fox.level=int(c.fox.level)
	return c
func set_sources(s,old,ledger,level_step:int)->void:
	source=s;prior=old;birth=ledger;step=level_step;config=policy();clear_contact()
func stamp()->String:
	return FileAccess.get_file_as_string(S.CatalogPath).sha256_text() if source.source_ok else ""
func clear_contact()->void:_contact={};_travel={}
func cancel()->void:
	clear_contact();_active=null;_before={};_profile={};_ticket=""
func prior_state(p:Dictionary,deep:bool)->Dictionary:
	if Prior.sealed(p) or Role.opening_mode(p)!="adventure" or Owner.owner(p)=="" or not prior.source.terrain_ok or not prior.source.source_ok or prior.source.root!=source.root or prior.source.extra!=source.extra:return {}
	if deep and not prior.paid_predecessor(p,"6132"):return {}
	var r=prior.state(p)
	return r if not r.is_empty() and int(r.phase)==5 and r.paid.has("6132") and hex(r.uid) else {}
func _blank(p:Dictionary,pre_uid:String)->Dictionary:
	return {"v":1,"owner":Owner.owner(p),"uid":"","pre_uid":pre_uid,"stamp":stamp(),"done":0,"accepted":false,"bag":[],"paid":{}}
func _material(ledger:Dictionary,id:String,m)->bool:
	var q:Dictionary=source.quests[id]
	if not m is Dictionary or not hex(m.get("uid")) or m.get("item")!=q.item:return false
	if q.kind=="courier":
		return m.size()==4 and m.get("kind")=="courier" and m.get("npc")==q.from and m.uid==JSON.stringify([ledger.uid,id,q.item,"courier",q.from],"",true).sha256_text()
	if q.kind!="battle" or not source.species.has(q.species):return false
	var a:Dictionary=source.species[q.species]
	return m.size()==7 and m.get("kind")=="battle" and m.get("template")==a.template and m.get("body")=="monster_"+str(a.look) and m.get("enemy") in ["enemy1","enemy2"] and m.get("ticket") is String and str(m.ticket).begins_with("cultivation-"+id+"-") and str(m.ticket).length()<=150 and m.uid==JSON.stringify([ledger.uid,id,m.ticket,m.enemy,q.item],"",true).sha256_text()
func _bag_valid(d:Dictionary,id:String,bag:Array,full:bool)->bool:
	var q:Dictionary=source.quests[id]
	if bag.size()>int(q.quantity) or (full and bag.size()!=int(q.quantity)):return false
	var used=[]
	for m in bag:
		if not _material(d,id,m) or m.uid in used:return false
		used.append(m.uid)
	return true
func _paid(d:Dictionary,id:String,row)->bool:
	var q:Dictionary=source.quests[id]
	if not row is Dictionary or row.size()!=(12 if id=="6133" else 9) or row.get("id")!=id or row.get("original_xp")!=q.xp or row.get("original_gold")!=q.gold or not integer(row.get("xp_divisor"),1,100000) or not integer(row.get("silver_divisor"),1,100000) or not row.get("materials") is Array or not _bag_valid(d,id,row.materials,true):return false
	if not integer(row.get("xp"),0,floori(float(q.xp)/int(row.xp_divisor))) or not integer(row.get("silver"),floori(float(q.gold)/int(row.silver_divisor)),floori(float(q.gold)/int(row.silver_divisor))) or not row.get("issued") is Array or row.issued.size()!=q.gear.size():return false
	for i in q.gear.size():
		var r=row.issued[i];var item=q.gear[i]
		if not r is Dictionary or r.size()!=3 or r.get("id")!=item or not integer(r.get("count"),1,1) or r.get("uid")!=JSON.stringify([d.uid,id,item,1],"",true).sha256_text():return false
	if id=="6133":
		if not row.get("fox_uid") is String or not str(row.fox_uid).begins_with("cult-fox-") or not hex(str(row.fox_uid).trim_prefix("cult-fox-")) or not hex(row.get("fox_birth_source")) or not integer(row.get("fox_mp"),1,5000):return false
	return true
func _clean_inventory(p:Dictionary)->bool:
	if not p.get("inventory") is Dictionary:return false
	for id in source.items:
		if id.begins_with("201095") and not integer(p.inventory.get(id,0),0,0):return false
	return true
func state(p:Dictionary,deep:bool=false)->Dictionary:
	if not source.source_ok or stamp()=="" or not _clean_inventory(p):return {}
	var old=prior_state(p,deep)
	if old.is_empty():return {}
	if not p.has(KEY):return _blank(p,old.uid)
	var d=p[KEY]
	if not d is Dictionary or d.size()!=9 or not integer(d.get("v"),1,1) or d.get("owner")!=Owner.owner(p) or not hex(d.get("uid")) or d.get("pre_uid")!=old.uid or d.get("stamp")!=stamp() or not integer(d.get("done"),0,8) or not d.get("accepted") is bool or not d.get("bag") is Array or not d.get("paid") is Dictionary:return {}
	var n=int(d.done)
	if d.paid.size()!=n:return {}
	for i in n:
		var id=str(6133+i)
		if not _paid(d,id,d.paid.get(id)):return {}
	if n>0:
		var e=Fox.evidence(p)
		if e.is_empty() or d.paid["6133"].fox_uid!=e.uid:return {}
	if n==8 or not d.accepted:
		if not d.bag.is_empty() or (n==8 and d.accepted):return {}
		if n==0 and not d.accepted:return {} # no empty UID minted in advance
	else:
		var id=str(6133+n)
		if not _bag_valid(d,id,d.bag,source.quests[id].kind=="courier"):return {}
	return d
func status(p:Dictionary,deep:bool=false)->Dictionary:
	if not source.source_ok:return no("；".join(source.gaps) if not source.gaps.is_empty() else "原后段尚未核。")
	if config.is_empty() or not config.enabled:return no("后段参数无效或关闭。")
	var d=state(p,deep)
	if d.is_empty():return no("需要本人真实6132双奖前置/未封存及独立任务账；缺源不签发。")
	var id=str(6133+int(d.done));var q:Dictionary=source.quests[id];var a=S.ACTORS[q.from] if not d.accepted else S.ACTORS[q.to]
	var mode="offer" if not d.accepted else "turnin"
	if d.accepted and d.bag.size()<int(q.quantity) and q.kind=="battle":
		mode="hunt";a={"name":source.items[q.item].name,"id":"","map":str(int(q.target[0])),"cell":[int(q.target[1]),int(q.target[2])]}
	var r={"ok":true,"id":id,"task":q,"mode":mode,"target":a,"ledger":d,"blocked":""}
	if not integer(p.get("level"),int(q.lv),300):r.blocked="原任务等级%d–300。"%int(q.lv)
	elif q.kind=="conflict":r.blocked="原6141小龙女/酋长来源冲突，严格锁；不可跳6142。"
	elif q.kind=="battle" and not config.local_battle_enabled:r.blocked="原掉率/编队无证；本机真实任务战独立选择默认关闭。"
	elif q.kind=="transfer" and not config.local_link_enabled:r.blocked="原双端门不互签；独立本机行旅默认关闭。"
	elif not source.maps[a.map].file_exists:r.blocked="缺原实体地图 "+source.maps[a.map].physical
	elif q.species!="" and not source.species[q.species].model.ok:r.blocked="缺该阶段真实原敌本体/动作，不借同名。"
	return r
func current(p:Dictionary)->bool:
	return not config.is_empty() and config==policy() and source.fresh() and not prior_state(p,true).is_empty()
static func logical(w:Dictionary)->String:
	var d=str(w.get("known_travel_domain",""))
	return d if S.PHYSICAL.has(d) and w.get("map")==S.PHYSICAL[d] else ""
func normal(v:Dictionary)->bool:
	var dom=logical(v)
	return dom!="" and source.maps.has(dom) and source.maps[dom].file_exists and v.get("source")==source.root and str(v.get("supplement_root","")).replace("\\","/").trim_suffix("/")==source.extra.replace("\\","/").trim_suffix("/") and v.get("external",false) and not v.get("tour",true) and not v.get("engaged",true) and not v.get("jumping",false) and not v.get("sword_flying",false) and int(v.get("steps_left",1))==0 and int(v.get("tile_references",0))>0 and v.get("tile_present") == v.get("tile_references")
func at_target(v:Dictionary,n:Dictionary)->bool:
	return normal(v) and logical(v)==n.map and v.get("poi_cell")==n.cell and v.get("poi_domain")==n.map and v.get("poi_npc_id")=="" and v.get("cell")==n.cell
func here(w,n:Dictionary)->bool:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or w._merchant_open() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var v=w.state()
	if not normal(v) or logical(v)!=n.map or w._loaded_dmap!=source.maps[n.map].digest:return false
	var t=Vector2i(n.cell[0],n.cell[1])
	if not w.is_reachable_cell(t):return false
	if n.id=="":return at_target(v,n) and w._feet.distance_to(w._xy(t))<0.5
	if v.get("poi_cell")!=n.cell or v.get("poi_domain")!=n.map or v.get("poi_npc_id")!=n.id or not w.can_talk_source_quest(false):return false
	var c=v.get("cell",[])
	if not c is Array or c.size()!=2:return false
	var at=Vector2i(int(c[0]),int(c[1]))
	return maxi(absi(at.x-t.x),absi(at.y-t.y))<=1 and (at==t or w._can_step(at,t))
func route(p:Dictionary,w)->bool:
	clear_contact();var q=status(p)
	if not q.ok or q.blocked!="" or not current(p) or not is_instance_valid(w) or not normal(w.state()) or logical(w.state())!=q.target.map or w._loaded_dmap!=source.maps[q.target.map].digest:return false
	var t=source.terrain(q.target.map)
	if not t.ok:return false
	var n=q.target;var dest=Vector2i(n.cell[0],n.cell[1])
	if n.id!="":return w.navigate_source_quest(n.map,n.id,dest)
	if not w.is_reachable_cell(dest) or not w.move_to_cell(dest,false,false):return false
	w._apply_poi(n.map,dest,"原修真任务 · "+str(n.name),"");return true
func contact(p:Dictionary,w,dom:String,npc:String,point:Vector2i)->bool:
	_contact={};var q=status(p)
	if not q.ok or q.blocked!="" or q.mode=="hunt" or not current(p) or q.target.map!=dom or q.target.id!=npc or q.target.cell!=[point.x,point.y] or not here(w,q.target) or not source.terrain(dom).ok:return false
	_contact={"world":w.get_instance_id(),"profile":p.duplicate(true),"id":q.id,"mode":q.mode};return true
func reward_quote(p:Dictionary,q:Dictionary)->Dictionary:
	if not p.get("inventory") is Dictionary:return no("背包无效。")
	var a=Add.inspect(p);var depot=Depot.state(p);var pairs=Pair.inspect(p)
	if a.is_empty() or depot.is_empty() or pairs.is_empty():return no("防具星级/仓/配对账异常，保留待领。")
	for item in q.gear:
		if not integer(p.inventory.get(item,0),0,0) or a.pieces.has(item) or Resale.wearing_slots_issue(p,item)!="":return no(source.items[item].name+"已有同编号/佩戴；完整奖励待领，不吞掉。")
		for v in depot.slots.values():
			if v.id==item:return no(source.items[item].name+"已在个人仓；先合法处理。")
		for v in pairs.pieces.values():
			if v.id==item:return no(source.items[item].name+"已在成对仓。")
		var y=p.get("local_yuanying",{})
		if not y is Dictionary:return no("元婴装备账异常。")
		var dev=y.get("development",{})
		if not dev is Dictionary or not dev.get("slots",{}) is Dictionary or item in dev.get("slots",{}).values():return no("同编号元婴实物已在使用或记录异常。")
	if not integer(p.get("gold"),0,MAX) or not integer(step,1,1000000):return no("本机银/经验配置无效。")
	var xpdiv=int(prior.source.policy.hero_xp_divisor);var sdiv=int(prior.source.policy.silver_divisor)
	var silver=floori(float(q.gold)/sdiv);var amount=floori(float(q.xp)/xpdiv)
	if int(p.gold)>MAX-silver:return no("本机银已近上限。")
	var offered=XP.hero_preview(p,amount,step,300)
	if not offered.ok:return offered
	var f={}
	if q.pet_stars==10:
		f=Fox.pet_quote(p,birth,source.root,config.fox)
		if not f.ok:return f
	return {"ok":true,"xp":int(offered.accepted),"silver":silver,"xp_divisor":xpdiv,"silver_divisor":sdiv,"pet":f}
func _write(p:Dictionary,c:Dictionary,writer:Callable)->Dictionary:
	if Prior.sealed(p) or not writer.is_valid() or state(c,true).is_empty():return no("新任务账/前置/当前人物或原写档器未过。")
	var r=writer.call(c)
	if not r is Dictionary or not r.get("ok",false):return no("原子写入失败，原任务物与奖都保留。")
	p.assign(c);clear_contact();return {"ok":true}
func confirm(p:Dictionary,w,writer:Callable)->Dictionary:
	var q=status(p)
	if not q.ok or q.blocked!="" or q.mode=="hunt" or _active!=null or not is_instance_valid(w) or _contact.get("world")!=w.get_instance_id() or _contact.get("id")!=q.id or _contact.get("mode")!=q.mode or not Compare.same_data(_contact.get("profile",{}),p) or not current(p) or not here(w,q.target) or not source.terrain(q.target.map).ok:return no("须本人真实原NPC现场F接触，未自动接取/代领。")
	var c=p.duplicate(true);var d=q.ledger.duplicate(true);var a=q.task
	if q.mode=="offer":
		if d.uid=="":d.uid=Crypto.new().generate_random_bytes(32).hex_encode()
		if not hex(d.uid):return no("无法为本人建立独立任务身份。")
		d.accepted=true
		if a.kind=="courier":
			d.bag=[{"kind":"courier","item":a.item,"npc":a.from,"uid":JSON.stringify([d.uid,q.id,a.item,"courier",a.from],"",true).sha256_text()}]
		c[KEY]=d
		var r=_write(p,c,writer)
		if r.ok:r.message="真实原NPC已受领；携带物只在本任务独立袋，继续现场。"
		return r
	var prize=reward_quote(p,a)
	if not prize.ok:return prize
	var issued=[]
	for item in a.gear:
		c.inventory[item]=1;issued.append({"id":item,"count":1,"uid":JSON.stringify([d.uid,q.id,item,1],"",true).sha256_text()})
	var grant=XP.apply_hero(c,floori(float(a.xp)/prize.xp_divisor),step,300)
	if not grant.ok or int(grant.accepted)!=prize.xp:return no("人物实际经验入账与报价不同。")
	c.gold=int(c.gold)+prize.silver
	var paid={"id":q.id,"original_xp":int(a.xp),"original_gold":int(a.gold),"xp_divisor":prize.xp_divisor,"silver_divisor":prize.silver_divisor,"xp":int(grant.accepted),"silver":prize.silver,"materials":d.bag.duplicate(true),"issued":issued}
	d.paid[q.id]=paid;d.done=int(d.done)+1;d.accepted=false;d.bag=[];c[KEY]=d
	if q.id=="6133":
		var e=Fox.evidence(c)
		if e.is_empty():return no("两原凝神晶签发不是本人真实独立任务。")
		paid.fox_uid=e.uid;paid.fox_birth_source=prize.pet.source;paid.fox_mp=config.fox.base_mp
		var fox=Fox.issue(c,birth,source.root,config.fox)
		if not fox.ok:return fox
	var result=_write(p,c,writer)
	if result.ok:result.message="原NPC实际结算 "+q.id+"，人物经验+%d／银+%d。"%[int(grant.accepted),prize.silver]+("真任务10星秘色狐已进入储备。" if q.id=="6133" else "")
	return result
func _enemy(q:Dictionary)->Dictionary:
	var t:Dictionary=source.species[q.species]
	return {"template":t.template,"type":q.species,"body":"monster_"+str(t.look),"name":t.name}
func begin(book,p:Dictionary,v:Dictionary,seed_value:int)->Dictionary:
	var q=status(p)
	if not q.ok or q.blocked!="" or q.mode!="hunt" or _active!=null or not current(p) or not at_target(v,q.target) or v.get("loaded_dmap_sha256")!=source.maps[q.target.map].digest or not source.terrain(q.target.map).ok:return no("必须本人已接原任务及实际原图目标格，且明确允许本机战局；不从列表开战。")
	if book==null or book.encounter.is_empty():return no("当前正式斗法未就绪。")
	var t=_enemy(q.task);var copy=Book.new();book.snapshot_for_battle(copy)
	if copy.encounter.units.size()!=6:return no("当前本机斗法队列不兼容。")
	for i in [4,5]:
		var en:Dictionary=copy.encounter.units[i]
		if en.id not in ["enemy1","enemy2"]:return no("实际两目标队列不同。")
		en.name=t.name;en.source_type=t.type;en.source_appearance=t.body;en.skills=[];en.merge(config.enemy,true);copy.encounter.enemy_auto[en.id]=["attack"]
	if not copy._validate_encounter(copy.encounter,copy.catalog).is_empty():return no("本机独立编队校验失败。")
	var sim=Sim.new().setup(copy);sim.start(p.duplicate(true),seed_value)
	var ticket="cultivation-"+q.id+"-"+sim.battle_id
	if sim.battle_id=="" or ticket.length()>150:return no("实际独立斗法身份无效。")
	sim.battle_id="";sim.enroll(t.template);_active=sim;_before=p.duplicate(true);_profile=p;_ticket=ticket
	var avatars={};for id in sim.units:avatars[id]=sim.units[id].source_appearance
	return {"ok":true,"sim":sim,"avatars":avatars,"portrait":null,"message":"明确本机原体两敌独立任务战；实际败亡每体至多1任务物，不发普通战奖，不冒原刷新/掉率。"}
func reduce_battle(d:Dictionary,id:String,sim,ticket:String)->Dictionary:
	if not source.quests.has(id) or not d.accepted or int(d.done)!=int(id)-6133 or sim.result!="win" or sim.battle_id!="" or not ticket.begins_with("cultivation-"+id+"-") or ticket.length()>150:return {}
	var q:Dictionary=source.quests[id]
	if q.kind!="battle":return {}
	var t=_enemy(q);var c=d.duplicate(true)
	for enemy in sim.eligible_ids(t):
		if c.bag.size()>=int(q.quantity):break
		var m={"item":q.item,"kind":"battle","template":t.template,"body":t.body,"ticket":ticket,"enemy":enemy,"uid":JSON.stringify([d.uid,id,ticket,enemy,q.item],"",true).sha256_text()}
		if c.bag.any(func(x):return x.uid==m.uid):continue
		c.bag.append(m)
	return c if c.bag.size()>d.bag.size() and _bag_valid(c,id,c.bag,false) else {}
func settle(p:Dictionary,sim,writer:Callable)->Dictionary:
	var q=status(p)
	if not q.ok or q.blocked!="" or q.mode!="hunt" or _active==null or not is_same(_active,sim) or not is_same(p,_profile) or not Compare.same_data(p,_before) or not current(p):return no("非本次本人未结任务战，来源或存档变化。")
	if sim.result=="lose":cancel();return {"ok":true,"message":"实际落败；不发物、不计普通胜。"}
	if sim.result!="win":return no("实际任务战未结束。")
	var d=reduce_battle(q.ledger,q.id,sim,_ticket)
	if d.is_empty():cancel();return {"ok":true,"message":"本场未产生新的实际原目标败亡签发；不计。"}
	var c=p.duplicate(true);c[KEY]=d;var result=_write(p,c,writer)
	if result.ok:
		result.message="真实原体败亡，任务袋 %d/%d；原NPC复命才发奖。"%[d.bag.size(),int(q.task.quantity)];cancel()
	return result
## The two native endpoints do NOT reciprocate. This separate local policy
## requires real maps, real decoded pixels, legal walking and a fresh explicit
## confirmation; does not call an invented native R door or grant task progress.
func travel_plan(p:Dictionary,w)->Dictionary:
	var q=status(p)
	if not q.ok or q.blocked!="" or not config.local_link_enabled or not current(p) or not is_instance_valid(w) or not normal(w.state()) or w._merchant_open() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return no("本机行旅要求真前置/原图、明确启用且非交易/飞行/参观。")
	var v=w.state();var origin=logical(v);var dest=q.target.map
	if origin==dest or not source.maps.has(dest) or w._loaded_dmap!=source.maps[origin].digest or S.PHYSICAL[dest] not in w._available or not w._travel_allowed(S.PHYSICAL[dest]):return no("目标原图域不适合跨图或不开放。")
	var cargo=Cargo.status(p)
	if not cargo.ok or int(cargo.get("cargo",0))!=0:return no("本机修真行旅不跨图运货。")
	var terrains={};var helper=Station.new();helper.policy={"enabled":true,"radius":int(prior.source.policy.station_radius)};helper.reader=Reader.new();helper.reader.open(source.root,source.extra)
	var flags=Flags.new();flags.scan(source.root)
	if not flags.fresh():return no("原NPC旗标来源变化。")
	for d in [origin,dest]:
		var t:Dictionary=source.terrain(d)
		if not t.ok:return no(str(t.get("reason","原地表失败。")))
		terrains[d]=t
		var avoid=[]
		for alias in source.maps[d].domains:
			for f in flags.flags.get(alias,[]):avoid.append(f.cell)
			for collection in [source.native.proof.route_cells,source.native.proof.steps]:
				for k in collection:
					if k.get_slice(":",0)!=alias:continue
					var a=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(a[0]),int(a[1])))
		for prop in t.raw.get("props",[]):avoid.append(prop.get("at",Vector2i(-1,-1)))
		var start=Vector2i(101,106) if d=="2000" else Vector2i(135,157)
		var goals=[Vector2i(176,154)] if d=="2000" else [Vector2i(79,87),Vector2i(153,141)]
		var spec={"id":S.PHYSICAL[d],"terrain":{"raw":t.raw,"start":start},"anchor":Vector2i(134,200) if d=="2000" else Vector2i(97,130),"avoid":avoid,"goals":goals}
		if not helper.station(d,spec):return no("没有避开原NPC、切图格且连通原目标的安全可见本机站。")
	var rec=helper.proof[origin];var pos:Vector2i=rec.station;var target:Vector2i=helper.proof[dest].station
	if not w.is_reachable_cell(pos):return no("实际当前角色无法走到安全本机站。")
	var at=v.get("cell")==[pos.x,pos.y] and v.get("poi_cell")==[pos.x,pos.y] and v.get("poi_domain")==origin and v.get("poi_npc_id")=="" and w._feet.distance_to(w._xy(pos))<0.5
	var qproof={"mode":"cross" if at else "walk","from":origin,"to":dest,"station":[pos.x,pos.y],"landing":[target.x,target.y],"id":q.id,"task_mode":q.mode,"source_digest":rec.digest,"dest_digest":helper.proof[dest].digest}
	return {"ok":true,"q":qproof,"terrain":terrains[dest],"reader":helper.reader}
func travel_request(p:Dictionary,w)->Dictionary:
	clear_contact();var a=travel_plan(p,w)
	if not a.ok:return a
	var q=a.q
	if q.mode=="walk":
		var pos=Vector2i(q.station[0],q.station[1])
		if not w.move_to_cell(pos,false,false):return no("真实步行未能开始。")
		w._apply_poi(q.from,pos,"◇ 原修真本机行旅（不是原R门）","")
	else:
		_travel={"world":w.get_instance_id(),"profile":p.duplicate(true),"q":q.duplicate(true)}
	return {"ok":true,"mode":q.mode,"to":q.to,"message":"实际走到安全站，再显式确认跨图。" if q.mode=="walk" else "两原地表、逻辑域及实际站位已核；需本人确认本机行旅，不是原R门。"}
func travel_confirm(p:Dictionary,w)->bool:
	var old=_travel;_travel={}
	if old.is_empty() or not is_instance_valid(w) or old.world!=w.get_instance_id() or not Compare.same_data(old.profile,p) or not w._travel_persist.is_valid():return false
	var t=travel_plan(p,w)
	if not t.ok or t.q.mode!="cross" or not Compare.same_data(old.q,t.q):return false
	var q=t.q;var cell=Vector2i(q.landing[0],q.landing[1]);var record={"map":S.PHYSICAL[q.to],"cell":q.landing,"leader":w._avatar_index,"zoom":1.1,"logical_arrival":q.to}
	clear_contact()
	return w._install_map(record.map,cell,q.to,t.terrain.raw,w._travel_persist.bind(record),t.reader,q.dest_digest,false)
