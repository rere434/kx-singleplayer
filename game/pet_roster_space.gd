extends RefCounted
## Carry space, not battle party or incubation/cage/home capacity.
## Only this feature's receipts establish an earned original numbered storage slot.
const KEY="pet_roster_space_v1"
const RULE="res://rules/pet_roster_space.json"
const OVER="user://pet_roster_space.local.json"
const MODES=["guide_progression","legacy_floor"]
static func whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==float(v) and v>=lo and v<=hi
static func no(text:String)->Dictionary:return {"ok":false,"message":text}
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not d is Dictionary or d.get("schema")!="kx.pet-roster-space/1" or d.get("initial_total")!=13:return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary or o.size()>1 or (not o.is_empty() and not o.has("new_adventure_mode")):return {}
		if o.has("new_adventure_mode"):d.new_adventure_mode=o.new_adventure_mode
	if d.get("new_adventure_mode") not in MODES:return {}
	var levels=[];var last=0
	for k in ["second_min_levels","third_min_levels"]:
		if not d.get(k) is Array or d[k].size()!=9:return {}
		for l in d[k]:
			if not whole(l,1,200) or int(l)<last:return {}
			last=int(l);levels.append(last)
	d.levels=levels;return d
static func identity(p:Dictionary)->Dictionary:
	# No dependency on the creator / capture subsystem here; keep save roles acyclic.
	var r=p.get("created_role",{})
	if not r is Dictionary or not r.get("name") is String or r.name=="" or not whole(r.get("school_id"),1,64) or not r.get("avatar") is String or not r.get("starter_type") is String or r.get("opening_mode","experience") not in ["experience","adventure"]:return {}
	return {"name":r.name,"school":int(r.school_id),"avatar":r.avatar,"starter":r.starter_type,"opening":r.get("opening_mode","experience")}
static func same_owner(value,who:Dictionary)->bool:
	if not value is Dictionary or value.size()!=who.size():return false
	if who.is_empty():return value.is_empty()
	for k in ["opening","name","avatar","starter"]:
		if value.get(k)!=who.get(k):return false
	return whole(value.get("school"),1,64) and int(value.school)==int(who.school)
static func initial(who:Dictionary,mode:String,floor_:int)->Dictionary:return {"v":1,"owner":who,"mode":mode,"floor":floor_,"opened_at":[]}
static func mark_new(p:Dictionary,legacy:int)->Dictionary:
	var c=config();var who=identity(p)
	if c.is_empty() or who.is_empty() or p.has(KEY) or not whole(legacy,1,100000000):return no("随身幻兽空间配置或角色身份无效，未建立新故事档。")
	var mode=str(c.new_adventure_mode) if who.opening=="adventure" else "legacy_floor"
	p[KEY]=initial(who,mode,13 if mode=="guide_progression" else legacy);return {"ok":true}
static func inspect(p:Dictionary,legacy:int)->Dictionary:
	var conf=config()
	if conf.is_empty():return no("随身空间配置无效；保留名册和原实物，未新增格。")
	if not p.get("pets") is Dictionary or not whole(p.get("level"),1,10000) or not whole(legacy,1,100000000):return no("随身空间或人物等级资料不完整；未改动。")
	var who=identity(p)
	# Absent marker = a previous-version save (or an anonymous test / experience
	# profile). A read must not synthesize claimed levels or rewrite the archive.
	var d=p.get(KEY,initial(who,"legacy_floor",legacy))
	if not d is Dictionary or d.size()!=5 or d.get("v")!=1 or not same_owner(d.get("owner"),who) or (p.has(KEY) and who.is_empty()) or d.get("mode") not in MODES or not whole(d.get("floor"),1,100000000) or not d.get("opened_at") is Array or d.opened_at.size()>18:return no("随身空间记录异常，原宠保留，不自动修档。")
	if d.mode=="guide_progression" and (int(d.floor)!=13 or who.get("opening")!="adventure"):return no("随身空间开局记录不符；未改动。")
	for i in d.opened_at.size():
		if not whole(d.opened_at[i],int(conf.levels[i]),10000):return no("已有空间记录未通过等级/顺序核对；未改动。")
	var total=preload("res://game/mature_egg_custody.gd").occupied(p)
	if total>=1000000:return no("课堂或随身保管记录不完整；原宠保留，不新增领取。")
	var opened=d.opened_at.size()
	var limit=int(d.floor) if opened==0 else maxi(int(d.floor),13+opened)
	return {"ok":true,"state":d,"levels":conf.levels,"limit":limit,"n":total,"opened":opened,"owner":who,"level":int(p.level),"current_over":maxi(0,total-limit),"legacy":d.mode=="legacy_floor"}
static func room(p:Dictionary,legacy:int)->Dictionary:
	var d=inspect(p,legacy)
	if not d.ok:return d
	if d.n>=d.limit:return {"ok":false,"full":true,"limit":d.limit,"message":"随身幻兽已满（%d/%d）。可按人物等级在幻兽名单下方开启随身格，或寄存一只符合条件的储备宠。未移动原实物。"%[d.n,d.limit]}
	return {"ok":true,"limit":d.limit}
static func slot_name(i:int)->String:return "第%s梯队第%d格"%["二" if i<9 else "三",i%9+1]
static func preview(p:Dictionary,legacy:int,index:int)->Dictionary:
	var v=inspect(p,legacy)
	if not v.ok:return v
	if v.owner.is_empty():return no("仅有正式身份的角色可登记永久扩容；当前旧容量保留。")
	if index<0 or index>17:return no("不是随身梯队格。")
	if index<int(v.opened):return no("这格已开启，不重复登记。")
	if index!=int(v.opened):return no("须先开启前面的幻兽空间："+slot_name(int(v.opened))+"。")
	var lv=int(v.levels[index])
	if v.level<lv:return no("%s 需人物达到%d级；当前%d级。"%[slot_name(index),lv,v.level])
	var after=maxi(int(v.state.floor),14+index);var note="旧容量保底不变；本次只登记此原格，未额外增加可携带数。" if after==int(v.limit) else "随身上限 %d → %d。"%[v.limit,after]
	return {"ok":true,"owner":v.owner,"expected":int(v.opened),"index":index,"min_level":lv,"mode":v.state.mode,"floor":int(v.state.floor),"after":after,"message":"免费开启%s？%s 不新增出战位。"%[slot_name(index),note]}
static func confirm(p:Dictionary,legacy:int,q:Dictionary,writer:Callable)->Dictionary:
	if not q.get("ok") or not whole(q.get("index"),0,17) or not writer.is_valid():return no("缺有效确认或存档器，未开启。")
	var fresh=preview(p,legacy,int(q.index))
	if not fresh.ok or fresh!=q:return no("角色或梯队格已变化，请重新选择，未重复开启。")
	var state=inspect(p,legacy).state.duplicate(true);state.opened_at.append(int(p.level))
	var next=p.duplicate(true);next[KEY]=state
	var out=writer.call(next)
	if not out is Dictionary or not out.get("ok",false):return no("存档失败，格子和所有幻兽不变，可重试。")
	p[KEY]=state
	return {"ok":true,"changed":true,"persisted":true,"message":"已免费开启%s，当前随身上限%d；同时出阵数不变。"%[slot_name(int(q.index)),int(q.after)]}
