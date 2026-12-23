extends SceneTree
const B=preload("res://game/breeder_policy.gd")
const R=preload("res://game/role_creation.gd")
var passed=0
var failed=[]
func ck(b,label):
	if b:passed+=1
	else:failed.append(label)
func _initialize():
	var cfg=B.rules()
	ck(cfg=={"enabled":true,"seconds_per_level":9,"min_seconds":1},"default published principle, separate local policy")
	var p={"created_role":{"version":R.VERSION,"leader":0,"avatar":"player_0001","name":"规则夹具","starter_type":R.TYPE_BY_SCHOOL[4],"school_id":4,"opening_mode":"adventure"}}
	var old=p.duplicate(true)
	ck(B.eligible(p) and not B.active(p) and B.state(p)==B.empty() and p==old,"no default migration")
	ck(not B.change(p,true,func(_n):return {"ok":false}).ok and p==old,"writer failure atomic")
	ck(B.change(p,true,func(_n):return {"ok":true}).ok and B.active(p),"isolated intentional mode")
	var copy=p.duplicate(true);copy.created_role.opening_mode="experience"
	ck(not B.active(copy) and not B.change(copy,true,func(_n):return {"ok":true}).ok,"experience cannot enable")
	var d=B.divert(p,45,100,false)
	ck(d.ok and not d.diverted,"task/practice/no ordinary provenance cannot redirect")
	d=B.divert(p,145,100,true)
	ck(d.ok and d.diverted and d.state.level==1 and d.state.xp==45 and p[B.KEY].level==0,"ordinary reward plan only")
	p[B.KEY]=d.state
	ck(B.duration(p,180,cfg).seconds==171,"earned level reduces only new quote by9")
	p[B.KEY].level=100
	ck(B.duration(p,180,cfg).seconds==1 and B.duration(p,5,{"enabled":true,"seconds_per_level":9,"min_seconds":10}).seconds==5,"bounded reduction never increases shorter configured egg")
	ck(B.duration(p,180,{"enabled":false,"seconds_per_level":9,"min_seconds":1}).seconds==180,"disabled new benefit does not change base")
	ck(B.change(p,false,func(_n):return {"ok":true}).ok and B.state(p).level==100 and not B.active(p),"exit preserves earned level")
	p[B.KEY].level=-1
	ck(B.state(p).is_empty() and not B.duration(p,180,cfg).ok and not B.divert(p,45,100,true).ok,"malformed stored state never silently grants or resets")
	print("BREEDER_POLICY ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
