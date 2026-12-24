extends "res://game/source_encounters.gd"
## Opt-in discovery of local, plaintext game resources. No server, no account, no uploads.
## Parsing a source line, calculating one file fingerprint, or checking one motion is a work quantum.
const CACHE_REV="native-skin-v3"
const TABLE_CAP=8*1024*1024
const SOFT_MAX_ROWS=100000
const FILE_CAP=8*1024*1024
var phase:="new"
var error:=""
var paused:=false
var source_types:Dictionary={};var duplicate_types:Dictionary={};var linked:Dictionary={};var look_records:Dictionary={}
var directories:Dictionary={};var ambiguous_dirs:Dictionary={};var local_groups:Dictionary={}
var checked:Dictionary={}
var _buffer=PackedByteArray();var _offset:=0;var _utf:=false;var _mr:="";var _line_count:=0
var _todo:Array=[];var _job:Dictionary={};var _cache:Dictionary={};var _cache_path:=""
var _hits:=0;var _fresh:=0;var _linked_n:=0;var _linked_looks:=0;var _local_rows:=0;var _local_linked:=0
func _digits(s:String,cap:int)->bool:
	if s.is_empty() or s.length()>cap:return false
	for i in s.length():
		var c:=s.unicode_at(i)
		if c<48 or c>57:return false
	return true
func _fail_scan(s:String)->Dictionary:
	phase="error";error=s;_buffer=PackedByteArray();_job.clear();_todo.clear();return _bad(s)
func _set_table(p:String)->bool:
	var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
	if not f or f.get_length()<1 or f.get_length()>TABLE_CAP:return false
	_buffer=f.get_buffer(f.get_length());_offset=0;_line_count=0
	if _buffer.find(0)>=0:return false
	_utf=_codec._utf8_probe(_buffer);return true
func begin(p:String,use_cache:bool=true,create_cache_dir:bool=true)->Dictionary:
	phase="new";error="";paused=false;source_types.clear();duplicate_types.clear();linked.clear();look_records.clear();directories.clear();ambiguous_dirs.clear();local_groups.clear();checked.clear();rows.clear();skipped.clear();_cache.clear();_cache_path="";_job.clear();_todo.clear();_linked_n=0;_linked_looks=0;_local_rows=0;_local_linked=0;_hits=0;_fresh=0
	if not p.is_absolute_path() and not p.begins_with("user://") and not p.begins_with("res://"):return _fail_scan("请选择实际本机资料目录。")
	root_path=p.trim_suffix("/");_codec.root_path=root_path;_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://rules/source_encounters.json"))
	if not _cfg_ok(cfg):return _fail_scan("单机规则未就绪。")
	_cfg=cfg
	var pt=_codec._safe_file(["ini","EudemonType.ini"]);_mr=_codec._safe_file(["ini","monstertype.ini"])
	if not _set_table(pt) or _mr.is_empty():return _fail_scan("未找到可读取的 EudemonType.ini / monstertype.ini。")
	# Runtime paths are deliberately the same as UnitAvatar's; no case or filename guesses.
	var top=DirAccess.open(root_path)
	if top==null or top.is_link("c3"):return _fail_scan("模型目录缺失或是符号链接。")
	var c3=DirAccess.open(root_path.path_join("c3"))
	if c3==null or c3.is_link("monster"):return _fail_scan("没有安全可读的 c3/monster。")
	var sub=DirAccess.open(root_path.path_join("c3/monster"))
	if sub==null:return _fail_scan("没有 c3/monster 目录。")
	for s in sub.get_directories():
		if _digits(s,4) and not sub.is_link(s) and int(s)>0:
			var norm=str(int(s))
			if directories.has(norm) and directories[norm]!=s:ambiguous_dirs[norm]=true
			else:directories[norm]=s
	if use_cache:
		var cache_dir="user://local_native_discovery"
		if not create_cache_dir or DirAccess.make_dir_recursive_absolute(cache_dir)==OK:
			_cache_path=cache_dir.path_join((CACHE_REV+"/"+root_path).sha256_text()+".json")
			if FileAccess.file_exists(_cache_path) and FileAccess.get_size(_cache_path)<=4*1024*1024:
				var cached=JSON.parse_string(FileAccess.get_file_as_string(_cache_path))
				if cached is Dictionary and cached.get("rev")==CACHE_REV and cached.get("looks") is Dictionary:_cache=cached.looks
	phase="types";return {"ok":true}
func _flush_cache():
	if _cache_path.is_empty():return
	if DirAccess.make_dir_recursive_absolute(_cache_path.get_base_dir())!=OK:return
	var f=FileAccess.open(_cache_path,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"rev":CACHE_REV,"looks":_cache}))
func _parse_line():
	if _offset>=_buffer.size():
		if phase=="types":
			if not _set_table(_mr):_fail_scan("怪物表超限或不可读。");return
			phase="monsters"
		else:_finalize_index()
		return
	var end:=_buffer.find(10,_offset);if end<0:end=_buffer.size()
	var begin_at:=_offset;_offset=end+1;_line_count+=1
	if _line_count>SOFT_MAX_ROWS:_fail_scan("原表行数超限，停止读取。");return
	if end-begin_at>4096:return
	var line=_codec._decode(_buffer.slice(begin_at,end),_utf).trim_suffix("\r")
	if phase=="types":
		var a:PackedStringArray=line.split("\t",true)
		if a.size()<81 or not _digits(a[0],8) or not _digits(a[79],4) or not _digits(a[80],4) or int(a[79])==0 or a[1].strip_edges().is_empty():return
		var id:=str(a[0]);var look:=str(int(a[79]))
		if source_types.has(id):duplicate_types[id]=true;return
		source_types[id]={"type_id":id,"name":str(a[1]).left(80),"look":look,"second_look":str(int(a[80])),"associated_field":str(a[77]),"monster_ids":[],"aliases":[]}
		if not look_records.has(look):look_records[look]=[]
		look_records[look].append(id)
	else:
		var a:PackedStringArray=line.replace("\t"," ").split(" ",false)
		if a.size()<3 or not _digits(a[0],9) or not source_types.has(a[2]):return
		var id:=str(a[2]);var t:Dictionary=source_types[id];linked[id]=true
		if t.monster_ids.size()<5 and not a[0] in t.monster_ids:t.monster_ids.append(a[0])
		if t.aliases.size()<5 and not a[1] in t.aliases:t.aliases.append(str(a[1]).left(80))
func _finalize_index():
	_buffer=PackedByteArray();var seen={}
	for id in linked:
		if not duplicate_types.has(id):_linked_n+=1;seen[source_types[id].look]=true
	_linked_looks=seen.size()
	var keys=directories.keys();keys.sort_custom(func(a,b):return int(a)<int(b))
	for look in keys:
		var ids=look_records.get(look,[]);var matched=[];var normal=[];var names=[];var no_monster_link=0
		for id in ids:
			var t:Dictionary=source_types[id]
			if not t.name in names:names.append(t.name)
			if not linked.has(id):no_monster_link+=1
			if not duplicate_types.has(id) and linked.has(id):
				matched.append(id)
				if t.second_look==look:normal.append(id)
		_local_rows+=ids.size();_local_linked+=matched.size()
		var reasons:Array=[]
		if ambiguous_dirs.has(look):reasons.append("同数值有多个拼写的目录")
		if matched.is_empty():reasons.append("无唯一物种与怪物键连接")
		if normal.is_empty() and not matched.is_empty():reasons.append("原表两个外观字段不一致")
		if no_monster_link>0 and names.size()>1:reasons.append("同外观混用不同名称，含无怪物映射的物种")
		local_groups[look]={"look":look,"folder":directories[look],"types":ids,"linked":matched,"eligible":normal,"reasons":reasons,"state":"pending","renderable":false,"can_battle":false,"actions":{},"missing":[]}
	phase="ready";if local_groups.is_empty():error="没有可识别的数值外观目录。"
func cancel():paused=true
func resume():paused=false
func enqueue(look:String)->bool:
	if phase not in ["ready","verify"] or not local_groups.has(look) or checked.has(look) or look in _todo or _job.get("look","")==look:return false
	_todo.append(look);paused=false;phase="verify";return true
## Promote just one selected original body without draining a long background queue.
func prioritize(look:String)->bool:
	if checked.has(look):return true
	if _job.get("look","")==look:resume();return true
	if not look in _todo and not enqueue(look):return false
	_todo.erase(look);_todo.push_front(look);resume();return true
func enqueue_batch(n:int=4)->int:
	var q=0
	for look in local_groups:
		if q>=clampi(n,1,32):break
		if enqueue(look):q+=1
	return q
func step(budget_ms:int=6)->Dictionary:
	if paused or phase not in ["types","monsters","verify"]:return summary()
	var stop:=Time.get_ticks_usec()+clampi(budget_ms,1,20)*1000
	while Time.get_ticks_usec()<stop and not paused:
		if phase in ["types","monsters"]:_parse_line()
		elif phase=="verify":_native_step()
		else:break
	return summary()
func _job_file(n:String)->String:
	var dir=DirAccess.open(root_path.path_join("c3/monster").path_join(_job.folder))
	if dir==null or dir.is_link(n) or not dir.file_exists(n):return ""
	var p=root_path.path_join("c3/monster").path_join(_job.folder).path_join(n)
	var sz=FileAccess.get_size(p);return p if sz>0 and sz<=FILE_CAP else ""
func _native_step():
	if _job.is_empty():
		if _todo.is_empty():phase="ready";return
		var look=str(_todo.pop_front());var gr:Dictionary=local_groups[look]
		var files=["1.c3","1.dds"]
		for a in CODES:files.append(str(CODES[a])+".c3")
		_job={"look":look,"folder":gr.folder,"stage":"fingerprint","files":files,"cursor":0,"sig":[],"paths":{},"art":{"valid_base":false,"actions":{},"missing":[],"bones":0,"vertices":0,"texture":[],"why":""}}
		if ambiguous_dirs.has(look):_job.art.why="歧义目录，未读取";_finish_native(false)
		elif NativeStarter.applies(look):
			_job.stage="starter-plan";_job.native=true;_job.native_signatures={}
		return
	var j=_job;var art:Dictionary=j.art
	if j.get("native",false):
		_step_starter(j,art);return
	if j.stage=="fingerprint":
		if j.cursor<j.files.size():
			var n=j.files[j.cursor];var path=_job_file(n);j.paths[n]=path
			j.sig.append([n,FileAccess.get_sha256(path) if not path.is_empty() else ""]);j.cursor+=1;return
		j.fingerprint=JSON.stringify(j.sig).sha256_text();var cached=_cache.get(j.look,{})
		if cached is Dictionary and cached.get("fingerprint","")==j.fingerprint and _valid_art(cached.get("art")):
			j.art=cached.art.duplicate(true);_hits+=1;_finish_native(false);return
		j.stage="base";j.cursor=0;_fresh+=1;return
	if j.stage=="base":
		var raw=Reader.layout(j.paths["1.c3"]) if j.paths["1.c3"]!="" else {}
		if raw.is_empty() or raw.body.is_empty():art.why="原模型缺失或不可读";_finish_native(true);return
		var slot=raw.names.find("v_body");var bind=Reader.block_for(raw,"v_body",slot,0)
		if bind.is_empty() or raw.body.max_bone>=int(bind.nb):art.why="蒙皮绑定不匹配";_finish_native(true);return
		var path=j.paths["1.dds"];var im=Image.new();var buf=FileAccess.get_file_as_bytes(path) if path!="" else PackedByteArray()
		if buf.size()<128 or buf.slice(0,4).get_string_from_ascii()!="DDS " or buf.decode_u32(12)>2048 or buf.decode_u32(16)>2048 or im.load_dds_from_buffer(buf)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():art.why="原贴图无效或全透明";_finish_native(true);return
		art.valid_base=true;art.bones=bind.nb;art.vertices=raw.body.pos.size();art.texture=[im.get_width(),im.get_height()];j.mesh=raw.body;j.slot=slot;j.stage="motion";return
	if j.cursor>=CODES.size():_finish_native(true);return
	var a=CODES.keys()[j.cursor];j.cursor+=1
	var p=j.paths[str(CODES[a])+".c3"]
	var clip=Reader.block_for(Reader.layout(p),"v_body",j.slot,art.bones) if p!="" else {}
	if not _genuine(j.mesh,clip):art.missing.append(a)
	else:art.actions[a]=int(clip.frames)
## One original body or one original clip per quantum. Do not trust any
## user-editable art cache for the six specially named starter armor files.
func _step_starter(j:Dictionary,art:Dictionary)->void:
	if j.stage=="starter-plan":
		var plan=NativeStarter.source_plan(root_path,j.look)
		if not plan.ok:art.why=plan.message;art.missing=plan.missing;_finish_native(false);return
		j.plan=plan;j.native_signatures=plan.table_signatures.duplicate()
		j.stage="starter-body";j.cursor=0
		return
	if j.stage=="starter-body":
		var a=j.plan.files.body;var b=j.plan.files.texture
		var mesh=preload("res://runtime/local_path.gd").file(root_path,a);var tex=preload("res://runtime/local_path.gd").file(root_path,b)
		var base=NativeStarter.inspect_body(mesh,tex,j.plan.slots,j.plan.expected_bones)
		if not base.ok:art.why=base.message;art.missing=[a,b];_finish_native(false);return
		art.valid_base=true;art.bones=base.bones;art.vertices=base.vertices;art.texture=[base.texture_px.x,base.texture_px.y];j.base=base
		j.native_signatures[a]=base.mesh_sha256;j.native_signatures[b]=base.texture_sha256
		j.stage="starter-motion";return
	if j.cursor>=NativeStarter.REQUIRED.size()+NativeStarter.OPTIONAL.size():_finish_native(false);return
	var a=(NativeStarter.REQUIRED.keys()+NativeStarter.OPTIONAL.keys())[j.cursor];j.cursor+=1
	var rel=j.plan.files.get(a,j.plan.optional.get(a,""));var file=preload("res://runtime/local_path.gd").file(root_path,rel)
	var c=NativeStarter.inspect_action(j.base,file)
	if not c.ok:
		# The original 520 does not exist for five of these six bodies.
		if NativeStarter.REQUIRED.has(a):art.missing.append(rel);art.why=c.message
		else:art.optional_missing=[rel]
	else:
		art.actions[a]=int(c.frames);j.native_signatures[rel]=c.sha256
func _genuine(mesh:Dictionary,clip:Dictionary)->bool:
	if clip.is_empty() or clip.frames<2 or clip["keys"].size()<2:return false
	var first=Reader.skinned(mesh,Reader.at_frame(clip,0))
	for frac in [.25,.5,.75,1.]:
		var f=int((int(clip.frames)-1)*frac)
		if f<=0:continue
		var v=Reader.skinned(mesh,Reader.at_frame(clip,f))
		for idx in range(0,v.size(),maxi(1,v.size()/256)):
			if not v[idx].is_finite():return false
			if v[idx].distance_squared_to(first[idx])>0.000001:return true
	return false
func _valid_art(art)->bool:
	if not art is Dictionary or not art.get("valid_base") is bool or not art.get("actions") is Dictionary or not art.get("missing") is Array or not art.get("texture") is Array or not art.get("why") is String:return false
	if not (art.get("bones") is int or art.get("bones") is float) or not (art.get("vertices") is int or art.get("vertices") is float):return false
	for k in art.actions:
		if not CODES.has(k) or not (art.actions[k] is int or art.actions[k] is float) or int(art.actions[k])<2:return false
	return true
func _finish_native(save:bool):
	var j=_job;var look=str(j.look);var g:Dictionary=local_groups[look];var art:Dictionary=j.art
	if save and j.has("fingerprint"):_cache[look]={"fingerprint":j.fingerprint,"art":art.duplicate(true)};_flush_cache()
	g.actions=art.actions;g.missing=art.missing;g.renderable=art.valid_base and art.actions.has("idle")
	var ready=g.actions.size()==CODES.size()
	if j.get("native",false):
		ready=true
		for act in NativeStarter.REQUIRED:
			if not g.actions.has(act):ready=false;break
		g.native_signatures=j.native_signatures.duplicate(true);g.optional_missing=art.get("optional_missing",[])
		if ready and not NativeStarter.source_current(root_path,g.native_signatures):ready=false;art.why="原生来源文件在核验期间改变。"
	g.can_battle=g.renderable and ready and g.reasons.is_empty();g.state="battle" if g.can_battle else "partial" if g.renderable else "unusable"
	g.why=art.why;g.bones=int(art.bones);g.vertices=int(art.vertices);g.file_signatures=j.get("sig",[]).duplicate(true);checked[look]=true
	if g.can_battle:
		for id in g.eligible:
			var t:Dictionary=source_types[id].duplicate(true)
			t.merge({"avatar":"monster_"+g.folder,"actions":g.actions.duplicate(),"missing":[],"bones":g.bones,"vertices":g.vertices,"texture_px":Vector2i(int(art.texture[0]),int(art.texture[1])),"shared_look":g.types.size(),"practice_skill":str(t.associated_field) if t.associated_field in _cfg.source_skill_allow and g.actions.has("cast") else ""});rows[id]=t
	_job={}
## Transaction-only: confirm the exact nine files behind the already verified art.
## No new art is inferred from a directory, timestamp or a sibling model.
func source_current(look:String)->bool:
	var g=local_groups.get(look,{})
	if not checked.has(look) or not g.get("can_battle",false):return false
	if NativeStarter.applies(look):return NativeStarter.source_current(root_path,g.get("native_signatures",{}))
	if g.get("file_signatures",[]).size()!=9:return false
	var top=DirAccess.open(root_path)
	if top==null or top.is_link("c3"):return false
	var c3=DirAccess.open(root_path.path_join("c3"))
	if c3==null or c3.is_link("monster"):return false
	var base=root_path.path_join("c3/monster");var parent=DirAccess.open(base)
	if parent==null or parent.is_link(g.folder):return false
	var path=base.path_join(g.folder);var dir=DirAccess.open(path)
	if dir==null:return false
	for pair in g.file_signatures:
		var n=str(pair[0]);var f=path.path_join(n)
		if n.contains("/") or n.contains("\\") or dir.is_link(n) or not dir.file_exists(n) or FileAccess.get_size(f)<=0 or FileAccess.get_size(f)>FILE_CAP or FileAccess.get_sha256(f)!=str(pair[1]):return false
	return true
func summary()->Dictionary:
	var render=0;var ready=0;var partial=0;var bad=0;var incomplete=0
	for look in checked:
		var g:Dictionary=local_groups[look]
		if g.renderable:render+=1
		if g.can_battle:ready+=1
		if g.renderable and not g.can_battle and not g.missing.is_empty():incomplete+=1
		if g.state=="partial":partial+=1
		elif g.state=="unusable":bad+=1
	return {"phase":phase,"paused":paused,"types":source_types.size(),"declared_looks":look_records.size(),"linked_types":_linked_n,"linked_looks":_linked_looks,"local_dirs":directories.size(),"local_types":_local_rows,"local_linked":_local_linked,"checked":checked.size(),"renderable":render,"battle_looks":ready,"battle_types":rows.size(),"partial":partial,"missing_actions":incomplete,"unusable":bad,"cached":_hits,"verified":_fresh,"queue":_todo.size()+int(not _job.is_empty()),"error":error}
func groups()->Array:return local_groups.values()
func variants(look:String)->Array:
	var ret=[]
	if not local_groups.has(look):return ret
	for id in local_groups[look].types:
		var t:Dictionary=source_types[id];ret.append({"type_id":id,"name":t.name,"look":look,"second_look":t.second_look,"monster_ids":t.monster_ids.duplicate(),"aliases":t.aliases.duplicate(),"can_battle":rows.has(id)})
	return ret
func options()->Array:return rows.values().duplicate(true)
func make_battle(base,profile:Dictionary,ids:Array,seed_value:int=1)->Dictionary:
	return super.make_battle(base,profile,ids,seed_value)
