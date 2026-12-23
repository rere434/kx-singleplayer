extends SceneTree
const Track=preload("res://fx/source_camera_track.gd")
var checks=[]
var errors=[]
func ck(v:bool,msg:String):
	if v:checks.append(msg)
	else:errors.append(msg)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():quit(2);return
	var db=Track.new();ck(db.open(args[0]).ok,"load original camera refs")
	for i in 4:
		var c=db.pick(i);ck(c.ok,"explicit choice "+str(i));if not c.ok:continue
		ck(c.frames.size()==[31,31,66,65][i] and c.ms==[999,999,2166,2133][i],"true length "+str(i))
		var f=Track.at(c.frames,c.ms*.5);ck(f.eye.distance_to(c.frames[0].eye)>1 and is_finite(f.lens),"real moving view "+str(i))
	ck(not db.lookup("Camera23",1).ok,"ambiguous source row not guessed")
	var audit=db.audit_routes();ck(audit.unique>0 and audit.ambiguous>0 and audit.valid>3 and audit.valid<=31,"readable routes separated from ambiguities/missing")
	var a=db.pick(0);var b=db.pick(1)
	if a.ok and b.ok:ck(a.frames[0].eye==b.frames[0].eye and a.frames.back().eye!=b.frames.back().eye,"two source endings")
	var malformed=PackedByteArray();malformed.resize(36);malformed.encode_u32(0,1);malformed.encode_float(8,NAN)
	ck(not Track.decode(malformed).ok,"reject nonfinite lens")
	malformed.encode_float(8,20);ck(not Track.decode(malformed).ok,"reject equal target and eye")
	print("CAMERA_KEY_TEST ",JSON.stringify({"passed":checks.size(),"failed":errors,"source_audit":audit}));quit(1 if not errors.is_empty() else 0)
