extends SceneTree
## Read-only real 27→28-win original same UID forge outcome; original failure
## details are captured separately by the production host, not recreated.
const Terms=preload("res://game/ordinary_forge_terms.gd")
const State=preload("res://game/addition_state.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	if ok:passed+=1
	else:errors.append(label)
func run():
	var a={}
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--") and v.contains("="):a[v.get_slice("=",0)]=v.substr(v.find("=")+1)
	for k in ["--source","--before","--after"]:
		if not a.has(k):quit(2);return
	var terms=Terms.new()
	ck(terms.checked(a["--source"],true),"actual original Helptxt mandatory full and half-on-failure evidence")
	var shas={};var rows=[]
	for k in ["--before","--after"]:
		var f=a[k];shas[f]=FileAccess.get_sha256(f)
		var z=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
		rows.append(z.profile)
	var old=rows[0];var p=rows[1]
	var a0=State.inspect(old);var a1=State.inspect(p)
	ck(not a0.is_empty() and not a1.is_empty(),"actual both physical ledgers readable")
	var before=State.record(old,"110024");var after=State.record(p,"110044")
	ck(before.get("uid")==4 and after.get("uid")==4 and not a1.pieces.has("110024"),"actual original same UID migrated to sourced final item")
	ck(before.get("wear")==100 and after.get("wear")==10 and old.wins==27 and p.wins==28,"actual repair then normal victory wear, not synthetic current damage")
	for k in ["dragon","nimbus","refine","socket","soul","rank","points"]:
		ck(before.get(k)==after.get(k),"actual pre-existing property retained "+k)
	ck(old.gold==716 and p.gold==287 and p.level==144 and p.xp==44,"actual real expenses and earned subsequent normal reward")
	for f in shas:ck(FileAccess.get_sha256(f)==shas[f],"read-only exact original test fixture bytes")
	print("ORDINARY_FORGE_ACTUAL_READBACK ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
