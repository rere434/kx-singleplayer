extends SceneTree
const Rank=preload("res://game/ascension_authority.gd")
const Points=preload("res://game/immortal_points.gd")
const GP=preload("res://game/god_power.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Record=preload("res://game/immortal_progress_record.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String):
	if v:passed+=1
	else:errors.append(s);printerr("IMMORTAL_TRAIN_FAIL ",s)
func run():
	var source="";var f=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):f=a.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(f);var p=JSON.parse_string(bytes.get_string_from_utf8()).profile
	for r in range(11,20):
		var n=Rank.row_grade(source,r)
		ck(n.get("rank")==r and n.get("yuan_req")==130+5*(r-11) and n.get("gp_limit")==Rank.CAPS[r-11] and n.get("points_limit")==Rank.ATTR[r-11],"source original rank "+str(r))
	var y=Yuan.status(p);var a=GP.authority(p,source);var old=GP.ledger(p,a)
	ck(y.ok and y.data.level==130 and a.rank==11 and a.cap==1000 and Yuan.level_cap(p,source)==135,"real initial ascent gets next actual cap not free level")
	ck(Yuan.level_cap(p,"/nonexistent")==130 and Yuan.level_cap(p)==135,"source mismatch doesn't open next growth")
	var c=p.duplicate(true);var m=c.duplicate(true);m.erase(Rank.KEY)
	ck(Yuan.level_cap(m,source)==130 and not Rank.effective_status(m).ok,"mortal cap remains 130")
	var fake=c.duplicate(true);fake[Record.KEY]={"schema":Record.SCHEMA,"owner":Yuan.owner(c),"source_sha":a.source_sha,"rank":16}
	ck(not Rank.effective_status(fake).ok and GP.authority(fake,source).is_empty(),"fake rank alone cannot promote")
	var snap={"battle_id":"detached-test","yuanying":{"record":y.data,"hero_level":int(p.level),"battle_id":"detached-test","active":"hero","exclusive_breeder":false}}
	var split=Yuan.split(c,snap,500,source)
	ck(split.ok and split.hero==(0 if p.level>=250 else 400 if p.level>130 else 500) and split.yuan==(500 if p.level>=250 else 150 if p.level>130 else 50),"independent hero and Yuan ordinary XP destinations")
	Yuan.apply(c,split,100,source)
	ck(c.local_yuanying.level==135 and c.level==maxi(int(p.level),mini(250,int(p.level)+int((int(p.xp)+int(split.hero))/100))) and GP.ledger(c,GP.authority(c,source))==old and Rank.effective_status(c).rank==11,"detached controlled XP reaches next cap not promotion/GP")
	Yuan.apply(c,{"hero":0,"yuan":10000,"bound":true},100,source)
	ck(c.local_yuanying.level==135,"cannot climb beyond next stage")
	var d=Points.empty_vector();d.atk=5
	var q=Points.preview(c,source,d)
	ck(q.ok and Points.status(q.profile,source).remaining==0 and Points.bonus(q.profile,source).atk==20 and c.get(Points.KEY)==null and q.profile.local_yuanying==c.local_yuanying,"independent source-count permanent local points, not Yuan points")
	ck(not Points.preview(q.profile,source,{"hp":1,"mp":0,"atk":0,"def":0,"spd":0}).ok,"can't overspend source quota")
	ck(Record.valid_day("2026-12-24") and Record.valid_day("2024-02-29") and not Record.valid_day("2025-02-29"),"packed date components and real calendar")
	var controlled={"kind":"collect","ticket":"controlled-not-actual","day":"2026-12-24","rounds":3,"earned":1,"foes":[{"type":"100110","body":"monster_400","start_hp":1000,"final_hp":0}]}
	var seen={}
	ck(Record.battle(controlled,"collect",seen) and not Record.battle(controlled,"collect",seen),"controlled shape and no repeated ticket (not actual battle)")
	var premature=controlled.duplicate(true);premature.foes[0].final_hp=1
	ck(not Record.battle(premature,"collect",{}),"non-defeated enemy cannot produce receipt shape")
	var difficulty=Record.trial_difficulty({"trial_slots_base":2,"hp_base":900,"hp_step":80,"atk_base":160,"atk_step":8,"def_base":80,"def_step":6,"spd":110},17)
	var foes=[]
	for _i in int(difficulty.count):foes.append({"type":"100110","body":"monster_400","start_hp":1380,"final_hp":0})
	ck(Record.difficulty_valid(difficulty,foes),"controlled exact future trial difficulty and actual HP envelope")
	var wrong=foes.duplicate(true);wrong[0].start_hp=900
	ck(not Record.difficulty_valid(difficulty,wrong),"reject mismatched frozen upgraded trial HP")
	ck(FileAccess.get_file_as_bytes(f)==bytes,"actual input file exactly unchanged")
	print("IMMORTAL_PROGRESS_TRAIN_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
