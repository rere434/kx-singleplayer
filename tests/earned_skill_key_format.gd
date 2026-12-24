extends SceneTree
const K=preload("res://game/role_emote_shortcuts.gd")
const S=preload("res://game/learned_skill_shortcut.gd")
const Ref={"kind":"skill","school":1,"id":"100003"}
func _initialize():
	var p=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])).profile
	var q=K.propose(p,2,Ref);var xs=[]
	xs.append(K.state(p).ok);xs.append(q.ok and q.candidate[K.KEY].v==3 and K.state(q.candidate).slots["2"]==Ref)
	xs.append(not K.propose(p,8,Ref).ok);xs.append(not K.propose(p,2,{"kind":"skill","school":5,"id":"100003"}).ok)
	xs.append(not S.canonical({"kind":"skill","school":1,"id":"-12345"}));xs.append(not S.canonical({"kind":"skill","school":1,"id":"100003","rank":12}))
	var unlearned={"kind":"skill","school":1,"id":"100004"};xs.append(not K.propose(p,2,unlearned).ok)
	var reloaded=JSON.parse_string(JSON.stringify(q.candidate));xs.append(K.state(reloaded).slots["2"]==Ref)
	var old=K.propose(p,3,190);xs.append(old.ok and old.candidate[K.KEY].v==1)
	var mix=K.propose(old.candidate,2,Ref);xs.append(mix.ok and K.state(mix.candidate).slots["3"]==190)
	var removed=K.propose(mix.candidate,2,0);xs.append(removed.ok and removed.candidate[K.KEY].v==1 and K.state(removed.candidate).slots["3"]==190)
	var other=q.candidate.duplicate(true);other[K.KEY].owner="different";xs.append(not K.state(other).ok)
	var bad=q.candidate.duplicate(true);bad[K.KEY].v=2;xs.append(not K.state(bad).ok)
	var oldpet={"kind":"stroll","id":"captured_1","uid":"born-reference","species":"400","seat":"reserve"}
	var pet=K.propose(p,5,oldpet);xs.append(pet.ok and pet.candidate[K.KEY].v==2)
	var mixpet=K.propose(pet.candidate,2,Ref);xs.append(mixpet.ok and K.state(mixpet.candidate).slots["5"]==oldpet)
	var stale=Ref.duplicate();stale.id="100003 ";xs.append(not S.canonical(stale))
	print("EARNED_SKILL_KEY_FORMAT ",xs.count(true),"/",xs.size()," (format only, no gameplay grants/IO)")
	quit(0 if xs.count(true)==xs.size() else 1)
