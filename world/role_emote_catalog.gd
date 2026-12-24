extends RefCounted
## Local noncombat character animation declarations; never sends chat or borrows another actor's files.
const DB=preload("res://runtime/content_db.gd")
const Source=preload("res://world/source_reader.gd")
var rows=[];var by_code={};var hotkey=false
func open(path:String)->void:
	rows.clear();by_code.clear();hotkey=false
	var src=Source.new();src.open(path);var db=DB.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var raw=src._bytes("ini/Act.ini",65536)
	if raw.is_empty() or raw.has(0):return
	var seen={};var parsed=[];var txt=db._decode(raw,db._utf8_probe(raw))
	for ln in txt.replace("\r","").split("\n",false):
		var v=ln.strip_edges().replace("\t"," ").split(" ",false)
		if v.size()!=10 or not v[0].is_valid_int() or v[0]!="%03d"%int(v[0]) or int(v[0])<1 or seen.has(int(v[0])) or parsed.size()>=120:return
		for i in range(1,7):
			if not v[i].is_valid_int() or int(v[i])<0 or int(v[i])>999:return
		var slug=v[8].trim_prefix("chat_").trim_suffix("Btn");if slug=="" or not slug.is_valid_identifier() or v[8]!="chat_"+slug+"Btn" or v[9]!="chat_"+slug+"Pic" or v[7].length()>24:return
		seen[int(v[0])]=true;parsed.append({"code":int(v[0]),"follow":int(v[1]),"label":v[7],"stem":slug.to_lower(),"btn":v[8],"pic":v[9]})
	rows=parsed
	for r in rows:by_code[r.code]=r
	var section="";var keys=[];var k=src._bytes("ini/HotKeySetting.ini",262144).get_string_from_ascii()
	for line in k.replace("\r","").split("\n",false):
		var l=line.strip_edges();if l.begins_with("["):section=l
		elif section=="[EMOTION]" and l.begins_with("Key="):keys.append(l)
	hotkey=keys==["Key=ALT,D"]
func proof(w,code:int)->Dictionary:
	var r=by_code.get(code,{});if r.is_empty():return {"ok":false,"why":"原动作表无此项"}
	if not is_instance_valid(w) or not w._formal_appearance or not w._m.get("external",false) or not is_instance_valid(w._actor) or not w._actor.unit_id in ["player_0001","player_0003"]:return {"ok":false,"why":"需当前地图的正式原模型"}
	if w._tour or w._occupied or w._merchant_open() or w._jump_active or not w._route.is_empty() or w._walk:return {"ok":false,"why":"请在场外先站定"}
	if r.follow!=0:return {"ok":false,"why":"此姿势包含第二个原动作；本版未核实其起止切换"}
	var id=str(w._actor.unit_id);var hand=str(w.actor_hand(id));var group="000" if hand=="" else str(w._actor._anim_dir).get_file()
	if hand!="" and code==1:return {"ok":false,"why":"原提示：不能拿着武器跳舞"}
	var clip=w._actor.emote_clip(code,group)
	if clip.is_empty():return {"ok":false,"why":"缺此体型、持械组的原动作或骨骼不符"}
	return {"ok":true,"code":code,"body":id,"group":group,"src":clip.src,"frames":clip.frames,"label":r.label}
