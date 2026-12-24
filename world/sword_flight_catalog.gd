extends RefCounted
## Source-proven body, original equipped sword, actual blade-beneath-feet motion; no procedural blade.
const Role=preload("res://game/role_creation.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Read=preload("res://units/c3_reader.gd")
const Jump=preload("res://world/jump_catalog.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const C="res://rules/sword_flight.json";const O="user://sword_flight.local.json"
const LIMITS={"ordinary_seconds":[3,600],"seconds_per_grade":[1,600],"cooldown_seconds":[0,60],"speed_px_s":[60,500]}
var cfg={};var evidence=false
var ground=Jump.new()
static func policy()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(C))
	var d=DirAccess.open("user://")
	if d==null or d.is_link(O.get_file()) or d.dir_exists(O.get_file()) or not p is Dictionary or p.get("schema")!="kx.sword-flight/1":return {}
	if FileAccess.file_exists(O):
		var f=FileAccess.open(O,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not p.has(k) or k=="schema":return {}
			p[k]=o[k]
	if not p.get("enabled") is bool or p.size()!=LIMITS.size()+2:return {}
	for k in LIMITS:
		if not Role._exact_int(p.get(k),LIMITS[k][0],LIMITS[k][1]):return {}
		p[k]=int(p[k])
	return p
func load_from(w):
	cfg=policy()
	var db=preload("res://game/sword_source.gd").source_db(w._root)
	var words=db._decode(w._s._bytes("ini/strres.ini",1024*1024),false).replace("\r","").split("\n",false)
	var cards=db._decode(w._s._bytes("ini/card.ini",512*1024),false).replace("\r","")
	var status=db._decode(w._s._bytes("ini/statustype_outside_battle.ini",512*1024),false).replace("\r","")
	var maps=w._s._bytes("ini/gamemap.dat",4*1024*1024).get_string_from_ascii().replace("\r","").to_lower()
	var native_map=maps.get_slice("[202]\n",1).get_slice("\n[",0)
	evidence=words.count("205267=到了10级才可以御剑飞行")==1 and words.count("251388=需要装备武器才能使用御剑飞行")==1 and words.count("251390=当前位置无法降落")==1 and cards.contains("[90020]\nName=御剑飞行\n") and status.contains("StatusIcon_FlyBtn 蜀山御剑飞行状态") and maps.count("[202]\n")==1 and native_map.split("\n",false).count("file=map/map/bamboo.dmap")==1
func no(m:String)->Dictionary:return {"ok":false,"why":m}
func tile(w,c:Vector2i)->bool:
	if c.x<0 or c.y<0 or c.x>=int(w._m.get("cols",0)) or c.y>=int(w._m.get("rows",0)):return false
	var at=w._xy(c)
	return Rect2(Vector2.ZERO,Vector2(w._m.picture)).has_point(at) and ground.known_ground(w,at)
func pose(actor)->Dictionary:
	if not is_instance_valid(actor) or actor._anim_dir!="c3/"+str(actor.unit_id).trim_prefix("player_")+"/420":return no("需该体型的原剑动作。")
	if not actor.has_source_action(760):return no("找不到与身体、发、头和当前剑同骨同帧的御剑姿态。")
	var clip=actor._clips["source:760"];var bp={};var wp={};var bt={};var wt={}
	for i in actor._parts.size():
		var p=actor._parts[i]
		if p.is_weapon:wp=p;wt=clip.tracks[i]
		elif str(p.src).begins_with("c3/body/"):bp=p;bt=clip.tracks[i]
	if bp.is_empty() or wp.is_empty() or not Role._exact_int(clip.frames,3,240):return no("未核人物和实装原剑主体。")
	var deltas=[]
	for f in [0,int(clip.frames/2),int(clip.frames)-1]:
		var body=Read.skinned(bp.mesh,Read.at_frame(bt,f));var sword=Read.skinned(wp.mesh,Read.at_frame(wt,f))
		var by=PackedFloat32Array();var sy=PackedFloat32Array();var lo=Vector3(INF,INF,INF);var hi=-lo
		for v in body:
			if not v.is_finite():return no("剑姿身体顶点无效。")
			by.append(v.y)
		for v in sword:
			if not v.is_finite():return no("剑姿武器顶点无效。")
			sy.append(v.y);lo=lo.min(v);hi=hi.max(v)
		if by.size()<10 or sy.size()<4:return no("原网格不足。")
		by.sort();sy.sort();var foot=float(by[int(by.size()*.03)]);var blade=float(sy[sy.size()/2]);var diag=hi.distance_to(lo)
		if foot<18. or absf(blade-foot)>12. or diag<12. or (hi.y-lo.y)/diag>.26:return no("原剑没有平放于此体型双脚附近；不使用手持替代。")
		deltas.append(snappedf(blade-foot,.01))
	return {"ok":true,"frames":int(clip.frames),"clip":clip.src,"sword":wp.src,"offsets":deltas}
func ready(h,w)->Dictionary:
	if not is_instance_valid(h):return no("当前人物无法核验。")
	var cargo_block=Cargo.reason(h.profile)
	if cargo_block!="":return no(cargo_block)
	if cfg.is_empty() or not cfg.enabled or not evidence:return no("本机飞行已关闭、设置无效或缺原飞行/地图依据。")
	var p=h.profile;var role=Role.get_role(p)
	if not Iron.eligible(p) or not Role._exact_int(p.get("level"),10,9999):return no("仅10级及以上蜀山本尊可御剑。")
	if h.training or h.block_save or h.screen!="world" or h.world_view!=w or not w._formal_appearance or w._tour or w._occupied or w._jump_active or w._merchant_open() or not w._route.is_empty() or w._walk or w.emote_ms>0:return no("请在正式地图站定，结束交互、跳跃或表情。")
	if w._current_id!="bamboo" or w._arrival_domain not in ["","202"] or not w._m.get("external",false) or w._ref_count<1 or w._ready_count!=w._ref_count or not w._valid(w._cell) or not tile(w,w._cell) or not w._feet.is_equal_approx(w._xy(w._cell)):return no("只开放已复核的竹境原地面；未知、室内、缺图或不可落地处不起飞。")
	if not is_instance_valid(w._actor) or w._actor.unit_id!=role.avatar:return no("请切到本人的原模型。")
	var ys=Yuan.status(p)
	if not ys.ok:return no("元婴存档无法核验。")
	# The current field renderer has no Yuan-body mode: the actual visible unit above must be this named human.
	var stroll=w.get_node_or_null("ExplorationHUD/StrollControl")
	if is_instance_valid(stroll) and stroll.selected!="":return no("请先收回正在遛的幻兽。")
	var id=Iron.hand(p)
	if not preload("res://game/sword_source.gd").item_id(id) or not Iron.available_item(p,id):return no("请先在装备窗口穿戴自己的真实剑；背包有剑不等于已佩戴。")
	var fact=Iron.new();var look=Iron.candidate_look(p)
	if not fact.load_source(w._root,look,id) or not fact.equipped_state(p).get("ok",false) or not preload("res://game/addition_state.gd").usable(p,id,fact.record):return no("佩戴、原装备数据、耐久或熟练资格不能核实。")
	var visual=Iron.actor_visual(p,fact.record,role.avatar)
	if visual=="" or visual=="demo" or w.actor_hand(role.avatar)!=visual:return no("当前剑的真实人物外观不符。")
	var g=pose(w._actor)
	if not g.ok:return g
	if g.sword!="c3/weapon/"+str(fact.record.get("visual_id",id)):return no("当前原剑网格和穿戴凭据不同。")
	var grade=int(id)%10
	return {"ok":true,"look":look,"item":id,"grade":grade,"duration":cfg.ordinary_seconds+grade*cfg.seconds_per_grade,"pose":g}
