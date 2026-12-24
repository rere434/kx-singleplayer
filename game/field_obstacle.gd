extends RefCounted
## Marked drill only. A map filename and an Obj token do NOT identify a mesh.
const Local=preload("res://runtime/local_path.gd")
const DB=preload("res://runtime/content_db.gd")
const Grid=preload("res://game/trap_grid.gd")
const Followup=preload("res://game/trio_followup_lessons.gd")
const Counter=preload("res://game/school_counter.gd")
const Role=preload("res://game/role_creation.gd")
const BASE="res://rules/field_obstacle.json"
const USER="user://field_obstacle.local.json"
static func options(overlay=null)->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not base is Dictionary or base.size()!=4 or base.get("schema")!="kx.field-obstacle/1":return {}
	base.erase("schema")
	if overlay==null:
		overlay={}
		if FileAccess.file_exists(USER):
			var f=FileAccess.open(USER,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			overlay=JSON.parse_string(f.get_as_text())
	if not overlay is Dictionary:return {}
	for k in overlay:
		if not base.has(k):return {}
		base[k]=overlay[k]
	return base if base.enabled is bool and Role._exact_int(base.source_type_id,1,99999) and Role._exact_int(base.local_start_hp,1,99999) else {}
static func file_text(root:String,rel:String,decode:bool)->String:
	var p=Local.file(root,rel)
	if p=="":return ""
	var f=FileAccess.open(p,FileAccess.READ)
	if f==null or f.get_length()<1 or f.get_length()>1048576:return ""
	var buf=f.get_buffer(f.get_length())
	if not decode:return buf.get_string_from_ascii()
	var db=DB.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	return db._decode(buf,db._utf8_probe(buf))
static func inspect(root:String)->Dictionary:
	var data=file_text(root,"ini/ObstacleInfo.dat",true);var parsed={};var section=""
	if data=="" or data.contains("�"):return {}
	for ln in data.split("\n",false):
		var line=ln.strip_edges()
		if line=="" or line.begins_with(";"):continue
		if line.begins_with("[") and line.ends_with("]"):
			section=line.substr(1,line.length()-2)
			if not section.is_valid_int() or str(int(section))!=section or parsed.has(section) or int(section)<=0:return {}
			parsed[section]={};continue
		var ix=line.find("=")
		if section=="" or ix<1:return {}
		var key=line.left(ix);var v=line.substr(ix+1)
		if parsed[section].has(key):return {}
		parsed[section][key]=v
	var look_rows=[]
	for ln in file_text(root,"ini/ObstacleLook.ini",false).split("\n",false):
		var t=ln.strip_edges().split(" ",false)
		if t.size()==2 and t[0].is_valid_int() and t[1].is_valid_int():look_rows.append([str(t[0]),str(t[1])])
	return {"rows":parsed,"look_pairs":look_rows,"appearance_verified":false,"source":"ini/ObstacleInfo.dat","look_source":"ini/ObstacleLook.ini"}
static func selected(audit:Dictionary,opt:Dictionary)->Dictionary:
	if not opt.get("enabled",false):return {}
	var k=str(int(opt.source_type_id));var r=audit.get("rows",{}).get(k,{})
	for key in ["LifeMin","LifeMax","Defend","Mag_defend"]:
		if not str(r.get(key,"")).is_valid_int():return {}
	if r.get("Size_x")!="1" or r.get("Size_y")!="1" or r.get("Terrain")!="1" or r.get("Type")!="3D" or str(r.get("Name","")).strip_edges()=="" or str(r.get("Obj","")).is_empty():return {}
	var hp=int(opt.local_start_hp)
	if hp<=int(r.LifeMin) or hp>int(r.LifeMax) or int(r.Defend)<0:return {}
	return {"source_type_id":k,"name":r.Name,"obj":r.Obj,"hp":hp,"max_hp":hp,"source_max":int(r.LifeMax),"defend":int(r.Defend),"mag_defend":int(r.Mag_defend),"look_pairs":audit.look_pairs.duplicate(true),"appearance_verified":false,"hits":0,"last":{}}
# Local straight line through cell centres, excluding bodies at both ends.
# Canonical endpoint order makes A→B and B→A use precisely the same cells.
static func corridor(a:Vector2i,b:Vector2i)->Array:
	if a==b or not Grid.valid(a) or not Grid.valid(b):return []
	if a.x>b.x or (a.x==b.x and a.y>b.y):var rev=corridor(b,a);rev.reverse();return rev
	var x=a.x;var y=a.y;var dx=absi(b.x-x);var dy=-absi(b.y-y);var sx=1 if x<b.x else -1;var sy=1 if y<b.y else -1;var err=dx+dy
	var ret=[]
	while x!=b.x or y!=b.y:
		var e=2*err
		if e>=dy:err+=dy;x+=sx
		if e<=dx:err+=dx;y+=sy
		if Vector2i(x,y)!=b:ret.append(Vector2i(x,y))
	return ret
static func place(s,root:String,opt:Dictionary)->Dictionary:
	var r=selected(inspect(root),opt);var pos=Grid.occupied(s.units)
	if r.is_empty() or pos.is_empty():return {}
	for owner in ["hero1","pet1","hero2","pet2"]:
		var u=s.units.get(owner,{})
		if u.get(Counter.MELEE)!=true or int(u.get("hp",0))<1:continue
		for id in s.units:
			if s.units[id].side==u.side or s.units[id].hp<1:continue
			var cells=corridor(pos[owner],pos[id]);cells.reverse()
			for c in cells:
				if not c in pos.values():
					r.merge({"cell":Grid.key(c),"protected_at_start":id,"from_at_start":owner});return r
	return {}
static func obstructs(units:Dictionary,r:Dictionary,attacker:String,target:String)->bool:
	if int(r.get("hp",0))<1 or not units.has(attacker) or not units.has(target) or units[attacker].get(Counter.MELEE)!=true or units[attacker].side==units[target].side or units[target].hp<=0:return false
	var pos=Grid.occupied(units);var c=Grid.coords(str(r.get("cell","")))
	return pos.has(attacker) and pos.has(target) and Grid.valid(c) and c in corridor(pos[attacker],pos[target])
static func token(s)->String:
	return "%d|%d|%d|%s|%d"%[s.get_instance_id(),s.round_no,s.pos,s.actor,int(s.field_obstacle.get("hits",0))]
static func can_strike(s)->bool:
	if s.result!="" or not s.units.has(s.actor) or not s.units[s.actor].get(Counter.MELEE,false) or s.units[s.actor].hp<=0 or s.field_obstacle.get("hp",0)<=0:return false
	return s.units.keys().any(func(x):return obstructs(s.units,s.field_obstacle,s.actor,x))
static func strike(s,expected:String)->Dictionary:
	if expected!=token(s) or not can_strike(s):return s._err("障碍、行动者或回合已改变；不消耗行动。")
	var u:Dictionary=s.units[s.actor];var r:Dictionary=s.field_obstacle
	var before=int(r.hp);var damage=mini(before,maxi(1,int(u.atk)-int(r.defend)))
	r.hp=before-damage;r.hits=int(r.hits)+1
	var event={"kind":"local_obstacle_strike","actor":s.actor,"target":r.cell,"skill":"local_obstacle_strike","amount":damage,"before":before,"after":r.hp,"source_type_id":r.source_type_id,"physical_cell":r.cell,"broken":r.hp==0}
	r.last=event.duplicate(true)
	var events=[event]
	if Followup.ready_release(u,s.round_no):Followup.abandon(s,events,u,"改为破障，蓄气取消")
	return s.finish_ground_action(events,u,"%s击破了%s，后方目标不再被这格遮挡。" % [u.name,r.name] if r.hp==0 else "%s攻击%s：%d → %d。" % [u.name,r.name,before,r.hp])
