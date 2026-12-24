extends SceneTree
const Cap=preload("res://game/hero_growth_limit.gd")
const XP=preload("res://game/experience_progression.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const SourceCurve=preload("res://game/experience_curve.gd")
var errors=[]
var passed=0
func _initialize():run.call_deferred()
func ck(ok:bool,what:String):
	if ok:passed+=1
	else:errors.append(what);printerr("HERO_CAP_FAIL ",what)
func put(v:Dictionary):
	var f=FileAccess.open(Cap.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func snap(p:Dictionary,body:String)->Dictionary:
	return {"battle_id":"controlled","yuanying":{"battle_id":"controlled","record":Yuan.status(p).data,"active":body,"hero_level":int(p.level),"exclusive_breeder":false}}
func run():
	var source="";var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-hero-cap-guard-") or not ProjectSettings.globalize_path(Cap.OVER).begins_with(h+"/") or FileAccess.file_exists(Cap.OVER):quit(2);return
	var c=SourceCurve.new();var ok=c.open(source)
	ck(ok.ok and c.threshold("hero",170,1,1)>0 and c.threshold("hero",200,1,1)>0 and c.threshold("hero",250,1,1)>0 and Cap.limit()==250,"actual level table covers even 200/250; separate local source-table cap")
	var p={"level":169,"xp":9,"created_role":{"version":1,"name":"隔离成长","leader":0,"avatar":"player_0001","school_id":6,"starter_type":"312000","opening_mode":"adventure"}}
	var q=Yuan.quote(p,source)
	if not q.ok or not Yuan.commit(p,source,q,func(_d):return {"ok":true}).ok:quit(2);return
	p[Yuan.KEY].level=130
	ck(Yuan.level_cap(p,source)==130 and Yuan.status(p).ok,"detached genuine schema, controlled Yuan cap")
	var split=Yuan.split(p,snap(p,"hero"),31,source)
	ck(split.ok and split.hero==31 and split.yuan==0,"capped Yuan gives uncapped hero actual full share")
	ck(Yuan.apply(p,split,10,source) and p.level==173 and p.xp==0 and p[Yuan.KEY].level==130,"hero crosses 170; capped Yuan unchanged")
	ck(Yuan.apply(p,Yuan.split(p,snap(p,"yuan"),270,source),10,source) and p.level==200 and p.xp==0,"capped Yuan does not lock hero even when selected")
	p.level=250;p.xp=6;p[Yuan.KEY].level=1;p[Yuan.KEY].xp=0
	split=Yuan.split(p,snap(p,"hero"),30,source)
	ck(split.ok and split.hero==0 and split.yuan==30,"hero capped, all available XP goes to Yuan")
	ck(Yuan.apply(p,split,10,source) and p.level==250 and p.xp==6 and p[Yuan.KEY].xp==30,"old capped hero remainder untouched during Yuan growth")
	put({"mode":"historical_2011"});ck(Cap.limit()==202,"explicit documented historical cap 202")
	p.level=238;p.xp=7;var old=p.duplicate(true)
	var a=XP.apply_hero(p,100,10);ck(a.ok and a.accepted==0 and p==old,"legacy above chosen historical cap retains level and XP")
	p.level=201;p.xp=9;a=XP.apply_hero(p,29,10);ck(a.ok and a.level==202 and a.accepted==1 and a.discarded==28 and p.xp==0,"partial award at historical cap, no overflow")
	put({"mode":"custom","custom_cap":50});p.level=70;p.xp=7;old=p.duplicate(true)
	a=XP.apply_hero(p,30,10);ck(a.ok and a.accepted==0 and p==old,"lower custom limit does not demote or delete old XP")
	ck(XP.preview(p,"hero",13,0,100,10,250).level==23,"generic independent profession may reuse hero threshold without binding player level policy")
	for bad in [{"custom_cap":251},{"custom_cap":0},{"custom_cap":1.5},{"custom_cap":true},{"mode":"unknown"},{"schema":"other"},{"x":1}]:
		put(bad);old=p.duplicate(true);ck(Cap.limit()==-1 and not XP.apply_hero(p,50,10).ok and p==old,"malformed override fails closed "+str(bad))
	put({"mode":"bad"});old=p.duplicate(true)
	ck(not Yuan.apply(p,{"hero":0,"yuan":30,"bound":true},10,source) and p==old,"invalid hero policy cannot partially commit Yuan experience")
	put({"mode":"source_table"})
	var legacy={"level":249,"xp":9};a=XP.apply_hero(legacy,38,10)
	ck(a.ok and a.accepted==1 and legacy.level==250 and legacy.xp==0,"unbound old flat route observes same source-table limit")
	print("HERO_GROWTH_LIMIT_GUARD ",JSON.stringify({"passed":passed,"errors":errors,"scope":"source evidence and detached controlled policies only"}));quit(0 if errors.is_empty() else 1)
