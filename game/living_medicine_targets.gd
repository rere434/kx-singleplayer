extends RefCounted
## Frozen offer binds the physical participant, not a potentially reused hero/pet seat name.
const Care=preload("res://game/sleep_draughts.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const PFX="ally:"
const BASE="res://rules/living_medicine_targets.json"
const USER="user://living_medicine_targets.local.json"
const IDS={"1000000":["hp",600],"1000010":["hp",1500],"1000020":["hp",3000],"1001000":["mp",300],"1001010":["mp",800],"1001020":["mp",1500]}
var refs={};var ticket="";var token="";var caster={};var care=Care.new()
static func options(overlay=null)->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not base is Dictionary or base.size()!=3 or base.get("schema")!="kx.living-medicine/1":return {}
	base.erase("schema")
	var src=overlay
	if src==null:
		src={}
		if FileAccess.file_exists(USER):
			var f=FileAccess.open(USER,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			src=JSON.parse_string(f.get_as_text())
	if not src is Dictionary:return {}
	for k in src:
		if not base.has(k):return {}
		base[k]=src[k]
	return base if base.get("enabled") is bool and Role._exact_int(base.get("local_ally_recovery_pct"),1,100) else {}
static func living_hero(u:Dictionary)->bool:
	if u.get("side")!="ally" or u.get("id") not in ["hero1","hero2"] or u.get("hp",0)<=0 or str(u.get("source_type","")).is_empty():return false
	if u.get("source_type")=="yuan":return u.id=="hero1" and u.get("source_appearance")==Yuan.FACE
	return u.get("source_appearance") in Role.AVATARS
func identity(p:Dictionary,s,slot:String)->Dictionary:
	var u=s.units.get(slot,{})
	if not u is Dictionary or u.get("side")!="ally" or u.get("id")!=slot or u.get("hp",0)<=0:return {}
	if slot in ["hero1","hero2"]:
		if not living_hero(u):return {}
		return {"slot":slot,"kind":"person","body":u.source_appearance,"source":u.source_type,"uid":"","roster":"","name":u.name}
	if not slot in ["pet1","pet2"]:return {}
	var orig=care.owned_target(p,s,slot)
	if orig.is_empty() or str(orig.get("uid","")).is_empty() or (str(u.get("assist_uid",""))!="" and u.assist_uid!=orig.uid):return {}
	return {"slot":slot,"kind":"pet","body":u.source_appearance,"source":u.source_type,"uid":str(orig.uid),"roster":str(orig.roster),"name":orig.name}
func arm(service,p:Dictionary,s)->Array:
	refs.clear();ticket="";token="";caster={}
	if not options().get("enabled",false) or s==null or s.result!="" or s.battle_id=="" or s.actor not in ["hero1","hero2"] or not s.units.has(s.actor) or not living_hero(s.units[s.actor]):return []
	token=service.turn_key(s);if token=="":return []
	ticket=s.battle_id;caster=s.units[s.actor];var choices=[]
	for slot in ["hero1","hero2","pet1","pet2"]:
		if slot==s.actor:continue
		var rec=identity(p,s,slot)
		if rec.is_empty():continue
		refs[slot]={"unit":s.units[slot],"identity":rec}
		choices.append(rec)
	return choices
func unchanged(s,p:Dictionary,slot:String,key:String)->bool:
	if not refs.has(slot) or s==null or s.result!="" or s.battle_id!=ticket or token=="" or key!=token or not s.units.has(s.actor) or not is_same(s.units[s.actor],caster) or not s.units.has(slot) or not is_same(s.units[slot],refs[slot].unit):return false
	return identity(p,s,slot)==refs[slot].identity
func offer(service,p:Dictionary,s,id:String,target:String,key:String,root:String,ordinary:bool)->Dictionary:
	var opts=options();var slot=target.trim_prefix(PFX)
	if not target.begins_with(PFX) or not opts.get("enabled",false) or not IDS.has(id) or not service.available(root,ordinary) or not service.items.has(id) or not service._valid(p):return service.err("非原六种战斗杂货药、来源无效或本机未启用同伴用药。")
	if key=="" or key!=service.turn_key(s) or key==service._ledger(p).last_turn or not unchanged(s,p,slot,key):return service.err("目标已换身、离场、死亡、身份不符或本回合已结束，请重新选择。")
	var v=s.units[slot];var user=s.units[s.actor]
	if slot==s.actor or not living_hero(user) or user.get("sleep",0)>0 or user.get("bind",0)>0:return service.err("当前行动人无权使用。")
	if s.has_method("expire_vitals"):s.expire_vitals()
	var spec=IDS[id];var stat=str(spec[0]);var item=service.items[id]
	if item.get("stat")!=stat or item.get("amount")!=spec[1] or int(p.inventory.get(id,0))<1:return service.err("背包没有此原药或本机客户端记录不符。")
	var before=v.get(stat,-1);var cap=v.get("max_"+stat,0)
	if not Role._exact_int(cap,1,1000000000) or not Role._exact_int(before,0,int(cap)) or before>=cap:return service.err("所选目标已经满值或记录异常，不扣药。")
	var requested=maxi(1,floori(int(spec[1])*int(opts.local_ally_recovery_pct)*.01))
	if stat=="hp":requested=load("res://game/pet_batch_art_effects.gd").heal(v,requested,"medicine")
	var n=mini(int(cap)-int(before),requested)
	return {"ok":true,"living_ally":true,"who":refs[slot].identity.name,"identity":refs[slot].identity.duplicate(true),"stat":stat,"from":int(before),"to":int(before)+n,"gain":n,"nominal":spec[1],"name":item.name,"actor":s.actor,"target":slot,"pct":opts.local_ally_recovery_pct}
func execute(service,p:Dictionary,s,id:String,target:String,key:String,root:String,ordinary:bool,write:Callable)->Dictionary:
	var a=offer(service,p,s,id,target,key,root,ordinary)
	if not a.ok:return a
	var n=p.duplicate(true);var ledger=service._ledger(p);ledger.last_turn=key
	ledger.last_ally={"ticket":s.battle_id,"turn":key,"item":id,"actor":a.actor,"target":a.target,"identity":a.identity,"stat":a.stat,"from":a.from,"to":a.to};n[service.KEY]=ledger
	n.inventory[id]=int(n.inventory[id])-1;if n.inventory[id]==0:n.inventory.erase(id)
	if not service._save(p,n,write):return service.err("写档失败：未消耗回合、物品或变更任何生命/法力。")
	var v=s.units[a.target];v[a.stat]=a.to
	var es=[{"kind":"heal" if a.stat=="hp" else "mana_recover","skill":"medicine:"+id,"actor":a.actor,"target":a.target,"amount":a.gain,"target_body":a.identity.body,"target_uid":a.identity.uid}]
	return s.finish_ground_action(es,s.units[a.actor],"%s 给 %s 使用 %s，%s +%d。"%[s.units[a.actor].name,a.who,a.name,a.stat.to_upper(),a.gain])
