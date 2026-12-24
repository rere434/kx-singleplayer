extends RefCounted
## Ordinary rewarded battles ONLY. Local, explicit map assignments; the source rows do not establish original spawn tables.
const Sources=preload("res://game/source_encounters.gd")
const Codec=preload("res://runtime/content_db.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const CFG="res://rules/field_encounters.json"
const PATCH="user://field_encounters.local.json"
const MAPS={"bamboo":"竹林","southgate":"南门","hou-pk01":"演武场","5topure05-01":"洞窟"}
const CANON=["100110","401800","211300","300110","422900","200110","311700","300800","412600"]
const BASE=["300800","412600"]
var root_path=""
var rows={}
var policy_error=""
var registry
var map_files={}
func _bad(s:String)->Dictionary:return {"ok":false,"message":s}
func _validate(d)->String:
	if not d is Dictionary or d.keys().size()!=2 or d.get("schema")!="kx.ordinary-field/1" or not d.get("maps") is Dictionary or d.maps.size()!=MAPS.size():return "普通遭遇配置结构或四图清单不完整。"
	for key in MAPS:
		var detail=d.maps.get(key)
		if not detail is Dictionary or detail.size()!=2 or not detail.get("types") is Array or detail.types.size()!=2:return "缺少有效双敌配置："+key
		var a=detail.types
		if a[0] not in CANON or a[1] not in CANON or a[0]==a[1]:return "原物种ID不在核实名单中或重复："+key
		var pct=detail.get("stat_percent")
		if not (pct is int or pct is float) or not is_finite(float(pct)) or floor(float(pct))!=pct or pct<75 or pct>150:return "普通敌方强度须为75至150的整百分比："+key
	return ""
func configure(normal,patch=null)->Dictionary:
	rows={};policy_error=_validate(normal)
	if policy_error!="":return _bad(policy_error)
	var mix:Dictionary=normal.duplicate(true)
	if patch!=null:
		if not patch is Dictionary or patch.size()!=1 or not patch.get("maps") is Dictionary or patch.maps.is_empty():policy_error="普通遭遇覆盖仅允许 maps 对象。";return _bad(policy_error)
		for key in patch.maps:
			if not MAPS.has(key) or not patch.maps[key] is Dictionary or patch.maps[key].is_empty():policy_error="不能将未知地形、空条目配置成有奖地图。";return _bad(policy_error)
			for field in patch.maps[key]:
				if field not in ["types","stat_percent"]:policy_error="普通遭遇不接受奖励、掉率等未授权配置字段。";return _bad(policy_error)
				mix.maps[key][field]=patch.maps[key][field]
	policy_error=_validate(mix)
	if policy_error!="":return _bad(policy_error)
	rows=mix.maps.duplicate(true);return {"ok":true}
func load_local(path:String)->Dictionary:
	root_path=path;registry=null;map_files={};rows={}
	var patch=null
	if FileAccess.file_exists(PATCH):
		var f=FileAccess.open(PATCH,FileAccess.READ)
		if f==null or f.get_length()>16384:policy_error="普通遭遇覆盖不可读或过大。";return _bad(policy_error)
		patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:policy_error="普通遭遇覆盖不是有效JSON对象。";return _bad(policy_error)
	var r=configure(JSON.parse_string(FileAccess.get_file_as_string(CFG)),patch)
	if not r.ok:return r
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):return _bad("原资源根无法读取。")
	var db=Codec.new();db.root_path=path
	for key in MAPS:map_files[key]=not db._safe_file(["map","map",key+".dmap"]).is_empty()
	registry=Sources.new();var checked=registry.load_local(path)
	if not checked.ok:return _bad(str(checked.message))
	return {"ok":true,"species":registry.rows.size(),"maps":map_files.duplicate()}
func inspect(map_id:String,quest_trial:bool=false)->Dictionary:
	if not MAPS.has(map_id):return _bad("此图仅可游览，未配置普通敌群。")
	if not policy_error.is_empty():return _bad(policy_error)
	if not map_files.get(map_id,false):return _bad("缺少本机原地图 "+map_id+"；本次不开战。")
	if registry==null or not rows.has(map_id):return _bad("原物种和地图遭遇资料尚未就绪。")
	if quest_trial and map_id not in ["southgate","5topure05-01"]:return _bad("此地图没有指定的四境委托试炼。")
	var ids=BASE.duplicate() if quest_trial else rows[map_id].types.duplicate()
	var names=[];var looks=[]
	for id in ids:
		if not registry.rows.has(id):return _bad("物种 "+id+"："+str(registry.skipped.get(id,"未找到经核对的物种和原动作。"))+" 可继续游览；不替换成其它怪。")
		var r:Dictionary=registry.rows[id]
		if r.look!=r.second_look:return _bad("物种 "+id+" 两个原外观字段不一致；不猜模型。")
		names.append(r.name);looks.append(r.avatar)
	# The well-known benchmark is preserved only for Bamboo's unmodified original pair and explicit quest trials.
	var benchmark=quest_trial or (map_id=="bamboo" and ids==BASE)
	var scale=100 if quest_trial else int(rows[map_id].stat_percent)
	var label=("四境传笺 · 指定试炼" if quest_trial else "本机普通遭遇 · "+str(MAPS[map_id]))+"　"+" / ".join(names)
	return {"ok":true,"map":map_id,"types":ids,"looks":looks,"names":names,"baseline":benchmark,"percent":scale,"quest":quest_trial,"label":label}
func make_battle(base,profile:Dictionary,map_id:String,seed_value:int=1,quest_trial:bool=false,live_sim=null,entry_environment:Dictionary={})->Dictionary:
	var row=inspect(map_id,quest_trial);if not row.ok:return row
	# Recheck selected geometry/texture and four mandatory animations right before entry,
	# even if the chosen asset root was reorganized after the first scan.
	for id in row.types:
		var current=registry._check_model(str(registry.rows[id].look))
		if not current.ok:return _bad("物种 "+str(id)+"："+str(current.message)+"；可继续游览，不用替身。")
	if base==null or base.encounter.is_empty() or not profile.get("pets") is Dictionary:return _bad("未取得原角色与普通斗法规则。")
	var book=Book.new();base.snapshot_for_battle(book)
	for i in 2:
		var t=registry.rows[row.types[i]];var foe=book.encounter.units[4+i]
		if row.baseline and (str(foe.source_type)!=t.type_id or str(foe.source_appearance)!=t.avatar):return _bad("原基线敌方ID/外观与核实原件不符；不替代。")
		foe.name=t.name;foe.source_type=t.type_id;foe.source_appearance=t.avatar
		for field in ["hp","mp","atk","def","spd"]:foe[field]=maxi(1,roundi(int(foe[field])*int(row.percent)*.01))
		if not row.baseline:
			foe.skills=[]
			if t.practice_skill!="" and book.catalog.skills.has(t.practice_skill):foe.skills=[t.practice_skill]
			book.encounter.enemy_auto[foe.id]=foe.skills+["attack"]
	var issues=book._validate_encounter(book.encounter,book.catalog)
	if not issues.is_empty():return _bad("本机敌群配置无效："+str(issues))
	var sim=live_sim if live_sim!=null else Sim.new();sim.setup(book);sim.start(profile.duplicate(true),seed_value,0,true,preload("res://game/pet_star_environment.gd").band_for_map(entry_environment,map_id))
	var avatars={};for id in sim.units:avatars[id]=sim.units[id].source_appearance
	row.merge({"sim":sim,"avatars":avatars,"mode":"quest_trial" if quest_trial else "ordinary","rewards":"ordinary"});return row
