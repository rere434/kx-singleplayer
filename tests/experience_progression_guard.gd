extends SceneTree
const SourceCurve=preload("res://game/experience_curve.gd")
const XP=preload("res://game/experience_progression.gd")
var n=0;var failed=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label_:String):
	n+=1;if not ok:failed.append(label_)
func run():
	var base="";for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):base=arg.trim_prefix("--asset-root=")
	var s=SourceCurve.new();if not s.open(base).ok:quit(2);return
	var p={"created_role":{"name":"隔离新档"},"level":13,"xp":0};var enroll=XP.enroll(p,s,1,20)
	ck(enroll.ok and not p.has(XP.KEY),"enrollment is pure proposal, never changes existing data")
	p[XP.KEY]=enroll.marker
	ck(XP.source_matches(p,s) and XP.threshold(p,"hero",13,100)==45 and XP.threshold(p,"hero",14,100)==57 and XP.threshold(p,"pet",1,80)==6,"source-bound exact relative levels and independent pet threshold")
	ck(not XP.enroll(p,s,1,1).ok,"existing marker cannot be replaced silently")
	p=JSON.parse_string(JSON.stringify(p));ck(XP.source_matches(p,s),"exact cold JSON identity and numeric canonicalization")
	var old=p.duplicate(true);var r=XP.preview(p,"hero",13,0,45+57+7,100)
	ck(r.ok and r.level==15 and r.xp==7 and p==old,"hero preview spans variable curve without mutating")
	r=XP.apply_hero(p,109,100);ck(r.ok and p.level==15 and p.xp==7,"only explicit grant writes normalized level")
	ck(XP.threshold(p,"breeder",0,100)==9 and XP.threshold(p,"breeder",1,100)==9,"official same player need with explicitly local level-zero entry")
	r=XP.preview(p,"pet",1,5,1,80);ck(r.ok and r.level==2 and r.xp==0 and p.level==15,"pet own curve and no mutation to owner")
	var legacy={"level":13,"xp":80};r=XP.apply_hero(legacy,45,100);ck(r.ok and legacy.level==14 and legacy.xp==25,"unmarked old profile retains original flat configuration")
	var invalid=old.duplicate(true);invalid[XP.KEY].hero.thresholds[12]=1;ck(not XP.preview(invalid,"hero",13,0,3,100).ok and not XP.source_matches(invalid,s),"changed local thresholds refuse rather than fall back")
	ck(not XP.preview(old,"hero",13,45,1,100).ok and not XP.preview(old,"hero",251,0,1,100).ok,"mismatched remainder or level refuses")
	var fresh=SourceCurve.new();ck(not XP.source_matches(old,fresh) and XP.source_matches({},fresh),"root missing locks source-marked but not legacy")
	print("EXPERIENCE_PROGRESSION_GUARD "+JSON.stringify({"checks":n,"errors":failed}));quit(0 if failed.is_empty() else 1)
