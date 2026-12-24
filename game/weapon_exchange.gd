extends RefCounted
## Actual second-weapon command. Two distinct evidence-checked owned original simple weapons, including higher grades/levels.
const ID="change_weapon"
const W=preload("res://game/second_weapon_slot.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const Paths=preload("res://runtime/local_path.gd")
const Counter=preload("res://game/school_counter.gd")
const BASE="res://rules/weapon_exchange.json"
const LOCAL="user://weapon_exchange.local.json"
static func key(text:String)->String:
	var sections=0;var count_=0;var value="";var reading=false
	for line in text.split("\n",false):
		var v=line.strip_edges().to_upper()
		if v.begins_with("["):
			reading=v=="[CHG_WEAPON]"
			if reading:sections+=1
		elif reading and v.begins_with("KEY="):
			count_+=1;value=v.trim_prefix("KEY=").replace(" ","")
	return value if sections==1 and count_==1 else ""
static func parse(a,b)->Dictionary:
	if not a is Dictionary or a.size()!=3 or a.get("schema")!="kx.weapon-exchange/1" or not b is Dictionary:return {}
	var r:Dictionary=a.duplicate();r.erase("schema")
	for k in b:
		if not k in r:return {}
		r[k]=b[k]
	return r if r.get("enabled") is bool and r.get("cost") in ["consume_turn","free_once_per_round"] else {}
static func policy(root:String)->Dictionary:
	var path=Paths.file(root,"ini/HotKeySetting.ini") if not root.is_empty() else ""
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>65536 or key(f.get_buffer(f.get_length()).get_string_from_ascii())!="ALT,X":return {}
	var b={}
	if FileAccess.file_exists(LOCAL):
		var o=FileAccess.open(LOCAL,FileAccess.READ)
		if o==null or o.get_length()>8192:return {}
		b=JSON.parse_string(o.get_as_text())
	return parse(JSON.parse_string(FileAccess.get_file_as_string(BASE)),b)
static func enable(s,p:Dictionary,root:String)->void:
	if not p.has(W.KEY):return # legacy normal battle never scans or changes a weapon.
	var opts=policy(root)
	if not opts.get("enabled",false):s.weapon_note="本机未启用或未核换兵器按键/规则。";return
	if not W.valid(p):s.weapon_note="第二位的本人、实物、仓储或数量记录不一致；保留旧数据，不擅自补发。";return
	var main=Iron.hand(p);var second=str(p[W.KEY].item)
	var prim=W.piece(p,main);var alternate=W.piece(p,second)
	if prim.is_empty() or alternate.is_empty() or main==second or (int(prim.uid)>0 and int(prim.uid)==int(alternate.uid)):s.weapon_note="当前主手不是另一件可核实物，不能切换。";return
	var svc
	if School.eligible(p):
		svc=School.new()
		if not svc.load_catalog(root,p,s.book.socket_source.weapon_source.grade_source):s.weapon_note="本门原武器货架不可核实。";return
	else:
		svc=Iron.new()
		if not svc.load_catalog(root,Iron.candidate_look(p),s.book.socket_source.weapon_source.grade_source,p):s.weapon_note="原剑货架不可核实。";return
	var rows={};var hero=s.units.get("hero1",{})
	if hero.is_empty() or s.weapon_base_attack<1:return
	var known_melee=Counter.route(root);var ps=Counter.Lessons.settings()
	for id in [main,second]:
		var q=p.duplicate(true);q[W.HAND]=id
		var f=svc.facts_for(id)
		if f.is_empty() or not svc.equipped_state(q,true).ok or not W.A.usable(q,id,f) or Iron.mode(q,f)!=id or not W.effect_ready(p,id,s.book.addition_source,root):s.weapon_note="武器条件、已有效果或实际原表不齐；不强行只换名字。";return
		var row={"item":id,"name":str(f.name),"uid":int(W.piece(p,id).uid),"attack":Iron.attack(s.weapon_base_attack,q,f,s.book.addition_source),"visual":Iron.actor_visual(q,f,str(hero.source_appearance)),"melee":known_melee and id.left(3) not in ["500","431"],"verified_range":known_melee}
		if hero.has(Counter.Power.KEY) and not ps.is_empty():
			# Existing strength display is an entry snapshot including pet offices; change its weapon basis, not other participants.
			var saved=s.book.iron_weapon_facts;s.book.iron_weapon_facts=f
			var result=Counter.Power.read(q,s.book,s.units,ps)
			s.book.iron_weapon_facts=saved
			if result.is_empty():s.weapon_note="本机战力依据不可复算，未启用换兵器。";return
			row.power=result
		rows[id]=row
	s.weapon_pair={"owner":W.owner(p),"initial":main,"secondary":second,"active":main,"data":rows,"round":-1,"serial":0,"cost":opts.cost}
	hero.battle_weapon_item=main
static func can(s)->bool:
	var pair=s.weapon_pair
	if s.result!="" or s.actor!="hero1" or s.yuan_active!="hero" or pair.is_empty() or s.round_no==int(pair.round) or not s.units.has("hero1"):return false
	var u=s.units.hero1
	return u.get("id")=="hero1" and u.get("side")=="ally" and u.get("hp",0)>0 and u.get("battle_weapon_item","")==pair.active and pair.data.has(pair.active)
static func perform(s)->Dictionary:
	if not can(s):return s._err("当前无两个不同的本人实物，或本回合已经换兵器。")
	var p=s.weapon_pair;var before=p.data[p.active];var next=p.data[p.secondary if p.active==p.initial else p.initial]
	var u=s.units.hero1;var prior=int(u.atk);var delta=int(next.attack)-int(before.attack)
	if prior+delta<1:return s._err("当前攻击状态不允许安全换算；未消耗回合。")
	u.atk=prior+delta;u.right_hand=next.visual;u.battle_weapon_item=next.item
	if next.melee:u[Counter.MELEE]=true
	else:u.erase(Counter.MELEE)
	preload("res://game/pet_dao_reflect.gd").weapon(u,next.item if next.verified_range else "")
	if next.has("power"):u[Counter.Power.KEY]=next.power.duplicate(true)
	p.active=next.item;p.round=s.round_no;p.serial+=1
	var msg="%s：%s → %s（实际攻击 %d → %d）。"%[u.name,before.name,next.name,prior,u.atk]
	var events=[{"kind":ID,"skill":ID,"actor":"hero1","target":"hero1","amount":0,"from":before.item,"to":next.item,"from_uid":before.uid,"to_uid":next.uid,"atk_before":prior,"atk_after":u.atk,"serial":p.serial,"round":p.round}]
	if p.cost=="consume_turn":return s.finish_ground_action(events,u,msg)
	s.last_message=msg;return {"ok":true,"events":events,"result":s.result,"message":msg}
static func wear_hand(p:Dictionary,res:Dictionary)->String:
	var hand=str(p.get(W.HAND,""));var r=res.get("weapon_exchange",{})
	if not r is Dictionary or r.is_empty():return hand
	if not res.get("battle_id") is String or res.battle_id.is_empty() or r.get("battle_id")!=res.battle_id or not p.has(W.KEY) or not W.valid(p) or r.get("owner")!=W.owner(p) or r.get("initial")!=hand or not W.good_id(hand) or r.get("secondary")!=p[W.KEY].item or not W.A.number(r.get("serial"),1,10000) or r.get("active") not in [hand,r.secondary]:return hand
	var want=hand if int(r.serial)%2==0 else str(r.secondary)
	return want if r.active==want and not W.piece(p,want).is_empty() else hand
