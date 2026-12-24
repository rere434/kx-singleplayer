extends RefCounted
## Audio-only original ActionSound -> SoundRes -> safe local WAV. No lookup
## by similar names, no music, no generated media, no simulation RNG.
const Reader=preload("res://world/source_reader.gd")
const PCM=preload("res://world/native_ambient.gd")
const CONFIG="res://rules/native_action_sound.json"
const LOCAL="user://native_action_sound.local.json"
var reader=Reader.new()
var root=""
var actions:Dictionary={}
var bad_actions:Dictionary={}
var sections:Dictionary={}
var bad_sections:Dictionary={}
var section_seen:Dictionary={}
var settings:Dictionary={}
var _numeric_only:=false
var _files:Dictionary={}
var _cursor:Dictionary={}
var receipts:Array=[]
static func safe_token(value:String,with_extension:bool=true)->bool:
	if not value.begins_with("sound/") or value.contains(".."):return false
	var leaf=value.trim_prefix("sound/")
	if with_extension:
		if not leaf.ends_with(".wav") and not leaf.ends_with(".ogg"):return false
		leaf=leaf.left(leaf.length()-4)
	if leaf.length()<1 or leaf.length()>(110 if with_extension else 96):return false
	for c in leaf.to_ascii_buffer():
		if (c>=97 and c<=122) or (c>=48 and c<=57) or c in [45,95] or (with_extension and c==46):continue
		return false
	# Reject replacement/non-ASCII rather than reinterpret it as a source filename.
	return leaf.length()==leaf.to_utf8_buffer().size()
static func normalize(s:String)->String:return s.strip_edges().replace("\\","/").to_lower()
static func policy(base,patch)->Dictionary:
	if not base is Dictionary or base.get("schema")!="kx.native-action-sound/1" or not patch is Dictionary:return {}
	var p={}
	for k in ["enabled","require_complete_variants","body_reactions"]:
		var value=patch.get(k,base.get(k))
		if not value is bool:return {}
		p[k]=value
	for k in patch:
		if not p.has(k):return {}
	return p
static func config()->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(CONFIG));var patch={}
	if FileAccess.file_exists(LOCAL):
		var d=DirAccess.open("user://")
		if d==null or d.is_link(LOCAL.get_file()):return {}
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		patch=JSON.parse_string(f.get_as_text())
	return policy(base,patch)
static func parse_actions(text:String)->Dictionary:
	var out={};var bad={};var seen={};var key_re=RegEx.new();key_re.compile("^[0-9]{4}[.][0-9]{3}[.][0-9]{4}$")
	for raw in text.split("\n",false):
		var v=raw.strip_edges().split("=",true,1)
		if v.size()!=2 or key_re.search(v[0].strip_edges())==null:continue
		var key=v[0].strip_edges();var token=normalize(v[1])
		if seen.has(key):bad[key]=true;out.erase(key);continue
		seen[key]=true
		if not safe_token(token,false) and not safe_token(token,true):bad[key]=true;continue
		out[key]=token
	return {"rows":out,"bad":bad}
static func numeric_key(value:String)->bool:
	return value.is_valid_int() and int(value)>0 and int(value)<=999999 and str(int(value))==value
static func parse_sections(text:String,numeric_only:bool=false)->Dictionary:
	var out={};var bad={};var seen={};var key=""
	for raw in text.split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			key=normalize(line.substr(1,line.length()-2))
			if not (numeric_key(key) if numeric_only else safe_token(key,false)):key="";continue
			if seen.has(key):bad[key]=true
			else:seen[key]=true;out[key]=[]
			continue
		if key=="" or not line.contains("="):continue
		var v=line.split("=",true,1)
		if v[0].strip_edges().to_lower()!="sound":continue
		var value=normalize(v[1])
		if not safe_token(value,true) or value in out[key]:bad[key]=true
		else:out[key].append(value)
	for token in seen:
		if out[token].is_empty() or bad.has(token):bad[token]=true;out.erase(token)
	return {"rows":out,"bad":bad,"seen":seen}
func setup(source:String,numeric_only:bool=false)->void:
	_numeric_only=numeric_only
	root=source.replace("\\","/").simplify_path() if not source.is_empty() else "";reader.open(root)
	# UI clicks have their own numeric source table and the existing global
	# KXSound volume, not the battle-only action/reaction preference.
	settings={"enabled":true,"require_complete_variants":true} if numeric_only else config()
	_files.clear();_cursor.clear();receipts.clear();actions={};bad_actions={}
	if not numeric_only:
		var act=reader._bytes("ini/ActionSound.ini",2*1024*1024)
		var a=parse_actions(act.get_string_from_ascii() if not act.has(0) else "");actions=a.rows;bad_actions=a.bad
	var res=reader._bytes("ini/SoundRes.ini",2*1024*1024)
	var s=parse_sections(res.get_string_from_ascii() if not res.has(0) else "",numeric_only);sections=s.rows;bad_sections=s.bad;section_seen=s.seen
func _file(ref:String)->Dictionary:
	# First batch deliberately only original, validated PCM WAV. Source OGG
	# declarations remain known but unplayed; no music or file substitution.
	if not safe_token(ref,true) or not ref.ends_with(".wav"):return {}
	var path=reader.locate(ref)
	if path.is_empty():return {}
	var dir=DirAccess.open(path.get_base_dir());var parent=DirAccess.open(root)
	if dir==null or parent==null or dir.is_link(path.get_file()) or parent.is_link(path.get_base_dir().get_file()) or not FileAccess.file_exists(path):return {}
	var n=FileAccess.get_size(path);var stamp=[path,n,FileAccess.get_modified_time(path)]
	if n<44 or n>16*1024*1024:return {}
	var sha=FileAccess.get_sha256(path)
	if sha.length()!=64:return {}
	# Hash only exact, small referenced sounds during actual requests (never
	# scan music, whole source directories, or perform IO from hover).
	if _files.has(ref) and _files[ref].stamp==stamp and _files[ref].sha==sha:return _files[ref].proof
	var p:Dictionary={};var facts=PCM.pcm(path)
	if not facts.is_empty() and n==FileAccess.get_size(path) and stamp[2]==FileAccess.get_modified_time(path) and FileAccess.get_sha256(path)==sha:
		var rel=path.get_base_dir().get_file()+"/"+path.get_file()
		if rel.to_lower()==ref:p={"ref":ref,"rel":rel,"sha256":sha,"bytes":n,"channels":facts.channels,"frames":facts.frames,"hz":facts.hz}
	_files[ref]={"stamp":stamp,"sha":sha,"proof":p}
	return p
func _declared(token:String)->Dictionary:
	if _numeric_only:
		# No numeric-stem file guessing: an explicit unique source section
		# must exist and all members must be valid original WAV references.
		return {"refs":sections[token].duplicate(),"basis":"gui_soundres"} if numeric_key(token) and sections.has(token) and not bad_sections.has(token) else {}
	if safe_token(token,true):return {"refs":[token],"basis":"direct_action"}
	if not safe_token(token,false):return {}
	if bad_sections.has(token):return {}
	if sections.has(token):return {"refs":sections[token].duplicate(),"basis":"soundres"}
	# Original older route with no SoundRes section: retain only exact
	# extension resolution, never choose a suffix or a different stem.
	var exact=[]
	for ext in [".wav",".ogg"]:
		var rel=token+ext
		if not reader.locate(rel).is_empty():exact.append(rel)
	return {"refs":exact,"basis":"exact_legacy"} if exact.size()==1 else {}
func resolve_key(key:String)->Dictionary:
	var token=str(actions.get(key,""))
	var base={"key":key,"token":token,"state":"unmapped","declared":[],"available":[]}
	if settings.is_empty() or not settings.enabled:base.state="disabled";return base
	if token=="":return base
	var group=_declared(token)
	if group.is_empty():base.state="unresolved";return base
	base.declared=group.refs;base.basis=group.basis
	for ref in group.refs:
		var proof=_file(ref)
		if not proof.is_empty():base.available.append(proof.duplicate())
	if base.available.is_empty():base.state="missing"
	elif base.available.size()!=base.declared.size():base.state="partial"
	else:base.state="complete"
	return base
func plan(key:String)->Dictionary:
	var p=resolve_key(key)
	if p.available.is_empty() or (settings.get("require_complete_variants",false) and p.state!="complete"):return p
	var idx=int(_cursor.get(p.token,0))%p.available.size()
	p.choice=p.available[idx].duplicate();p.index=idx
	return p
func request(key:String,audio,subject:String="",gain:float=-9.)->Dictionary:
	var p=plan(key);p.subject=subject;p.played=false
	if p.has("choice") and is_instance_valid(audio) and str(audio.source_root).replace("\\","/").simplify_path()==root:
		var chosen=p.choice
		if audio.has_method("play_verified_wav") and audio.play_verified_wav(chosen.ref,chosen.rel,chosen.sha256,gain):
			p.played=true;_cursor[p.token]=int(_cursor.get(p.token,0))+1
	var item={"key":p.key,"token":p.token,"basis":str(p.get("basis","")),"state":p.state,"declared_count":p.declared.size(),"readable_count":p.available.size(),"subject":subject,"played":p.played,"ref":str(p.get("choice",{}).get("ref","")) if p.played else ""}
	if p.played:item.sha256=p.choice.sha256
	receipts.append(item)
	if receipts.size()>96:receipts.pop_front()
	return item
