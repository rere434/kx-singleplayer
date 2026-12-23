extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Source-driven fish-scale contract; only this instance can settle a battle it opened.
const Source=preload("res://quests/hunt3557/source.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var KEY:="native_hunt_3557"
var contract_id:="3557"
func _init(id:String="3557")->void:
	contract_id=id;KEY="native_hunt_"+id
func _stash()->String:return src.contract.get("stash","invalid")
func _short()->String:return str(src.contract.get("short","任务材料"))

const Policy=preload("res://quests/hunt3557/policy.gd")
var rules:Dictionary={}
var _policy_path:String=Policy.LOCAL
var src=Source.new()
var level_step:int=100
var _active
var _cycle=-1
var _count_at_start=-1
func load_local(root:String,xp_step:int=100,override_path:String=Policy.LOCAL)->bool:
	cancel();level_step=xp_step;_policy_path=override_path;rules=Policy.load_policy(override_path,contract_id)
	if rules.is_empty():src._fail("狩猎单机规则文件无效；没有启用或自动改回默认。");return false
	if xp_step<1 or xp_step>1000000:return false
	return src.load_local(root,contract_id)
func _source_stamp()->String:
	var d:Dictionary=src.data
	if d.is_empty():return ""
	var evidence=[contract_id,d.row.intention0,d.row.prequest,d.row.lv_min,d.row.lv_max,d.npc.id,d.npc.map,d.npc.cell,d.type,d.look,d.item,d.needed,d.hero_xp,d.yuan_xp]
	if src.tracked():evidence.append_array([d.template,d.face_ref,d.row.name,d.row.intentiondesp])
	return JSON.stringify(evidence).sha256_text()
func current()->bool:
	# Newly added source contract always rechecks source bytes and relevant policy
	# at an actual operation, never on each frame of the task list.
	return not src.tracked() or (src.Registry.find(contract_id)==src.contract and src.is_current() and Policy.load_policy(_policy_path,contract_id)==rules)

func _num(x,lo:int,hi:int)->bool:return (x is int or x is float) and is_finite(float(x)) and x==floor(x) and x>=lo and x<=hi
func _err(s:String)->Dictionary:return {"ok":false,"message":s}
func _state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"v":1,"accepted":false,"scales":0,"completed":0,"last_xp":0}
	var a=p[KEY]
	if a is Dictionary and _stash()!="scales":
		if a.has("scales") or not a.has(_stash()):return {}
		a=a.duplicate(true);a["scales"]=a[_stash()];a.erase(_stash())
	if not a is Dictionary or a.get("v")!=1 or not a.get("accepted") is bool or not _num(a.get("scales"),0,5) or not _num(a.get("completed"),0,1000000) or not _num(a.get("last_xp"),0,99999999) or (not a.accepted and int(a.scales)!=0) or (int(a.completed)==0 and int(a.last_xp)!=0):return {}
	if src.tracked() and a.get("source_stamp","")!=_source_stamp():return {}
	if a.accepted and (contract_id=="3556" or a.has("source_stamp")) and a.get("source_stamp","")!=_source_stamp():return {}
	return a
func status(p:Dictionary)->Dictionary:
	if src.data.is_empty():return _err(src.error if not src.error.is_empty() else "当前未挂载对应原材料。")
	var a=_state(p)
	if a.is_empty() or not _num(p.get("level"),1,9999999) or not _num(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_step)-1):return _err("离线进度或经验不合法；拒绝扣物和发奖。")
	var s=a.duplicate(true);s.ok=true
	s.quantity=int(s.scales)
	s.mode="offer" if not s.accepted else ("turnin" if int(s.scales)==5 else "hunt")
	s.award=floori(float(src.data.hero_xp)/int(rules.hero_xp_divisor));s.scales_per_victory=int(rules.scales_per_victory);s.policy=rules.entry_policy;s.blocked=""
	if not s.accepted:
		var row:Dictionary=src.data.row
		if rules.entry_policy=="require_original_level_and_3546":s.blocked="没有可证明原前置3546已完成的离线记录；严格模式不开放。"
		elif rules.entry_policy=="require_original_level" and (int(p.level)<int(row.lv_min) or int(p.level)>int(row.lv_max)):s.blocked="本机开启原等级门槛（%s～%s级）。"%[row.lv_min,row.lv_max]
	return s
func _write(p:Dictionary,st:Dictionary,award:int,save:Callable)->Dictionary:
	if not save.is_valid():return _err("存档无可用写入器。")
	var candidate=p.duplicate(true);candidate[KEY]=st.duplicate(true)
	if _stash()!="scales":
		candidate[KEY][_stash()]=st.scales;candidate[KEY].erase("scales")
	if award>0:
		if candidate.has(XPProgress.KEY):
			var acc=XPProgress.apply_hero(candidate,award,level_step,250)
			if not acc.ok:return _err(acc.message)
		else:
			var total=int(candidate.xp)+award;candidate.level=int(candidate.level)+floori(float(total)/level_step);candidate.xp=total%level_step
	var r=save.call(candidate)
	if not r is Dictionary or r.get("ok")!=true:return _err("写档失败，未领取、扣除或结算。")
	p[KEY]=candidate[KEY].duplicate(true);p.level=candidate.level;p.xp=candidate.xp
	return {"ok":true}
func _world_ok(w:Dictionary)->bool:
	return not src.data.is_empty() and w.get("external",false) and w.get("source","")==src.root and w.get("map","")==src.data.physical and not w.get("engaged",false) and (not src.tracked() or (not w.get("tour",false) and w.get("known_travel_domain","") in ["",str(src.data.npc.map)]))
func _standing(w:Dictionary)->bool:
	return _world_ok(w) and w.get("steps_left",-1)==0 and w.get("poi_domain","")==src.data.npc.map and w.get("cell") is Array and w.cell.size()==2 and _num(w.cell[0],0,8191) and _num(w.cell[1],0,8191)
func at_npc(w:Dictionary)->bool:
	if not _standing(w):return false
	var n:Dictionary=src.data.npc;var c=w.cell
	return w.get("poi_npc_id","")==n.id and w.get("poi_cell",[])==n.cell and maxi(absi(int(c[0])-int(n.cell[0])),absi(int(c[1])-int(n.cell[1])))<=1
func at_target(w:Dictionary)->bool:
	if not _standing(w) or w.get("poi_npc_id","")!="":return false
	var t:Vector2i=src.data.target
	return w.cell==[t.x,t.y] and w.get("poi_cell",[])==[t.x,t.y]
func route(world,p:Dictionary)->bool:
	if not is_instance_valid(world):return false
	var st=status(p);var w:Dictionary=world.state()
	if not st.ok or not _world_ok(w) or (src.tracked() and (not st.blocked.is_empty() or not current())):return false
	var n:Dictionary=src.data.npc;var xy=Vector2i(int(n.cell[0]),int(n.cell[1]))
	if not world.is_reachable_cell(xy) or not world.is_reachable_cell(src.data.target):return false
	if st.mode!="hunt":return world.navigate_source_quest(n.map,n.id,xy)
	if not world.move_to_cell(src.data.target):return false
	world._apply_poi(n.map,src.data.target,"收集%s · 打%s"%[_short(),src.data.enemy],"")
	return true
func talk(p:Dictionary,w:Dictionary,expected:String,save:Callable)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not current():return _err("原任务来源或本机规则已经变化；旧材料保留，重新核对后办理。")
	if _active!=null or not at_npc(w) or s.mode!=expected or not s.blocked.is_empty() or not expected in ["offer","turnin"]:return _err("须本人停在仙婆婆身边，且当前步骤可受领或交付。")
	var st=_state(p).duplicate(true);var award=0
	if expected=="offer":st.accepted=true;st.source_stamp=_source_stamp()
	else:
		if int(st.completed)>=1000000:return _err("本机循环收据已满。")
		st.accepted=false;st.scales=0;st.completed=int(st.completed)+1;award=s.award;st.last_xp=award
	var r=_write(p,st,award,save)
	if r.ok:r.message=("已受领。走到原目标格打%s，带回5份%s。"%[src.data.enemy,_short()]) if expected=="offer" else ("扣除5份%s，人物经验 +%d。委托已完成；可再次受领。"%[_short(),award])
	return r
func begin(book,p:Dictionary,w:Dictionary,seed_value:int)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not current():return _err("原任务来源或本机规则已经变化；未开启任务战。")
	if s.mode!="hunt" or _active!=null or not at_target(w) or book==null or book.encounter.is_empty():return _err("须先受领，在原目标脚格停稳；不能重复开战。")
	var c=Book.new();book.snapshot_for_battle(c)
	if c.encounter.units.size()!=6:return _err("基础对局编队与适配不符。")
	var d:Dictionary=src.data;var visual=("monster_" if d.presentation=="model" else "face_")+str(d.look)
	for i in [4,5]:
		var en:Dictionary=c.encounter.units[i]
		en.name=d.enemy;en.source_type=d.type;en.source_appearance=visual;en.skills=[]
		en.merge(rules.fish_stats,true)
		c.encounter.enemy_auto[en.id]=["attack"]
	if not c._validate_encounter(c.encounter,c.catalog).is_empty():return _err("本机队伍不能用于此委托。")
	var sim=Sim.new().setup(c);sim.start(p.duplicate(true),seed_value);sim.battle_id="" # Not a regular reward receipt.
	_active=sim;_cycle=int(s.completed);_count_at_start=int(s.scales)
	var ids={};for id in sim.units:ids[id]=sim.units[id].source_appearance
	return {"ok":true,"sim":sim,"avatars":ids,"mode":"source_hunt_"+contract_id,"portrait":src.face if d.presentation=="portrait" else null,"message":("任务战：%s。双敌、难度及每胜%d份%s为单机规则。"%[d.enemy,int(rules.scales_per_victory),_short()])+(" 缺%s原动作；使用该外观的原头像。"%d.look if d.presentation=="portrait" else "")}
func settle(p:Dictionary,sim,writer:Callable)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not current():return _err("任务来源在本场发生变化；未写材料，可恢复原件后重试结算。")
	if _active==null or sim!=_active or s.mode!="hunt" or int(s.completed)!=_cycle or int(s.scales)!=_count_at_start:return _err("不是本委托尚未结算的那一场。")
	if sim.result=="lose":cancel();return {"ok":true,"scales":0,"message":"此战落败，无材料；委托可继续。"}
	if sim.result!="win" or sim.battle_id!="":return _err("任务战尚未取得胜利。")
	var count=0
	for u in sim.units.values():
		if u.side=="enemy":
			if u.source_type!=src.data.type or int(u.hp)!=0:return _err("并非已击败的目标物种，不记材料。")
			count+=1
	if count!=2:return _err("本地任务编队不符。")
	var st=_state(p).duplicate(true);st.scales=mini(int(src.data.needed),int(st.scales)+int(rules.scales_per_victory))
	var r=_write(p,st,0,writer)
	if r.ok:
		cancel();r.scales=st.scales;r.message="胜利 · %s %d/5。"%[_short(),int(st.scales)]+(" 回仙婆婆处当面交付。" if st.scales==5 else "可在原目标格再次挑战。")
	return r
func cancel()->void:_active=null;_cycle=-1;_count_at_start=-1
