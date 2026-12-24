extends RefCounted
const H=preload("res://game/school_heart_ledger.gd")
const S=preload("res://quests/school_hearts/source.gd")
const Seal=preload("res://quests/cultivation_story/contract.gd")
const XP=preload("res://game/experience_progression.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Native=preload("res://world/native_gate.gd")
const Eggs=preload("res://game/egg_package.gd")
var source=S.new()
var step=100
var contact_witness={}
func no(s:String)->Dictionary:return H.no(s)
func set_source(s,legacy:int):source=s;step=legacy;cancel()
func cancel():contact_witness={}
func state(p:Dictionary)->Dictionary:
	if Seal.sealed(p) or H.Role.opening_mode(p)!="adventure" or H.school(p)!=source.active or not source.source_ok:return {}
	var q=H.inspect(p)
	if q.is_empty():return {}
	if int(q.record.phase)>0 and (source.stamp()=="" or q.record.map_stamp!=source.stamp()):return {}
	return q
func goal(p:Dictionary)->Dictionary:
	var d=state(p);if d.is_empty():return {}
	var s=source.active;var phase=int(d.record.phase)
	if phase<2:return S.target(s,phase==0)
	if phase==3 and s!=5 and d.record.trades.values().any(func(r):return r.opened):return S.target(s,false)
	return S.CITY.duplicate(true) if phase in [2,3,4] and d.hearts>=2 else {}
func status(p:Dictionary)->Dictionary:
	var d=state(p)
	if d.is_empty():return no("原表、当前门派原图或实际心包账不符；保留旧存档。" if source.source_ok else str(source.gaps.get("source","尚未核原师门资料。")))
	var phase=int(d.record.phase);var target=goal(p);var block=""
	if not H.int_(p.get("level"),50,300):block="原任务要求正式人物50～300级。"
	elif target.has("map") and not source.checks.has(target.map):block=str(source.gaps.get(target.map,"缺对应原地面和可达NPC。"))
	return {"ok":true,"phase":phase,"school":source.active,"target":target,"record":d.record,"packs":d.packs,"hearts":d.hearts,"boxes":d.boxes,"blocked":block,"locked_second":source.active==5}
func normal(w,domain:String)->bool:
	if not source.checks.has(domain) or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var v=w.state();var rec=source.checks[domain];var physical=S.physical(domain)
	return v.get("map")==physical and Native.allows_domain(str(v.get("known_travel_domain","")),domain,source.native.by_file[physical]) and v.get("external",false) and v.get("source")==source.root and str(v.get("supplement_root","")).replace("\\","/").trim_suffix("/")==source.extra.replace("\\","/").trim_suffix("/") and not v.get("tour",true) and not v.get("engaged",true) and not v.get("jumping",false) and not v.get("sword_flying",false) and v.get("steps_left",1)==0 and not w._merchant_open() and w._loaded_dmap==rec.dmap and v.get("tile_references")==rec.terrain.total and v.get("tile_present")==rec.terrain.total
func at(w,n:Dictionary)->bool:
	if n.is_empty() or not normal(w,n.map):return false
	var v=w.state();var t=Vector2i(n.cell[0],n.cell[1]);var c=v.get("cell",[])
	if v.get("poi_domain")!=n.map or v.get("poi_npc_id")!=n.id or v.get("poi_cell")!=n.cell or not w.can_talk_source_quest(false) or not w.is_reachable_cell(t) or c.size()!=2:return false
	var a=Vector2i(c[0],c[1]);return maxi(absi(a.x-t.x),absi(a.y-t.y))<=1 and (a==t or w._can_step(a,t))
func eligible(p:Dictionary)->bool:return H.int_(p.get("level"),50,300) and not state(p).is_empty()
func route(p:Dictionary,w,n:Dictionary)->bool:
	cancel()
	if not eligible(p) or n.is_empty() or (n!=goal(p) and n!=S.CITY) or not source.fresh(n.map) or not normal(w,n.map):return false
	var t=Vector2i(n.cell[0],n.cell[1])
	if n!=S.CITY:return w.navigate_source_quest(n.map,n.id,t)
	# 4705 occurs in ten exact objective tokens, not Begin/FinishNpcID.
	# The old generic index intentionally excludes objective-only entries.
	# Accept this one independently proved original flag, no generic broadening.
	w._ensure_poi_dialog()
	if w._poi_dialog._worker!=null:return false
	if not w._poi_dialog._loaded or w._poi_dialog._root!=source.root:
		w._poi_dialog.db.load_local(source.root);w._poi_dialog._root=source.root;w._poi_dialog._loaded=true
	for card in w._poi_dialog.db.cards(w,n.map):
		if card.kind=="原NPC图标" and str(card.get("npc_id"))==n.id and card.cell==n.cell and card.reachable and w.move_to_cell(t):
			w._apply_poi(n.map,t,n.name,n.id);return true
	return false
func contact(p:Dictionary,w,dom:String,id:String,pos:Vector2i)->bool:
	cancel()
	if not eligible(p):return false
	var n=goal(p)
	if dom==S.CITY.map and id==S.CITY.id and state(p).record.phase>=2:n=S.CITY
	if n.is_empty() or n.map!=dom or n.id!=id or n.cell!=[pos.x,pos.y] or not at(w,n) or not source.fresh(dom):return false
	contact_witness={"n":n.duplicate(true),"p":p.duplicate(true),"w":w.get_instance_id()};return true
func witnessed(p:Dictionary,w,n:Dictionary)->bool:
	return eligible(p) and at(w,n) and source.fresh(n.map) and contact_witness.get("n")==n and contact_witness.get("w")==w.get_instance_id() and Compare.same_data(contact_witness.get("p",{}),p)
func saved(p:Dictionary,c:Dictionary,writer:Callable,msg:String)->Dictionary:
	if H.inspect(c).is_empty() or not writer.is_valid():return no("候选心包/代币/任务签收无法守恒；未写入。")
	var r=writer.call(c);if not r is Dictionary or r.get("ok")!=true:return no("保存失败；原任务、蛋心、礼包和奖项完整保留。")
	p.assign(c);cancel();return {"ok":true,"message":msg}
func quest_confirm(p:Dictionary,w,writer:Callable)->Dictionary:
	var d=state(p);if d.is_empty():return no("原任务账未核。")
	var phase=int(d.record.phase);var n=goal(p)
	if n.is_empty() or n==S.CITY or phase not in [0,1,3] or not witnessed(p,w,n):return no("须实际走到当前原NPC、按F再确认。")
	var c=p.duplicate(true);var ledger=d.record.duplicate(true)
	if phase==0:
		ledger.uid=Crypto.new().generate_random_bytes(32).hex_encode();ledger.map_stamp=source.stamp();ledger.phase=1;c[H.KEY]=ledger
		return saved(p,c,writer,"本人正式领受原师门教诲。")
	if phase==3 and (source.active==5 or not ledger.trades.values().any(func(r):return r.opened)):return no("原前置未证或还没有真实兑换并拆成原蛋，不发第二奖。")
	var id=H.quest_id(source.active,phase==3);var xp=750 if phase==3 else 300
	if ledger.grants.has(id) or d.packs!=0:return no("原礼包尚在或奖项已发，原账保留。")
	var r=XP.apply_hero(c,floori(float(xp)/int(source.policy.hero_xp_divisor)),step,300)
	if not r.ok:return no(r.message)
	ledger.grants[id]={"quest":id,"uid":H.receipt_uid(ledger,id),"original_xp":xp,"xp_divisor":source.policy.hero_xp_divisor,"xp":int(r.accepted),"opened":false}
	ledger.phase=2 if phase==1 else 4;H.set_count(c,H.PACK,1);c[H.KEY]=ledger
	return saved(p,c,writer,"原任务%s：实际五行蛋宠之心礼包×1；本机经验+%d（原%d），已保存。"%[id,r.accepted,xp])
static func pack_quote(p:Dictionary,s)->Dictionary:
	if Seal.sealed(p) or H.Role.opening_mode(p)!="adventure" or s==null or s.policy.is_empty() or not s.policy.enabled or s.policy!=S.config() or not s.source_ok or not s.src.is_current():return H.no("当前人物或原心包来源不可核，不拆。")
	var q=H.inspect(p);if q.is_empty() or q.packs!=1:return H.no("没有本人已发原礼包，或实物账异常。")
	for id in q.record.grants:
		if not q.record.grants[id].opened:return {"ok":true,"id":id,"uid":q.record.grants[id].uid,"hearts":q.hearts,"owner":q.record.owner,"message":"确认使用该真实原心包，取得5个蛋宠之心。"}
	return H.no("原礼包已用。")
static func pack_open(p:Dictionary,s,quoted:Dictionary)->Dictionary:
	var q=pack_quote(p,s)
	if not q.get("ok",false) or not Compare.same_data(q,quoted):return H.no("原包确认已失效或已使用，未消耗。")
	var c=p.duplicate(true);var d=H.inspect(c).record.duplicate(true)
	d.grants[q.id].opened=true;c[H.KEY]=d;H.set_count(c,H.PACK,0);H.set_count(c,H.HEART,int(q.hearts)+5)
	if H.inspect(c).is_empty():return H.no("兑换前原物数量候选无效。")
	return {"ok":true,"profile":c,"message":"实际原礼包×1→蛋宠之心×5，不重复发放。"}
func trade_quote(p:Dictionary,w,model,box:String)->Dictionary:
	var d=state(p)
	if d.is_empty() or int(d.record.phase)<2 or not witnessed(p,w,S.CITY) or not source.policy.local_minimum_exchange:return no("须本人实际到仙隐1000益悠、按F确认，且启用明确本机最低代币定价。")
	if not H.BOXES.has(box) or model==null or model.root!=source.root or not model.heart_rows.has(box) or not model.fresh(true) or model.ledger(p).is_empty():return no("该原交易礼包/物种/蛋外键未核，保留现有蛋心。")
	var f=H.BOXES[box];var cost=int(source.policy.bear_hearts if box=="2001219" else source.policy.sheep_hearts)
	if d.hearts<cost or int(d.boxes.get(box,0))>0:return no("实际蛋宠之心不足，或同种未拆礼包仍在背包。")
	return {"ok":true,"box":box,"egg":f.egg,"cost":cost,"price_basis":"local_minimum_configured","binding":model.heart_rows[box].binding,"number":d.record.trades.size()+1,"hearts":d.hearts,"message":"明确本机价%d蛋宠之心→%s礼包1份。原最低代币%d／最低金币%d不等于官服最终价；本笔不扣任何金币、灵石、仙元。"%[cost,f.name,f.minimum,f.minimum_gold]}
func trade_confirm(p:Dictionary,w,model,quoted:Dictionary,writer:Callable)->Dictionary:
	var q=trade_quote(p,w,model,str(quoted.get("box","")))
	if not q.ok:return q
	if not Compare.same_data(q,quoted):return no("实际货品/价格或请求变更，不消费。")
	var c=p.duplicate(true);var d=H.inspect(c).record.duplicate(true)
	var rec={"uid":H.trade_uid(d,q.number,q.box),"box":q.box,"egg":q.egg,"cost":q.cost,"price_basis":q.price_basis,"binding":q.binding,"opened":false,"hatch_serial":0,"hatch_uid":""}
	d.trades[str(q.number)]=rec;d.phase=maxi(3,int(d.phase));c[H.KEY]=d;H.set_count(c,H.HEART,int(q.hearts)-int(q.cost));H.set_count(c,q.box,1)
	if model.ledger(c).is_empty():return no("同源实物/蛋/余额检查失败；原蛋心保留。")
	return saved(p,c,writer,"实际扣%d蛋宠之心；原%s蛋宠礼包×1进背包。"%[q.cost,H.BOXES[q.box].name])
