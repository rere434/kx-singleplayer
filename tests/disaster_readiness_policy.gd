extends SceneTree
const D=preload("res://game/disaster_readiness.gd")
const Source=preload("res://game/disaster_source.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const R=preload("res://game/role_creation.gd")
var passed=0
var errors=[]
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
	if ok:passed+=1
	else:errors.append(msg);printerr(msg)
func run():
	var base=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):base=a.trim_prefix("--asset-root=")
	var cfg=D.policy()
	ck(cfg.hero_level==130 and cfg.yuan_level==130 and cfg.practice_wins==3,"original level defaults + separate local practice")
	var r=Source.new().inspect(base)
	ck(r.ok and r.quest_rows.size()==19 and r.quest_expected==19,"real source 19 task rows")
	ck(r.quest_rows[0].id==7742 and r.quest_rows[-1].id==7760 and r.quest_rows[8].id==7750,"actual chain boundaries")
	ck(r.maps.size()==6 and r.maps[4].path=="map/map/taken03.dmap" and r.maps[5].path=="map/map/dxt.dmap","original map paths")
	ck(r.enemies.size()==10 and r.enemies[0].matched and r.enemies[0].look=="541" and r.enemies[5].matched and r.enemies[5].look=="574","monster → type→look chain")
	ck(r.enemies.all(func(e):return e.matched),"all ten exact candidate row chains")
	ck(r.ui.size()==26 and r.ui.all(func(a):return a.matched),"native ANI 26 frames/backdrops")
	ck(r.ui[0].state=="文件已定位" and r.ui[0].path==Source.ICON,"original HUD icon actually present")
	ck(r.original_waves==[1,2,3,4,6,7,8,9,10] and Source.LIGHTNING==[10,15,20,25,30,35,40,50,65] and r.official_attempt_cap==1,"official nine wave count/percent/attempt")
	ck(not r.startable and not Source.new().inspect("").ok,"never admit missing source or incomplete mechanics")
	var profile={"level":130}
	ck(not D.status(profile).ok and not D.stage_win(profile,profile.duplicate(true),{},true,45),"non-role cannot earn qualification")
	var clone=profile.duplicate(true);clone[D.KEY]={}
	ck(not D.state(clone).ok and clone[D.KEY].is_empty(),"invalid state preserved")
	var f=FileAccess.open(D.OVERRIDE,FileAccess.WRITE);f.store_string('{"hero_level":131}');f.close()
	ck(D.policy().is_empty(),"invalid override no fallback")
	f=FileAccess.open(D.OVERRIDE,FileAccess.WRITE);f.store_string('{"hero_level":13,"yuan_level":1,"practice_wins":1}');f.close()
	ck(D.policy().hero_level==13 and D.policy().practice_wins==1,"isolated test-only threshold")
	var small={ "quests":r.quest_rows.size(),"maps":r.maps,"first_enemy":r.enemies[0],"last_boss":r.enemies[5],"skin_present":r.ui.filter(func(a):return a.state=="文件已定位").size(),"ui_total":r.ui.size() }
	print("DISASTER_PREFLIGHT ",JSON.stringify({"pass":passed,"fail":errors,"source":small}))
	quit(0 if errors.is_empty() else 1)
