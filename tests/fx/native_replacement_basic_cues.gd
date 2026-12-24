extends SceneTree
## Isolated actual original body/action and media binding test.
## No alternative fight, reward, mob selection or arithmetic is simulated.
const A=preload("res://units/unit_avatar.gd")
const Cues=preload("res://fx/source_combat_cues.gd")
const FX=preload("res://fx/skill_fx.gd")
const Icons=preload("res://runtime/native_item_frame0.gd")
const EXPECT={
	"400":["monster400b_401","pet014atc"],"480":["monster480_401","pet056atc"],
	"443":["monster443_401","pet044atc"],"404":["monster404_401","pet004atc"],
	"429":["monster429_401","pet023atc"],"101":["monster101_401","m001atc"]}
const ITEM_REFS={"2012097":"2020099","2012098":"2020134","2012541":"2020134","2012542":"2019016","2012547":"910008","2012548":"910008","2012549":"910008","2012550":"910008","2012551":"910008","2012552":"910008","2012553":"910008","2012554":"910008","2012684":"2019096","2001443":"2019199","2012609":"910008"}
class DiagnosticStage:
	extends Node
	var loaded={};var actors={};var sk_fx
	func _chest(_who:String)->Vector2:return Vector2(320,200)
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("NATIVE_REPLACEMENT_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var source=args[0];var stage=DiagnosticStage.new();root.add_child(stage)
	stage.sk_fx=FX.new();stage.add_child(stage.sk_fx);var fx=stage.sk_fx
	ck(fx.setup(source,args[1]),"real source runtime FX manifest")
	var c=Cues.new();c.setup(source)
	for id in EXPECT:
		var av=A.new();stage.add_child(av)
		var ok=av.configure(source,"monster_"+id,"idle","")
		ck(ok and av.has_source_action(401) and av.set_action("attack"),"real body+own compatible attack "+id)
		if not ok or av.action!="attack":av.free();continue
		var info=av.info();var exact=str(info.path).ends_with("/"+id+"/401.c3")
		ck(exact and int(info.frames)>1,"same actual model clip "+id)
		var posed=av._parts[0].posed.duplicate();av.inspect_frame(int(info.frames)/2)
		ck(av._parts[0].posed!=posed,"actual moving skin "+id)
		stage.actors["enemy1"]=av;stage.loaded["enemy1"]=true
		var link=c.basic_link(av);var pair=EXPECT[id]
		ck(link.get("group","")==pair[0] and link.get("sound_stem","")=="sound/"+pair[1],"exact original source keys "+id)
		ck(fx.groups.has(pair[0]),"corresponding exact group in local Prepare selection "+id)
		var begin=fx.issued_fx;var note=c.play_basic(stage,"enemy1")
		var ready=fx.groups.get(pair[0],{}).has("src")
		ck(fx.issued_fx-begin==int(ready) and (ready or "缺原普攻光效" in note),"only source group or explicit gap "+id)
		var snd="sound/"+pair[1]+".wav"
		var sound_seen=fx.audio.inventory.has(snd)
		ck(fx.audio.last_ref.to_lower()==snd if sound_seen else "缺原普攻音" in note,"only actual original sound or missing "+id)
		facts[id]={"frames":info.frames,"motion":info.path.get_file(),"group":pair[0],"shown":ready,"original_sound_present":sound_seen,"note":note}
		av.set_action("idle");ck(c.play_basic(stage,"enemy1")==["缺自身普攻动作401"],"no attack media on idle "+id)
		fx.audio.retire_action_voices();fx.audio.last_ref="";av.free()
	var ids=ITEM_REFS.keys();ids.append("2012555")
	var icons=Icons.read_exact(source,ids)
	ck(icons.size()==16 and icons.get("2012555",{}).get("status")=="section_missing","missing original icon entry unchanged")
	for id in ITEM_REFS:
		ck(str(icons.get(id,{}).get("rel","")).to_lower()=="data/itemminicon/"+ITEM_REFS[id]+".dds","exact original item Frame0 "+id)
		ck(icons[id].get("status") in ["dds_missing_or_unsafe","ready"],"exact DDS available or gap "+id)
	stage.free()
	print("NATIVE_REPLACEMENT_PROOF ",JSON.stringify({"checks":n,"errors":errors,"actual_source":facts,"scope":"real source diagnostic, not original tribulation battle playback"}))
	quit(0 if errors.is_empty() else 1)
