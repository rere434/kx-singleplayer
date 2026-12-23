extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var n=0;var errors=[]
func ck(ok:bool,t:String):
	n+=1
	if not ok:errors.append(t);printerr("FAMILY_VISUAL_FAIL ",t)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot());var fx=ar.sk_fx
	var sea=fx.describe("200041");var ghost=fx.describe("300053")
	ck(sea.groups[0].name=="lineupchange" and fx.groups.lineupchange.has("src") and "sound/tskill-magic.wav" in sea.sounds.values() and fx.missing_audio_refs("200041").is_empty() and ghost.groups[0].name=="conjure-xiuluo","raw inactive original stub and available actual animation/sound are not an active skill")
	var source_frames=ar.actors.hero1.action;var f=fx.issued_fx;var snd=fx.issued_sounds;var cues=fx.last_action
	for id in ["200041","300053","200082"]:
		ar.play_events([{"kind":"cast","actor":"hero1","target":"pet1","skill":id,"rank":1,"source_route":fx.describe(id)}])
		fx._process(4.)
	ck(fx.issued_fx==f and fx.issued_sounds==snd and fx.last_action==cues and ar.actors.hero1.action==source_frames,"no fake raw passive cast, even with original stub art and sound")
	var p={"hp":200,"side":"ally","source_pet_id":"caught","source_appearance":"monster_400","assist_uid":"real-individual-fixture","school_family_passive":{"skill":"200041","mode":"damage_reduction","percent":2,"key":"caught","appearance":"monster_400","uid":"real-individual-fixture"}}
	ck(Plan.family_label(p)=="海护2%","true sea damage reduction label with actual identity")
	p.school_family_passive.mode="defense_pct";ck(Plan.family_label(p)=="海防2%","distinct actual defense-stat option, no false damage reduction")
	p.school_family_passive.mode="direct_damage_bonus";p.school_family_passive.skill="300053";ck(Plan.family_label(p)=="鬼伤2%","true undead outgoing passive label")
	p.source_pet_id="replacement";ck(Plan.family_label(p).is_empty(),"replacement cannot inherit old individual's badge")
	p.source_pet_id="caught";p.assist_uid="replacement-birth";ck(Plan.family_label(p).is_empty(),"unmatched birth cannot show false passive")
	p.assist_uid="real-individual-fixture";p.hp=0;ck(Plan.family_label(p).is_empty(),"KO does not display living passive")
	p.hp=200;p.side="enemy";ck(Plan.family_label(p).is_empty(),"enemy cannot inherit owner's family passive")
	ar.free();print("FAMILY_PASSIVE_FX ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual native raw stub media, isolated event/identity fixtures, no invented active effects"}));quit(0 if errors.is_empty() else 1)
