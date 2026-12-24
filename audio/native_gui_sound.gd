extends Node
## Exact original default-skin controls only. This is not a general "button
## clicked" effect: numeric parent/child ID, ANISECTION and same event must
## all match the client source. Only actual BaseButton activation calls us.
const Resolver=preload("res://audio/source_action_sound.gd")
const Audio=preload("res://audio/external_audio.gd")
const Reader=preload("res://world/source_reader.gd")
const GUI="ini/skin/default/GUI.ini"
const NODE="OriginalGuiClickSound"
const APPROVED={
	"130-1507":{"ani":"Main_TaskBtn","event":"ClickSound","sound":"22"},
	"130-1013":{"ani":"Main_PetOfficialBtn","event":"ClickSound","sound":"34"},
	"145-1096":{"ani":"Chat_FaceBtn","event":"ClickSound","sound":"2"},
}
var resolver=Resolver.new()
var audio
var source_root=""
var prepared:=false

static func parse_controls(text:String)->Dictionary:
	var current="";var seen={};var bad={};var rows={}
	for raw in text.split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			current=line.substr(1,line.length()-2)
			if not APPROVED.has(current):current="";continue
			if seen.has(current):bad[current]=true
			seen[current]=true;rows[current]={}
			continue
		if current=="" or not line.contains("="):continue
		var pair=line.split("=",true,1);var k=pair[0].strip_edges()
		if k not in ["AniSection","ClickSound"]:continue
		if rows[current].has(k):bad[current]=true
		else:rows[current][k]=pair[1].strip_edges()
	var out={}
	for id in rows:
		var p=APPROVED[id];var row=rows[id]
		if not bad.has(id) and row.get("AniSection","")==p.ani and row.get(p.event,"")==p.sound:out[id]=p.sound
	return out

func prepare(source:String)->void:
	source_root=source.replace("\\","/").simplify_path() if source!="" else ""
	prepared=true
	resolver.setup(source_root,true)
	var reader=Reader.new();reader.open(source_root)
	var data=reader._bytes(GUI,3*1024*1024)
	resolver.actions=parse_controls(data.get_string_from_ascii() if not data.has(0) else "")
	if not is_instance_valid(audio):
		audio=Audio.new();add_child(audio)
	# Numeric exact requests discover only approved physical files. No music
	# or unrelated-directory index.
	audio.setup(source_root,{},false)

func play_click(id:String,ani:String)->Dictionary:
	if not prepared or not APPROVED.has(id) or APPROVED[id].ani!=ani:return {}
	return resolver.request(id,audio,ani,-12.)

## Preserve original business callback and keyboard route. Click sounds use
## pressed, not mouse-enter/down: cancelled presses, disabled buttons, releases
## outside and stale/queued buttons do not play. Binding exactly once prevents
## repeated connections even when the HUD is rebuilt.
static func wire(button:BaseButton,owner:Node,source:String,id:String,ani:String,action:Callable)->bool:
	if not is_instance_valid(button) or not is_instance_valid(owner) or not action.is_valid() or not APPROVED.has(id) or APPROVED[id].ani!=ani:return false
	if button.has_meta("original_gui_click_sound"):return false
	if not button.pressed.is_connected(action):return false
	button.pressed.disconnect(action);button.set_meta("original_gui_click_sound",id)
	button.pressed.connect(func():
		# Guard sound separately: an existing business callback itself retains
		# the original validation contract even for programmatic activation.
		if is_instance_valid(button) and is_instance_valid(owner) and not button.disabled and not button.is_queued_for_deletion() and button.is_visible_in_tree() and source!="" and owner.is_inside_tree() and button.is_inside_tree() and owner.is_ancestor_of(button) and (not "source" in owner or str(owner.source)==source):
			var service=owner.get_node_or_null(NODE)
			if service==null:
				service=load("res://audio/native_gui_sound.gd").new();service.name=NODE;owner.add_child(service)
			if service.get_script()==load("res://audio/native_gui_sound.gd"):
				if not service.prepared or service.source_root!=source.replace("\\","/").simplify_path():service.prepare(source)
				service.play_click(id,ani)
		if action.is_valid():action.call()
	)
	return true
