extends RefCounted
## Manual sparring roster; no save-writing, encounter-table or official drop claims.
const Formation=preload("res://game/local_battle_formation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Reader=preload("res://units/c3_reader.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const CODES={"idle":100,"walk":110,"run":120,"attack":401,"hit":320,"ko":330,"cast":520}
const ESSENTIAL=["idle","attack","hit","ko"]
const BOUNDS=["hp","mp","atk","def","spd"]
var root_path:=""
var skipped:Dictionary={}
var rows:Dictionary={}
var _cfg:Dictionary={}
var _codec=Codec.new()
var elapsed_ms:=0
func _bad(s:String)->Dictionary:return {"ok":false,"message":s}
func _read(rel:String,cap:int)->String:
	var path:String=_codec._safe_file(Array(rel.split("/")))
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if not f or f.get_length()>cap:return ""
	var b:PackedByteArray=f.get_buffer(f.get_length())
	if b.find(0)>=0:return ""
	return _codec._decode(b,_codec._utf8_probe(b))
func _cfg_ok(c)->bool:
	if not c is Dictionary or c.get("schema")!="kx.practice-opponents/1" or c.get("equipment_rewards")!=false:return false
	if not c.get("types") is Array or c.types.is_empty() or c.types.size()>64 or not c.get("slot_profiles") is Array or c.slot_profiles.size()!=2 or not c.get("source_skill_allow") is Array:return false
	for id in c.types:
		if not id is String or not id.is_valid_int() or id.length()!=6 or str(int(id))!=id:return false
	for p in c.slot_profiles:
		if not p is Dictionary:return false
		for k in BOUNDS:
			var n=p.get(k)
			if not (n is float or n is int) or not is_finite(float(n)) or float(n)!=floor(float(n)) or n<1 or n>100000:return false
	return true
func _check_model(look:String)->Dictionary:
	if NativeStarter.applies(look):return NativeStarter.verify_native(_codec.root_path if not _codec.root_path.is_empty() else root_path,look)
	var sub:=["c3","monster",look]
	var meshfile:String=_codec._safe_file(sub+["1.c3"])
	var texfile:String=_codec._safe_file(sub+["1.dds"])
	if meshfile.is_empty() or texfile.is_empty():return _bad("原模型或同目录原贴图不存在。")
	var raw:Dictionary=Reader.layout(meshfile)
	if raw.is_empty() or raw.body.is_empty():return _bad("无法读取 PHY4 主体。")
	var slot:int=raw.names.find("v_body")
	var bind=Reader.block_for(raw,"v_body",slot,0)
	if bind.is_empty() or int(raw.body.max_bone)>=int(bind.nb):return _bad("主体的蒙皮与骨骼数量不符。")
	var f=FileAccess.open(texfile,FileAccess.READ)
	if not f or f.get_length()<128 or f.get_length()>8*1024*1024:return _bad("原 DDS 长度异常。")
	var b=f.get_buffer(f.get_length());var im:=Image.new()
	if b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>2048 or b.decode_u32(16)>2048 or im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return _bad("原贴图解码失败或透明。")
	var motion:Dictionary={};var missing:Array=[]
	for action in CODES:
		var path:String=_codec._safe_file(sub+[str(CODES[action])+".c3"])
		var clip=Reader.block_for(Reader.layout(path),"v_body",slot,bind.nb) if not path.is_empty() else {}
		if clip.is_empty() or int(clip.frames)<2 or clip.get("keys",PackedInt32Array()).size()<2:missing.append(action);continue
		motion[action]=int(clip.frames)
	for act in ESSENTIAL:
		if not motion.has(act):return _bad("缺少已经核对骨骼的必需动作："+act)
	return {"ok":true,"bones":int(bind.nb),"vertices":raw.body.pos.size(),"actions":motion,"missing":missing,"texture_px":im.get_size()}
func load_local(path:String)->Dictionary:
	var start:=Time.get_ticks_msec()
	rows.clear();skipped.clear();root_path=path;_cfg={}
	if path.is_empty():return _bad("尚未选择外部客户端。")
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://rules/source_encounters.json"))
	if not _cfg_ok(cfg):return _bad("单机演武配置无效。")
	_cfg=cfg;_codec.root_path=path;_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pets:=_read("ini/EudemonType.ini",3*1024*1024);var monsters:=_read("ini/monstertype.ini",4*1024*1024)
	if pets.is_empty() or monsters.is_empty():return _bad("没有可读取的原幻兽表/怪物表；不使用临时替身。")
	var tags:Dictionary={};var ambiguity:Dictionary={};var by_look:Dictionary={}
	for line in pets.split("\n",false):
		var a:=line.strip_edges().split("\t",true)
		if a.size()<81 or not a[0].is_valid_int() or not a[79].is_valid_int():continue
		if a[79].length()!=3:continue
		var look:=str(a[79])
		by_look[look]=int(by_look.get(look,0))+1
		if not a[0] in _cfg.types:continue
		if tags.has(a[0]):ambiguity[a[0]]=true;continue
		tags[a[0]]={"type_id":a[0],"name":a[1],"look":look,"associated_field":a[77],"second_look":a[80],"monster_ids":[],"aliases":[]}
	for line in monsters.split("\n",false):
		var a:=line.replace("\t"," ").split(" ",false)
		if a.size()<3 or not a[0].is_valid_int() or not tags.has(a[2]):continue
		var t:Dictionary=tags[a[2]];t.monster_ids.append(a[0]);if not a[1] in t.aliases:t.aliases.append(a[1])
	var native:Dictionary={}
	for id in _cfg.types:
		if ambiguity.has(id) or not tags.has(id) or tags[id].name.is_empty() or tags[id].monster_ids.is_empty():skipped[id]="原物种行或怪物连接缺失、重复。";continue
		var t:Dictionary=tags[id]
		if not native.has(t.look):native[t.look]=_check_model(t.look)
		var art:Dictionary=native[t.look]
		if not art.ok:skipped[id]=art.message;continue
		t.merge(art);t.avatar="monster_"+str(t.look);t.shared_look=int(by_look.get(t.look,0));t.type_name=t.name;t.practice_skill=str(t.associated_field) if t.associated_field in _cfg.source_skill_allow and t.actions.has("cast") else ""
		rows[id]=t
	elapsed_ms=Time.get_ticks_msec()-start
	if rows.size()<2:return _bad("至少需要两种具有原模型、原贴图和完整必需动作的物种。")
	return {"ok":true,"count":rows.size(),"skipped":skipped.duplicate(),"elapsed_ms":elapsed_ms}
func options()->Array:
	var a:Array=[]
	for id in _cfg.get("types",[]):
		if rows.has(id):a.append(rows[id].duplicate(true))
	return a
func max_enemies()->int:return int(Formation.policy().get("max_enemies",0))
func selection_error(ids:Array)->String:
	if ids.size()<2 or ids.size()>max_enemies():return "敌方人数不在本机演武开放范围。"
	var bodies={}
	for id in ids:
		if not id is String or not rows.has(id):return "请选择已核验的原物种。"
		var r=rows[id];var look=str(r.get("look",""))
		var folder=str(r.get("avatar","")).trim_prefix("monster_")
		if look=="" or str(r.get("second_look",""))!=look or not str(r.get("avatar","")).begins_with("monster_") or not folder.is_valid_int() or folder.length()>4 or int(folder)!=int(look):return "各席必须为明确关联的真实原身体。"
		bodies[look]=int(bodies.get(look,0))+1
	if bodies.size()<Formation.distinct_required(ids.size()):return "2至9席需不同原外观；10席至少9种原外观，仅可复用一个独立实例。"
	return ""
func make_battle(base,profile:Dictionary,ids:Array,seed_value:int=1)->Dictionary:
	if base==null or base.encounter.is_empty() or not profile.get("pets") is Dictionary:return _bad("原角色或普通规则未就绪。")
	var problem=selection_error(ids)
	if problem!="":return _bad(problem)
	for id in ids:
		# Verify actual current selected appearance, not a pasted/stale summary.
		var row=rows[id]
		if not _check_model(str(row.avatar).trim_prefix("monster_")).ok:return _bad("当前原角色文件有变或缺动作：%s。"%str(row.name))
		if has_method("source_current") and not call("source_current",str(row.look)):return _bad("核验后原资料改变，请重新读取。")
	var copy=Book.new();base.snapshot_for_battle(copy)
	if not Formation.extend(copy.encounter,ids.size()):return _bad("仅可创建独立的普通演武编队。")
	var avatars:Dictionary={};var names:Array=[];var look_counts={}
	for id in ids:
		var l=str(rows[id].look);look_counts[l]=int(look_counts.get(l,0))+1
	for i in ids.size():
		var t:Dictionary=rows[ids[i]];var enemy:Dictionary=copy.encounter.units[4+i]
		var slot:String=enemy.id
		enemy.name=("%s·%d"%[t.name,i+1]) if look_counts[str(t.look)]>1 else t.name;enemy.source_type=t.type_id;enemy.source_appearance=t.avatar;enemy.skills=[]
		if not str(t.practice_skill).is_empty() and copy.catalog.skills.has(t.practice_skill):enemy.skills=[t.practice_skill]
		copy.encounter.enemy_auto[slot]=enemy.skills+["attack"];enemy.merge(_cfg.slot_profiles[mini(i,1)],true)
		avatars[slot]=t.avatar;names.append(enemy.name)
	var err:Array=copy._validate_encounter(copy.encounter,copy.catalog,ids.size())
	if not err.is_empty():return _bad("单机演武校验失败："+str(err))
	var sim=Sim.new().setup(copy);sim.start(profile.duplicate(true),seed_value)
	# A practice simulation never receives an economic/quest settlement receipt.
	sim.battle_id=""
	for id in sim.units:avatars[id]=sim.units[id].source_appearance
	return {"ok":true,"sim":sim,"avatars":avatars,"label":"自选演武 · "+" / ".join(names),"mode":"sparring","rewards":false}
