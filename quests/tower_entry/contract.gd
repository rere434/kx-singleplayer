extends RefCounted
## 5670 independent 6175/6182. No contribution, ascension permission, prior
## chapter auto-completion, unknown chk_quest execution or trial success.
const S=preload("res://quests/tower_entry/source.gd")
const Role=preload("res://game/role_creation.gd")
const Owner=preload("res://game/local_rest.gd")
const XP=preload("res://game/experience_progression.gd")
const Recovery=preload("res://game/local_rebirth.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const Reader=preload("res://world/source_reader.gd")
const Native=preload("res://world/native_gate.gd")
const Flags=preload("res://world/map_labels.gd")
const Station=preload("res://quests/local_routes/desert_story_link.gd")
const Send=preload("res://quests/tower_entry/npc_transfer.gd")
const KEY="native_tower_entry_v1"
const BASE="res://rules/tower_entry.json"
const LOCAL="user://tower_entry.local.json"
const TARGETS=[S.MONK,S.CLOUD,S.CLOUD,S.CHEST,S.CLOUD,S.CLOUD,S.CLOUD,S.CHILD]
const TITLES=["接取法器之巅","原金龙塔浮云真人复命","当面领取入塔试炼","到原通灵宝箱点击抽签","送原宝签复命","接受初见佛宝","当面确认浮云本机转送","原塔顶舍利童子复命","三条已结，6185严格待原试炼证据"]
const MAX=999999999
var source=S.new()
var config={}
var step=100
var contact_proof={}
var transfer_proof={}
var npc_proof={}
func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func integer(n,lo:int,hi:int)->bool:return Role._exact_int(n,lo,hi)
static func hex(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number() and s==s.to_lower()
static func policy()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.size()!=8 or b.get("schema")!="kx.local-tower-entry/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var text=f.get_as_text();var o=JSON.parse_string(text)
		if not o is Dictionary:return {}
		for k in o:
			if k=="schema" or not b.has(k) or text.count('"'+str(k)+'"')!=1:return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or not b.get("local_link_enabled") is bool or not b.get("local_npc_send_enabled") is bool or b.get("admission_mode") not in ["actual_5670","historical_strict"]:return {}
	for pair in [["hero_xp_divisor",100000],["silver_divisor",100000],["station_radius",20]]:
		if not integer(b.get(pair[0]),1,pair[1]):return {}
		b[pair[0]]=int(b[pair[0]])
	return b
func set_source(s,level_step:int):source=s;config=policy();step=level_step;cancel()
func cancel():contact_proof={};transfer_proof={};npc_proof={}
static func token_uid(uid:String)->String:return JSON.stringify([uid,"6182","1782",S.TOKEN,1],"",true).sha256_text()
func _paid(r,id:String,uid:String)->bool:
	var a:Dictionary=source.quests[id]
	if not r is Dictionary or r.size()!=8 or r.get("id")!=id or r.get("original_xp")!=a.xp or r.get("original_gold")!=a.gold or not integer(r.get("xp_divisor"),1,100000) or not integer(r.get("silver_divisor"),1,100000):return false
	var xp=floori(float(a.xp)/int(r.xp_divisor));var silver=floori(float(a.gold)/int(r.silver_divisor))
	return integer(r.get("xp"),0,xp) and integer(r.get("silver"),silver,silver) and r.get("token")== (token_uid(uid) if id=="6182" else "")
func state(p:Dictionary)->Dictionary:
	var stamp=source.receipt_stamp()
	if stamp=="" or Recovery.locked(p) or Role.opening_mode(p)!="adventure" or Owner.owner(p)=="" or not p.get("inventory") is Dictionary or not integer(p.inventory.get(S.TOKEN,0),0,0):return {}
	if not p.has(KEY):return {"v":1,"owner":Owner.owner(p),"uid":"","stamp":stamp,"phase":0,"bag":{},"paid":{}}
	var d=p[KEY]
	if not d is Dictionary or d.get("v")!=1 or d.get("owner")!=Owner.owner(p) or not hex(d.get("uid")) or d.get("stamp")!=stamp or not integer(d.get("phase"),1,8) or not d.get("bag") is Dictionary or not d.get("paid") is Dictionary:return {}
	var phase=int(d.phase)
	if d.size()!=(8 if phase>=7 else 7):return {}
	if phase>=7:
		if not Send.valid(d,d.get("send")):return {}
	elif d.has("send"):return {}
	if phase==4:
		if d.bag.size()!=3 or d.bag.get("id")!=S.TOKEN or not integer(d.bag.get("count"),1,1) or d.bag.get("uid")!=token_uid(d.uid):return {}
	elif not d.bag.is_empty():return {}
	if d.paid.size()!=(0 if phase<2 else (1 if phase<5 else (2 if phase<8 else 3))):return {}
	if phase>=2 and not _paid(d.paid.get("6175"),"6175",d.uid):return {}
	if phase>=5 and not _paid(d.paid.get("6182"),"6182",d.uid):return {}
	if phase==8 and not _paid(d.paid.get("6184"),"6184",d.uid):return {}
	return d
func status(p:Dictionary)->Dictionary:
	if not source.source_ok:return no("；".join(source.gaps) if not source.gaps.is_empty() else "待核真实原金龙塔来源。")
	if config.is_empty() or not config.enabled:return no("本机入口无效或关闭。")
	if Recovery.locked(p) or Role.opening_mode(p)!="adventure" or not integer(p.get("level"),45,300):return no("仅本人正式冒险且未封存的原45–300级角色。")
	var d=state(p)
	if d.is_empty():return no("缺实际封灵岛/金龙塔原DMAP或原任务/签身份不同；不补造。"+"；".join(source.gaps))
	var phase=int(d.phase);var r={"ok":true,"phase":phase,"id":"6175" if phase<2 else ("6182" if phase<5 else "6184"),"target":TARGETS[phase] if phase<8 else {},"title":TITLES[phase],"done":phase==8,"ledger":d,"blocked":""}
	if phase<8 and config.admission_mode=="historical_strict":r.blocked="旧40级且完成封灵岛的旧资料与5670不同；原旧版链前置尚未证，不伪过。"
	elif phase<2 and not config.local_link_enabled:r.blocked="两原关系记录不互签；独立本机行旅默认关闭，明确选择后才实际走图。"
	elif phase in [5,6] and not config.local_npc_send_enabled:r.blocked="6184本机模拟原浮云NPC送至塔顶默认关闭；明确开启且两实际原图齐才获接取/送。"
	for k in (["2050","2060"] if phase<5 else ["2060","10080"]):
		if phase<8 and (not source.maps[k].file_exists or source.maps[k].actual_refs!=int(source.maps[k].refs)):r.blocked="原主地表文件缺件："+source.maps[k].physical
	if phase==7 and (source.maps["2060"].digest!=d.send.source_sha or source.maps["10080"].digest!=d.send.target_sha):r.blocked="本人既有NPC转送原图来源改变；旧签保留，不借新图。 "
	return r
func current(p:Dictionary)->bool:
	return config==policy() and source.fresh() and not state(p).is_empty()
## Ordinary physical selection of unique 2050 can prove only its sole original
## map domain, never a server teleport. Shared dragon requires explicit arrival.
func logical(v:Dictionary)->String:
	var known=str(v.get("known_travel_domain",""));var map_:String=str(v.get("map",""))
	for d in ["2050","2060","10080"]:
		if not source.maps.has(d) or source.maps[d].physical!=map_:continue
		if known==d or (known=="" and source.maps[d].domains==[d]):return d
	return ""
func normal(w)->bool:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or w._merchant_open() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var v=w.state();var d=logical(v)
	return d!="" and v.get("source")==source.root and str(v.get("supplement_root","")).replace("\\","/").trim_suffix("/")==source.extra.replace("\\","/").trim_suffix("/") and v.get("external",false) and not v.get("tour",true) and not v.get("engaged",true) and not v.get("jumping",false) and not v.get("sword_flying",false) and v.get("steps_left")==0 and v.get("tile_references",0)>0 and v.get("tile_present")==v.get("tile_references") and w._loaded_dmap==source.maps[d].digest
func here(w,n:Dictionary)->bool:
	if not normal(w) or n.is_empty():return false
	var v=w.state();var goal=Vector2i(n.cell[0],n.cell[1])
	if logical(v)!=n.map or v.get("poi_domain")!=n.map or v.get("poi_npc_id")!=n.id or v.get("poi_cell")!=n.cell or not w.is_reachable_cell(goal) or not w.can_talk_source_quest(false):return false
	var a=v.get("cell",[])
	if not a is Array or a.size()!=2:return false
	var at=Vector2i(int(a[0]),int(a[1]))
	return maxi(absi(at.x-goal.x),absi(at.y-goal.y))<=1 and (at==goal or w._can_step(at,goal))
## Original 6182 explicitly identifies the chest as an objective, NOT a
## Begin/FinishNPC endpoint. Do not pretend the generic quest index links it,
## and do not enable every non-quest marker. Only the exact reviewed flag.
static func chest_card(r:Dictionary)->bool:
	return r.get("kind")=="原NPC图标" and str(r.get("map_id",""))=="2060" and str(r.get("npc_id",""))=="1782" and r.get("cell")==[113,130] and r.get("reachable",false)
func route(p:Dictionary,w)->bool:
	cancel();var q=status(p)
	if not q.ok or q.done or q.blocked!="" or not current(p) or not normal(w) or logical(w.state())!=q.target.map or not source.terrain(q.target.map).ok:return false
	if q.phase==3:
		if q.target!=S.CHEST or source.quests["6182"].row.intention0!="点击[npc 通灵宝箱 1782 2060 113 130]，获得通灵宝签[chk_item 1 2011036 1]":return false
		# The source audit above has already verified this exact original
		# MapFlagNPC and original intention. The genuine world index must
		# still expose the same reachable flag, not a name-only substitute.
		w._ensure_poi_dialog()
		if w._poi_dialog._worker!=null:return false
		if not w._poi_dialog._loaded or w._poi_dialog._root!=source.root:
			w._poi_dialog.db.load_local(source.root);w._poi_dialog._root=source.root;w._poi_dialog._loaded=true
		for r in w._poi_dialog.db.cards(w,"2060"):
			if not chest_card(r):continue
			var t=Vector2i(113,130)
			if not w.is_reachable_cell(t) or not w.move_to_cell(t,false,false):return false
			w._apply_poi("2060",t,"原6182通灵宝箱","1782");return true
		return false
	return w.navigate_source_quest(q.target.map,q.target.id,Vector2i(q.target.cell[0],q.target.cell[1]))
func contact(p:Dictionary,w,domain:String,npc:String,point_:Vector2i)->bool:
	contact_proof={};var q=status(p)
	if not q.ok or q.done or q.blocked!="" or not current(p) or not here(w,q.target) or q.target.map!=domain or q.target.id!=npc or q.target.cell!=[point_.x,point_.y] or not source.terrain(domain).ok:return false
	contact_proof={"phase":q.phase,"world":w.get_instance_id(),"profile":p.duplicate(true)}
	return true
func _quote(p:Dictionary,id:String)->Dictionary:
	if not integer(p.get("gold"),0,MAX) or not integer(step,1,1000000):return no("人物经验/银配置有误。")
	var a:Dictionary=source.quests[id]
	var xpdiv=int(config.hero_xp_divisor);var sdiv=int(config.silver_divisor)
	var xp=floori(float(a.xp)/xpdiv);var silver=floori(float(a.gold)/sdiv)
	if int(p.gold)>MAX-silver:return no("当前银容量不足；完整奖励待领取。")
	var x=XP.hero_preview(p,xp,step,300)
	if not x.ok:return x
	return {"ok":true,"xp":int(x.accepted),"silver":silver,"xp_divisor":xpdiv,"silver_divisor":sdiv,"xp_requested":xp}
func confirm(p:Dictionary,w,writer:Callable)->Dictionary:
	var q=status(p)
	if not q.ok or q.done or q.blocked!="" or not is_instance_valid(w) or not current(p) or not here(w,q.target) or contact_proof.get("phase")!=q.phase or contact_proof.get("world")!=w.get_instance_id() or not Compare.same_data(contact_proof.get("profile",{}),p) or not source.terrain(q.target.map).ok or not writer.is_valid():return no("须按真实原NPC／原箱脚格F接触，本人确认且当前档不变。")
	# First acceptance requires BOTH real maps and exact original paths; no
	# half-start forced by an index without a decoded destination.
	if q.phase==0 and not source.terrain("2060").ok:return no("金龙塔真实原地表尚不全，未受领。")
	if q.phase==5 and not source.terrain("10080").ok:return no("塔顶真实原地表尚不全，未接。")
	if q.phase==6:return no("须使用明确本人NPC转送确认，不以普通对话假装到达。")
	var c=p.duplicate(true);var d=q.ledger.duplicate(true);var msg=""
	if q.phase==0:
		d.uid=Crypto.new().generate_random_bytes(32).hex_encode()
		if not hex(d.uid):return no("独立任务UID创建失败。")
		msg="已当面接取5670独立法器之巅；不是替代前段任务。"
	elif q.phase==2:msg="已在浮云真人处受领入塔试炼，真实去旁边通灵宝箱。"
	elif q.phase==5:msg="已凭真实6182接取初见佛宝；需本人明确浮云NPC送到真实塔顶域。 "
	elif q.phase==3:
		d.bag={"id":S.TOKEN,"count":1,"uid":token_uid(d.uid)}
		msg="原通灵宝箱实际按F后点击，独立通灵宝签×1；不制造其他随机奖。"
	else:
		var x=_quote(p,q.id)
		if not x.ok:return x
		var a=source.quests[q.id];var grant=XP.apply_hero(c,x.xp_requested,step,300)
		if not grant.ok or grant.accepted!=x.xp:return no("本机经验实际入账与报价不同。")
		c.gold=int(c.gold)+x.silver
		var item=str(d.bag.uid) if q.phase==4 else ""
		d.paid[q.id]={"id":q.id,"original_xp":int(a.xp),"original_gold":int(a.gold),"xp_divisor":x.xp_divisor,"silver_divisor":x.silver_divisor,"xp":x.xp,"silver":x.silver,"token":item}
		d.bag={}
		msg="原NPC实际结算 "+q.id+"：经验+%d，银+%d。没有授渡劫资格或额外贡献。"%[x.xp,x.silver]
	d.phase=int(d.phase)+1;c[KEY]=d
	if not current(p) or state(c).is_empty():return no("拟提交的原任务账或当前原来源发生变化，不改。")
	var saved=writer.call(c)
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，旧任务/签与人物保留。")
	p.assign(c);cancel();return {"ok":true,"message":msg}
## Only explicit independent local walk-to-station crossing. Ordinary map
## selector is sufficient for unique 2050, not for the shared 2060/6060.
func travel_plan(p:Dictionary,w)->Dictionary:
	var q=status(p)
	if not q.ok or q.done or q.blocked!="" or not current(p) or not config.local_link_enabled or not normal(w):return no("须已核两图和人物，明确本机行旅，非原R门。")
	var v=w.state();var origin=logical(v);var dest=q.target.map
	if q.phase==7 and origin=="2050":dest="2060" # actual lower-tower NPC may resend; no direct island-to-top shortcut
	if origin not in ["2050","2060"] or dest not in ["2050","2060"]:return no("塔顶仅走独立真NPC转送，不使用此地面站跨图。")
	if origin==dest or source.maps[dest].physical not in w._available or not w._travel_allowed(source.maps[dest].physical):return no("不需要跨图，或原目的图当前不能进入。")
	var cargo=Cargo.status(p)
	if not cargo.ok or int(cargo.get("cargo",0))!=0:return no("本机行旅不跨图运货。")
	var terrain={};var helper=Station.new();helper.policy={"enabled":true,"radius":int(config.station_radius)};helper.reader=Reader.new();helper.reader.open(source.root,source.extra)
	var flags=Flags.new();flags.scan(source.root)
	if not flags.fresh():return no("原NPC旗标来源未核。")
	for d in [origin,dest]:
		var t=source.terrain(d)
		if not t.ok:return t
		terrain[d]=t
		var avoid=[]
		for alias in source.maps[d].domains:
			for f in flags.flags.get(alias,[]):avoid.append(f.cell)
			for collection in [source.native.proof.route_cells,source.native.proof.steps]:
				for key in collection:
					if key.get_slice(":",0)!=alias:continue
					var a=key.get_slice(":",1).split(",");avoid.append(Vector2i(int(a[0]),int(a[1])))
		for prop in t.raw.get("props",[]):avoid.append(prop.get("at",Vector2i(-1,-1)))
		var start=Vector2i(S.MONK.cell[0],S.MONK.cell[1]) if d=="2050" else Vector2i(S.CLOUD.cell[0],S.CLOUD.cell[1])
		var goals=[] if d=="2050" else [Vector2i(S.CHEST.cell[0],S.CHEST.cell[1])]
		var m={"id":source.maps[d].physical,"terrain":{"raw":t.raw,"start":start},"anchor":Vector2i(60,75) if d=="2050" else Vector2i(192,175),"avoid":avoid,"goals":goals}
		if not helper.station(d,m):return no("原触发区域附近没有与原NPC/箱相连的可见安全站。")
	var rec=helper.proof[origin];var st:Vector2i=rec.station;var land:Vector2i=helper.proof[dest].station
	if not w.is_reachable_cell(st):return no("当前实际角色无法走到安全站。")
	var at=v.get("cell")==[st.x,st.y] and v.get("poi_cell")==[st.x,st.y] and v.get("poi_domain")==origin and v.get("poi_npc_id")=="" and w._feet.distance_to(w._xy(st))<0.5
	var proof={"phase":q.phase,"mode":"cross" if at else "walk","from":origin,"to":dest,"station":[st.x,st.y],"landing":[land.x,land.y],"from_sha":rec.digest,"to_sha":helper.proof[dest].digest}
	return {"ok":true,"q":proof,"raw":terrain[dest].raw,"reader":helper.reader}
func travel_request(p:Dictionary,w)->Dictionary:
	cancel();var r=travel_plan(p,w)
	if not r.ok:return r
	var q=r.q
	if q.mode=="walk":
		var st=Vector2i(q.station[0],q.station[1])
		if not w.move_to_cell(st,false,false):return no("当前地图不允许实际走到站。")
		w._apply_poi(q.from,st,"◇ 金龙塔本机行旅（不是原R门）","")
	else:transfer_proof={"q":q.duplicate(true),"world":w.get_instance_id(),"profile":p.duplicate(true)}
	return {"ok":true,"mode":q.mode,"to":q.to,"message":"实际走到本机安全站以后再点确认。" if q.mode=="walk" else "当前两实际原地表/脚格已核；明确本人确认跨图，不是原传送。"}
func travel_confirm(p:Dictionary,w)->bool:
	var old=transfer_proof;transfer_proof={}
	if old.is_empty() or not is_instance_valid(w) or old.world!=w.get_instance_id() or not Compare.same_data(old.profile,p) or not w._travel_persist.is_valid():return false
	var t=travel_plan(p,w)
	if not t.ok or t.q.mode!="cross" or not Compare.same_data(t.q,old.q):return false
	var q=t.q;var land=Vector2i(q.landing[0],q.landing[1]);var record={"map":source.maps[q.to].physical,"cell":q.landing,"leader":w._avatar_index,"zoom":1.1,"logical_arrival":q.to}
	cancel()
	return w._install_map(record.map,land,q.to,t.raw,w._travel_persist.bind(record),t.reader,q.to_sha,false)
## Future successor can only consume actual paid 6182, never infer progress
## from being at the tower or holding an unrelated generic object.
func paid_predecessor(p:Dictionary,id:String)->bool:
	if id not in S.LIVE_IDS or not source.fresh() or not source.terrain("2050").ok or not source.terrain("2060").ok:return false
	var d=state(p)
	if id=="6184" and not source.terrain("10080").ok:return false
	return not d.is_empty() and int(d.phase)>=(2 if id=="6175" else (5 if id=="6182" else 8)) and d.paid.has(id)
## 6184 has an original text instruction to be sent upstairs by 浮云真人.
## The precise landing is not recovered; a strictly separate local consented
## route chooses a real source-safe cell in **10080**, not another alias.
func npc_resend_route(p:Dictionary,w)->bool:
	cancel();var q=status(p)
	if not q.ok or q.phase!=7 or q.blocked!="" or not config.local_npc_send_enabled or not current(p) or not normal(w) or logical(w.state())!="2060" or not source.terrain("2060").ok:return false
	return w.navigate_source_quest(S.CLOUD.map,S.CLOUD.id,Vector2i(S.CLOUD.cell[0],S.CLOUD.cell[1]))
func npc_resend_contact(p:Dictionary,w,domain:String,id:String,point_:Vector2i)->bool:
	contact_proof={};var q=status(p)
	if not q.ok or q.phase!=7 or q.blocked!="" or not config.local_npc_send_enabled or not current(p) or not here(w,S.CLOUD) or domain!="2060" or id!="1778" or point_!=Vector2i(116,129) or not source.terrain("2060").ok:return false
	contact_proof={"phase":7,"world":w.get_instance_id(),"profile":p.duplicate(true),"resend":true};return true
func npc_plan(p:Dictionary,w)->Dictionary:
	var q=status(p)
	if not q.ok or q.blocked!="" or q.phase not in [6,7] or not config.local_npc_send_enabled or not is_instance_valid(w) or not current(p) or not here(w,S.CLOUD) or contact_proof.get("phase")!=q.phase or contact_proof.get("world")!=w.get_instance_id() or not Compare.same_data(contact_proof.get("profile",{}),p) or (q.phase==7 and not contact_proof.get("resend",false)):return no("须本人真已接6184或合法再次转送，真浮云NPC现场F及明确本机选项。")
	if source.maps["10080"].physical not in w._available or not w._travel_allowed(source.maps["10080"].physical):return no("真实塔顶当前不可进入。")
	var cargo=Cargo.status(p)
	if not cargo.ok or int(cargo.get("cargo",0))!=0:return no("本机NPC转送不得运货。")
	var origin=source.terrain("2060");var dest=source.terrain("10080")
	if not origin.ok:return origin
	if not dest.ok:return dest
	if w._loaded_dmap!=origin.target_digest:return no("实际金龙塔原场景地址发生变化。")
	var helper=Station.new();helper.policy={"enabled":true,"radius":int(config.station_radius)};helper.reader=Reader.new();helper.reader.open(source.root,source.extra)
	var flags=Flags.new();flags.scan(source.root)
	if not flags.fresh():return no("原NPC旗标来源未核。")
	var avoid=[]
	for alias in source.maps["10080"].domains:
		for f in flags.flags.get(alias,[]):avoid.append(f.cell)
		for collection in [source.native.proof.route_cells,source.native.proof.steps]:
			for key in collection:
				if key.get_slice(":",0)!=alias:continue
				var a=key.get_slice(":",1).split(",");avoid.append(Vector2i(int(a[0]),int(a[1])))
	for prop in dest.raw.get("props",[]):avoid.append(prop.get("at",Vector2i(-1,-1)))
	var start:Vector2i=helper.reader.spawn_cell(dest.raw)
	if start.x<0:return no("真实塔顶没有合法原网格普通落点。")
	var goal=Vector2i(S.CHILD.cell[0],S.CHILD.cell[1])
	var m={"id":"dragon-boss","terrain":{"raw":dest.raw,"start":start},"anchor":goal,"avoid":avoid,"goals":[goal]}
	if not helper.station("10080",m):return no("原舍利童子周边没有同时连通实际网格及可见路径的安全本机落脚。")
	var rec=helper.proof["10080"];var cell:Vector2i=rec.station
	if rec.digest!=dest.target_digest:return no("实际原塔顶在读取时变化。")
	var send=Send.make(q.ledger.uid,origin.target_digest,dest.target_digest,[cell.x,cell.y])
	if q.phase==7 and not Compare.same_data(send,q.ledger.send):return no("本人已签转送的真实原图/可见落点不同；保留旧记录，不替换。")
	return {"ok":true,"send":send,"phase":q.phase,"raw":dest.raw,"reader":helper.reader}
func npc_quote(p:Dictionary,w)->Dictionary:
	npc_proof={};var a=npc_plan(p,w)
	if not a.ok:return a
	npc_proof={"phase":a.phase,"send":a.send.duplicate(true),"world":w.get_instance_id(),"profile":p.duplicate(true)}
	return {"ok":true,"message":"已核实际浮云真人现场及两真实原图、塔顶安全原脚格。确认本机模拟原NPC转送10080（非原R门）；不自动领奖。" if a.phase==6 else "再次由原浮云NPC送达同一已核10080原落脚，旧转送UID不变、不多发奖。"}
func npc_send_confirm(p:Dictionary,w,writer:Callable)->Dictionary:
	var old=npc_proof;npc_proof={}
	if old.is_empty() or not is_instance_valid(w) or old.world!=w.get_instance_id() or not Compare.same_data(old.profile,p):return no("本人原NPC转送报价已失效。")
	var a=npc_plan(p,w)
	if not a.ok:return a
	if old.phase!=a.phase or not Compare.same_data(old.send,a.send):return no("实际目标地表、脚格或任务变化，未发生转送。")
	var send:Dictionary=a.send;var land=Vector2i(int(send.landing[0]),int(send.landing[1]))
	var record={"map":"dragon-boss","cell":send.landing.duplicate(),"leader":w._avatar_index,"zoom":1.1,"logical_arrival":"10080"}
	var commit:Callable
	var candidate={}
	if a.phase==6:
		if not writer.is_valid():return no("任务原子落点写入器不可用。")
		candidate=p.duplicate(true);candidate[KEY].phase=7;candidate[KEY].send=send.duplicate(true)
		var state_before=w.state();state_before["loaded_dmap_sha256"]=w._loaded_dmap
		if state(candidate).is_empty() or not Send.validate_transition(p,candidate,record,state_before):return no("拟转送候选原NPC/本人任务/实际地图绑定未通过。")
		commit=writer.bind(candidate,record)
	else:
		if not w._travel_persist.is_valid():return no("真实再次转送写入器不可用。")
		commit=w._travel_persist.bind(record)
	if not w._install_map("dragon-boss",land,"10080",a.raw,commit,a.reader,send.target_sha,false):
		return no("原图或实际转场写入未通过；保留来源与旧记录。若落点已写入请冷开原档，不再授标。")
	if a.phase==6:p.assign(candidate)
	cancel()
	return {"ok":true,"message":"实际原NPC本机转送与本人任务标记一次落盘；去原舍利童子F复命。" if a.phase==6 else "已再次送真实塔顶同一已签落脚，未重复发标记。"}
