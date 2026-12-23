extends RefCounted
## Local author's optional four-map route. No official quest, NPC or online claim.
## attach_profile binds by reference. Runtime battle token is deliberately NOT saved.
const PATH := "res://rules/journey.json"
const VERSION := 1
var _cfg:Dictionary={}
var _p:Dictionary={}
var _attached:=false
var _known:=false
var _available:Dictionary={}
var _token:=""
var _why:="尚未接入角色存档"

func _init(path:String=PATH):
	var json=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if json is Dictionary and _valid_config(json):_cfg=json
	else:_why="任务配置缺失或格式无效"
func _integer(v)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v))
func _coord(v)->Array:
	if v is Vector2i:return [v.x,v.y]
	if not v is Array or v.size()!=2:return []
	for axis in v:
		if not _integer(axis) or axis<0 or axis>65535:return []
	return [int(v[0]),int(v[1])]
func _valid_config(c:Dictionary)->bool:
	if c.get("schema")!=1 or not c.get("id") is String or c.id.is_empty() or not c.get("source") is String or not c.get("title") is String:return false
	if not c.get("stages") is Array or c.stages.is_empty():return false
	var seen:Dictionary={}
	for row in c.stages:
		if not row is Dictionary:return false
		for key in ["id","map","place","title","story"]:
			if not row.get(key) is String or str(row[key]).strip_edges().is_empty():return false
		if seen.has(row.id) or _coord(row.get("cell")).is_empty() or not row.get("battle") is bool or not row.get("reward") is Dictionary:return false
		seen[row.id]=true
		var reward:Dictionary=row.reward
		if not _integer(reward.get("gold")) or reward.gold<0 or reward.gold>999999:return false
		if reward.has("item_id") or reward.has("count") or reward.has("item_name"):
			if not reward.get("item_id") is String or str(reward.get("item_id")).is_empty() or not reward.get("item_name") is String:return false
			if not _integer(reward.get("count")) or reward.count<1 or reward.count>99:return false
	return true

func _ret(ok:bool,code:String,text:String,changed:bool=false)->Dictionary:
	return {"ok":ok,"code":code,"message":text,"changed":changed}

func _valid_state(s)->bool:
	if not s is Dictionary or s.get("route")!=_cfg.id or s.get("version")!=VERSION:return false
	if not s.get("accepted") is bool or not s.get("receipts") is Array or not s.get("arrived") is bool or not s.get("won") is bool:return false
	if not s.get("victories") is Array or s.receipts.size()>_cfg.stages.size():return false
	var fights:=0
	for i in s.receipts.size():
		if s.receipts[i]!=_cfg.stages[i].id:return false
		if _cfg.stages[i].battle:fights+=1
	if not s.accepted and (not s.receipts.is_empty() or s.arrived or s.won):return false
	if s.won:
		if not s.arrived or s.receipts.size()>=_cfg.stages.size() or not _cfg.stages[s.receipts.size()].battle:return false
		fights+=1
	if s.victories.size()!=fights:return false
	var issued:Dictionary={}
	for receipt in s.victories:
		if not receipt is String or receipt.is_empty() or issued.has(receipt):return false
		issued[receipt]=true
	if s.receipts.size()==_cfg.stages.size() and (s.arrived or s.won):return false
	return true

func attach_profile(profile:Dictionary)->Dictionary:
	_attached=false; _p={}; _token=""
	if _cfg.is_empty():return _ret(false,"config_invalid",_why)
	if not _integer(profile.get("gold")) or profile.gold<0 or not profile.get("inventory") is Dictionary:
		_why="原角色存档缺少有效的金币或背包；未写入";return _ret(false,"profile_invalid",_why)
	var migrated:=not profile.has("journey")
	if migrated:profile.journey={"version":VERSION,"route":_cfg.id,"accepted":false,"receipts":[],"arrived":false,"won":false,"victories":[]}
	if not _valid_state(profile.journey):
		_why="存档的旅程版本或数据与当前规则不符，未覆盖";return _ret(false,"save_incompatible",_why)
	_p=profile;_attached=true;_why=""
	return _ret(true,"attached","已接入本地旅程",migrated)

func set_available(maps)->void:
	_available.clear();_known=true
	if maps is Array or maps is PackedStringArray:
		for entry in maps:
			var id=str(entry.get("id","")) if entry is Dictionary else str(entry)
			if not id.is_empty():_available[id]=true
func _row()->Dictionary:
	if not _attached:return {}
	var n:int=_p.journey.receipts.size()
	return _cfg.stages[n] if n<_cfg.stages.size() else {}
func _unlocked()->Array:
	var out:Array=[]
	if not _attached:return out
	for i in _cfg.stages.size():
		if _p.journey.accepted and i>_p.journey.receipts.size():break
		var id:String=_cfg.stages[i].map
		if id not in out:out.append(id)
	return out
func entry_status(map_id:String)->Dictionary:
	if not _attached:return _ret(false,"unavailable",_why)
	if not _known:return _ret(false,"maps_unknown","尚未盘点所选资源的地图")
	if not _available.has(map_id):return _ret(false,"missing_map","当前资源目录中没有地图："+map_id)
	var quest_map:=false
	for r in _cfg.stages:
		if r.map==map_id:quest_map=true;break
	if not quest_map or map_id in _unlocked():return _ret(true,"open","可自由探索")
	return _ret(false,"story_locked","先完成上一站并领取委托奖励")
func can_enter(map_id:String)->bool:return bool(entry_status(map_id).ok)

func start()->Dictionary:
	if not _attached:return _ret(false,"unavailable",_why)
	if _p.journey.accepted:return _ret(false,"already_started","该委托已接取")
	var first:Dictionary=_cfg.stages[0]
	var entry:=entry_status(first.map)
	if not entry.ok:return entry
	_p.journey.accepted=true
	return _ret(true,"started","已接下《"+str(_cfg.title)+"》："+str(first.title),true)
func _status()->String:
	if not _attached:return "unavailable"
	var q:Dictionary=_p.journey
	if not q.accepted:return "idle"
	var row:=_row()
	if row.is_empty():return "complete"
	if q.arrived and (not row.battle or q.won):return "ready"
	return "battle" if q.arrived else "seek"

## UI host stages start/physical arrival/claim on one candidate. The three existing
## rules are synchronous; temporarily binding their private dictionary does not touch
## the live profile or the separate bound-battle token.
func stage_world_action(action:String,map_id:String="",cell=[])->Dictionary:
	if not _attached or not _token.is_empty():return _ret(false,"pending","旅程未就绪或已有绑定战斗。")
	var live=_p;var candidate=live.duplicate(true);_p=candidate
	var r:Dictionary
	match action:
		"start":r=start()
		"arrive":r=on_arrive(map_id,cell)
		"claim":r=claim()
		_:r=_ret(false,"invalid","未知旅程操作。")
	_p=live
	if r.ok and r.changed:r.profile=candidate
	return r

func on_arrive(map_id:String,cell)->Dictionary:
	if _status()!="seek":return _ret(false,"not_seeking","此时无需确认格点")
	var row:=_row()
	if map_id!=row.map:return _ret(false,"other_map","不在目标地图")
	var entry:=entry_status(map_id)
	if not entry.ok:return entry
	if _coord(cell)!=_coord(row.cell):return _ret(false,"other_cell","尚未到达指定格")
	_p.journey.arrived=true
	return _ret(true,"arrived","到达"+str(row.place)+"，请"+("赢下本地试炼" if row.battle else "收取这一站的委托报酬"),true)

func begin_battle(map_id:String,snapshot:Dictionary)->Dictionary:
	if _status()!="battle":return _ret(false,"no_quest_battle","这场是普通斗法，不影响委托")
	var row:=_row()
	if map_id!=row.map:return _ret(false,"other_map","不在目标地图")
	var entry:=entry_status(map_id)
	if not entry.ok:return entry
	var id=snapshot.get("battle_id")
	if not id is String or id.is_empty() or snapshot.get("result")!="":return _ret(false,"bad_battle","只绑定刚开始的未结算战斗")
	if id in _p.journey.victories:return _ret(false,"already_used","这场胜利已结算")
	if not _token.is_empty() and _token!=id:return _ret(false,"pending","请先结束或退出上场斗法")
	_token=id
	return _ret(true,"bound","已绑定本场本地试炼")
func abandon_battle()->Dictionary:
	var had:=not _token.is_empty()
	_token=""
	return _ret(had,"abandoned" if had else "no_battle","退出未获胜斗法，不发奖；可重试")
## Stage a bound, optional quest win in a copy of the player record. Keep the live
## quest token until the same durable write as the ordinary battle award succeeds.
func stage_bound_win(candidate:Dictionary,map_id:String,snapshot:Dictionary)->bool:
	if _status()!="battle" or snapshot.get("result")!="win" or _token.is_empty():return false
	if map_id!=_row().map or snapshot.get("battle_id")!=_token:return false
	var state=candidate.get("journey",{})
	if not _valid_state(state) or state!=_p.journey or _token in state.victories:return false
	state.victories.append(_token);state.won=true
	return true
func on_battle_result(map_id:String,snapshot:Dictionary)->Dictionary:
	if _status()!="battle":return _ret(false,"no_quest_battle","没有待结算的委托战斗")
	if map_id!=_row().map:return _ret(false,"other_map","不在目标地图")
	if _token.is_empty() or snapshot.get("battle_id")!=_token:return _ret(false,"not_bound","这场不属于当前委托")
	var result=snapshot.get("result")
	if result=="":return _ret(false,"still_fighting","尚未分出胜负")
	if result!="win" and result!="lose":return _ret(false,"bad_result","未知结算；未变更进度")
	if result=="lose":
		_token="";return _ret(true,"retry","试炼未过；任务保留，可原地再战")
	_p.journey.victories.append(_token);_p.journey.won=true;_token=""
	return _ret(true,"won","试炼通过，请领取该站委托报酬",true)
func claim()->Dictionary:
	if _status()!="ready":return _ret(false,"not_ready","没有可领取的委托报酬")
	var row:=_row();var reward:Dictionary=row.reward
	var item:=str(reward.get("item_id",""))
	var current=_p.inventory.get(item,0)
	if not _integer(_p.get("gold")) or _p.gold<0 or (not item.is_empty() and (not _integer(current) or current<0)):
		return _ret(false,"wallet_invalid","背包或金币数据异常，整笔奖励未写入")
	_p.gold=int(_p.gold)+int(reward.gold)
	if not item.is_empty():_p.inventory[item]=int(current)+int(reward.count)
	_p.journey.receipts.append(row.id)
	_p.journey.arrived=false;_p.journey.won=false
	var result:=_ret(true,"claimed","委托报酬：银两 +%d"%int(reward.gold)+("、%s ×%d"%[reward.item_name,int(reward.count)] if not item.is_empty() else ""),true)
	result.reward=reward.duplicate(true);result.stage_id=row.id
	return result

func summary()->Dictionary:
	var status:=_status();var r:=_row();var q:Dictionary=_p.get("journey",{})
	var objective:=""
	match status:
		"idle":objective="接下竹简，开启四境传笺。"
		"seek":objective="前往%s的 (%d, %d)。"%[r.place,int(r.cell[0]),int(r.cell[1])]
		"battle":objective="在%s赢下本次试炼；退出或失败可以重试。"%r.place
		"ready":objective="领取「%s」的委托报酬。"%r.title
		"complete":objective="竹简已归档。所有已安装地图均可自由重访。"
		_:objective=_why
	var needs:=status in ["idle","seek","battle"]
	var missing:bool=needs and _known and not _available.has(r.get("map",""))
	var msg:=objective
	if missing:msg="资源中缺少 %s；委托暂停，不会跳关。"%r.map
	elif needs and not _known:msg="尚未盘点可用地图。"
	return {"status":status,"objective":objective,"message":msg,"route_title":_cfg.get("title",""),"stage_title":r.get("title",""),"stage_id":r.get("id",""),"story":r.get("story",""),"stage_index":q.get("receipts",[]).size(),"stage_count":_cfg.get("stages",[]).size(),"current_map":r.get("map",""),"target_cell":_coord(r.get("cell")),"requires_battle":r.get("battle",false),"reward":r.get("reward",{}).duplicate(true),"unlocked":_unlocked(),"missing_map":missing,"maps_known":_known,"battle_bound":not _token.is_empty(),"source":_cfg.get("source","")}
