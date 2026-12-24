extends RefCounted
## A grave token only exists on an active, original field body that actually fell in this battle.
## An automatically retired Yuan/hero is NOT a currently selectable grave on that seat.
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const IDS={"1000000":600,"1000010":1500,"1000020":3000}
const TAG="local_fallen_potion_subject"
const PREFIX="grave:"
const FILE="user://grave_potions.local.json"
static func opts(override_=null)->Dictionary:
	var r=JSON.parse_string(FileAccess.get_file_as_string("res://rules/grave_potions.json"))
	if not r is Dictionary or r.size()!=3 or r.get("schema")!="kx.grave-potions/1":return {}
	r.erase("schema")
	var q=override_
	if q==null:
		q={}
		if FileAccess.file_exists(FILE):
			var f=FileAccess.open(FILE,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			q=JSON.parse_string(f.get_as_text())
	if not q is Dictionary:return {}
	for k in q:
		if not r.has(k):return {}
		r[k]=q[k]
	return r if r.get("enabled") is bool and Role._exact_int(r.get("local_restore_pct"),1,100) else {}
static func legal(u:Dictionary)->bool:
	if u.get("id") not in ["hero1","hero2"] or u.get("side")!="ally" or str(u.get("source_type","")).is_empty():return false
	if u.get("source_type")=="yuan":return u.id=="hero1" and u.get("source_appearance")==Yuan.FACE
	return u.get("source_appearance") in Role.AVATARS
static func mark(s,u:Dictionary)->void:
	if s.battle_id=="" or not legal(u) or not is_same(s.units.get(u.id),u) or u.get("hp")!=0:return
	var prev=u.get(TAG,{})
	var serial=int(prev.get("serial",0))+1 if prev is Dictionary else 1
	u[TAG]={"ticket":s.battle_id,"seat":u.id,"appearance":u.source_appearance,"type":u.source_type,"round":s.round_no,"serial":serial}
static func subject(s,id:String)->Dictionary:
	if not id.begins_with(PREFIX) or s==null or s.battle_id=="" or s.result!="":return {}
	var seat=id.trim_prefix(PREFIX);var u=s.units.get(seat,{})
	if not u is Dictionary or not legal(u) or u.get("hp")!=0 or not Role._exact_int(u.get("max_hp"),1,1000000000):return {}
	var e=u.get(TAG,{})
	if not e is Dictionary or e.get("ticket")!=s.battle_id or e.get("seat")!=seat or e.get("appearance")!=u.source_appearance or e.get("type")!=u.source_type or not Role._exact_int(e.get("round"),1,s.round_no) or not Role._exact_int(e.get("serial"),1,10000):return {}
	return u
static func proof(s,u:Dictionary)->String:
	var t=u[TAG]
	return "%s/%s/%s/%s/%d/%d"%[t.ticket,t.seat,t.appearance,t.type,t.round,t.serial]
static func offer(service,p:Dictionary,s,id:String,target:String,token:String,root:String,ordinary:bool)->Dictionary:
	var o=opts()
	if not o.get("enabled",false) or not IDS.has(id) or not service.available(root,ordinary) or not service.items.has(id) or not service._valid(p):return service.err("未启用、不是三种原血瓶或真实来源/库存无效。")
	if token=="" or token!=service.turn_key(s) or token==service._ledger(p).last_turn:return service.err("当前人物回合已变化或已用药。")
	var user=s.units.get(s.actor,{});var u=subject(s,target)
	if u.is_empty() or u.id==s.actor or not legal(user) or user.get("hp",0)<=0 or user.get("sleep",0)>0 or user.get("bind",0)>0:return service.err("需有行动权的另一位在场人物；目标须是该场战斗实际倒地的人物或元婴。")
	var roe=service.items[id]
	if p.inventory.get(id,0)<1 or roe.get("stat")!="hp" or roe.get("amount")!=IDS[id]:return service.err("缺可核实物或原药量不符。")
	var amount=mini(int(u.max_hp),maxi(1,floori(float(IDS[id])*int(o.local_restore_pct)/100.0)))
	return {"ok":true,"grave":true,"actor":s.actor,"target":u.id,"who":u.name,"source_body":u.source_appearance,"source_type":u.source_type,"proof":proof(s,u),"name":roe.name,"from":0,"to":amount,"gain":amount,"nominal":IDS[id],"pct":int(o.local_restore_pct),"stat":"hp"}
static func execute(service,p:Dictionary,s,id:String,target:String,token:String,root:String,ordinary:bool,write:Callable)->Dictionary:
	var a=offer(service,p,s,id,target,token,root,ordinary)
	if not a.ok:return a
	var n=p.duplicate(true);var ledger=service._ledger(p)
	ledger.last_turn=token;ledger.last_grave={"ticket":s.battle_id,"turn":token,"item":id,"target":a.target,"proof":a.proof,"body":a.source_body,"from":0,"to":a.to,"actor":a.actor}
	n[service.KEY]=ledger;n.inventory[id]=int(n.inventory[id])-1
	if n.inventory[id]==0:n.inventory.erase(id)
	var u=s.units[a.target];var caster=s.units[s.actor]
	if not service._save(p,n,write):return service.err("写档失败；原药、墓中个体与本回合均未改变。")
	u.hp=a.to
	var es=[{"kind":"revive","skill":"medicine:"+id,"actor":a.actor,"target":a.target,"amount":a.to,"target_body":a.source_body,"target_type":a.source_type,"proof":a.proof}]
	return s.finish_ground_action(es,caster,"%s 给%s使用%s：原个体恢复 %d 生命。"%[caster.name,a.who,a.name,a.to])
static func hotkey(text:String)->bool:
	var fields=0;var keys=0;var v="";var active=false
	for ln in text.split("\n",false):
		var t=ln.strip_edges().to_upper()
		if t.begins_with("["):
			active=t=="[ITEM]"
			if active:fields+=1
		elif active and t.begins_with("KEY="):
			keys+=1;v=t.trim_prefix("KEY=").replace(" ","")
	return fields==1 and keys==1 and v=="ALT,E"
