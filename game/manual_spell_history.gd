extends RefCounted
## Local manual casts for this battle only. Never changes RNG, consumes a turn or writes a character slot.
const ROLE=preload("res://game/role_creation.gd")
const BASE="res://rules/manual_spell_history.json"
const USER="user://manual_spell_history.local.json"
var config={}
var ticket="";var serial=0;var records={};var deaths={}
static func options(override_=null)->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.manual-spell-history/1":return {}
	p.erase("schema");var q=override_
	if q==null:
		q={}
		if FileAccess.file_exists(USER):
			var f=FileAccess.open(USER,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			q=JSON.parse_string(f.get_as_text())
	if not q is Dictionary:return {}
	for k in q:
		if not p.has(k):return {}
		p[k]=q[k]
	return p if p.get("enabled") is bool and ROLE._exact_int(p.get("per_actor"),1,4) else {}
func _init():config=options()
func reset(id:String):
	if id!=ticket:ticket=id;records.clear();deaths.clear();serial=0
func seal(d:Dictionary)->Array:return [d.get("id",""),d.get("side",""),d.get("source_type",""),d.get("source_appearance",""),d.get("source_pet_id",""),d.get("assist_uid","")]
func action(s,k:String)->Dictionary:
	if s==null or s.result!="" or not k.is_valid_int() or k.length()>12:return {}
	for row in s.actions():
		if row.get("id")==k:return row
	return {}
func candidate(s,k:String,target:String)->Dictionary:
	if not config.get("enabled",false) or s==null or s.result!="" or s.battle_id=="" or s.actor not in ["hero1","hero2","pet1","pet2"]:return {}
	reset(s.battle_id)
	var a=action(s,k);var u=s.units.get(s.actor,{});var v=s.units.get(target,{})
	if not a.get("enabled",false) or a.get("target_kind","") not in ["enemy","ally","self"] or u.get("hp",0)<=0 or v.get("hp",0)<=0 or u.get("side")!="ally" or str(v.get("name","")).is_empty() or not target in s.targets(k):return {}
	return {"ticket":ticket,"actor":s.actor,"target":target,"id":k,"spell":a.name,"who":v.name,"from":u,"to":v,"origin":seal(u),"intended":seal(v),"epoch":int(deaths.get(target,0)),"round":s.round_no,"pos":s.pos}
func remember(p:Dictionary,r:Dictionary):
	if p.is_empty() or p.ticket!=ticket or r.get("ok")!=true:return
	# Some special commands have no ordinary cast event; do not infer a successfully cast spell from a button.
	var cast=false
	for e in r.get("events",[]):
		if e.get("kind")=="cast" and e.get("actor")==p.actor and e.get("skill")==p.id and e.get("target")==p.target:cast=true;break
	if not cast:return
	var old=records.get(p.actor,[])
	if not old.is_empty() and (not is_same(old[0].from,p.from) or old[0].origin!=p.origin):old=[]
	var next=[p.duplicate()];serial+=1;next[0].serial=serial
	for rec in old:
		if rec.id!=p.id and next.size()<int(config.per_actor):next.append(rec)
	records[p.actor]=next
func observe(s,e:Array):
	if s==null:return
	reset(s.battle_id)
	for ev in e:
		if ev.get("kind")=="defeat":
			var seat=str(ev.get("target",""))
			deaths[seat]=int(deaths.get(seat,0))+1;records.erase(seat)
func entries(s)->Array:
	if not config.get("enabled",false) or s==null or s.result!="" or s.battle_id!=ticket or not records.has(s.actor):return []
	var a=records[s.actor];var u=s.units.get(s.actor,{})
	if a.is_empty() or u.get("hp",0)<=0 or not is_same(a[0].from,u) or a[0].origin!=seal(u):return []
	return a
func offer(s,k:String,expected:int=-1)->Dictionary:
	for p in entries(s):
		if p.id!=k or (expected!=-1 and p.serial!=expected):continue
		var target=s.units.get(p.target,{});var row=action(s,k);var valid=row.get("enabled",false) and target.get("hp",0)>0 and is_same(p.to,target) and p.intended==seal(target) and p.epoch==int(deaths.get(p.target,0)) and p.target in s.targets(k)
		return {"ok":valid,"id":k,"serial":p.serial,"target":p.target,"who":p.who,"spell":p.spell,"cost":row.get("cost",0),"gp_cost":row.get("gp_cost",0),"description":row.get("description",""),"can_select":row.get("enabled",false)}
	return {}
func display_recent(h):
	if not is_instance_valid(h.skill_key_owner):return
	var s=h.skill_key_owner.sim;var list=entries(s);if list.is_empty():return
	var box=HBoxContainer.new();box.name="RecentManualSpells";h.menu.add_child(box)
	for p in list:
		var x=offer(s,p.id);if x.is_empty():continue
		var tip="最近实际施放：%s。%s\n点这里仅选择法术，不扣法力；可手选新目标。"%[x.spell,x.description]
		var b=h.button(box,x.spell,h.choose.emit.bind(x.id),"",tip,not x.can_select);b.set_meta("recent_spell_id",x.id)
		var img=h.command_art.lookup(x.id,0 if x.can_select else 1)
		if img!=null:b.icon=img;b.text="";b.accessibility_name=x.spell;b.add_theme_constant_override("icon_max_width",24)
		if h.has_method("decorate_cached_skill"):h.decorate_cached_skill(b,x.id,img,"最近实际施放："+x.spell+"。点这里仅选择法术，不扣法力；可手选新目标。")
func display_confirmation(h):
	if not is_instance_valid(h.skill_key_owner):return
	var x=offer(h.skill_key_owner.sim,h.chosen)
	if x.is_empty():return
	var text="确认：再次对 %s 施放"%x.who if x.ok else "上次目标已失效或当前不可施放，请重新选择"
	var b=h.menu_button(text,confirm.bind(h,x.id,int(x.serial)),"确认后才按当前原技能结算法力、神力、目标和行动。",not x.ok);b.name="RepeatOnLastRealTarget"
func confirm(h,k:String,saved_serial:int):
	if not is_instance_valid(h.skill_key_owner):return
	var owner=h.skill_key_owner
	if owner.screen!="battle" or owner.stage!=h.get_parent() or owner.automated or owner.battle_presentation_blocked() or h.cast_lock or h.modes!="aim" or h.chosen!=k or (is_instance_valid(h.wild_capture) and h.wild_capture.armed):return
	if owner.action_list.selected<0 or str(owner.action_list.get_item_metadata(owner.action_list.selected))!=k:return
	var x=offer(owner.sim,k,saved_serial);if not x.get("ok",false):return
	owner.on_arena_target(x.target)
