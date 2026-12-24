extends SceneTree
## Actual original own-source C3, WAV and exact-table evidence. Controlled
## two-body Arena presentation and real ordinary BattleSim.act, not full host.
const Resolver=preload("res://audio/source_action_sound.gd")
const Audio=preload("res://audio/external_audio.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Arena=preload("res://app/arena.gd")
const Fx=preload("res://fx/skill_fx.gd")
const Cue=preload("res://fx/source_combat_cues.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Battle=preload("res://game/battle_sim.gd")
const School=preload("res://game/martial_school.gd")
var checks={}
func _initialize():call_deferred("run")
func ck(k:String,ok:bool)->bool:
	checks[k]=ok
	if not ok:printerr("ACTION_SOUND_FAIL ",k)
	return ok
func finish():
	print("SOURCE_ACTION_SOUND_GUARD ",JSON.stringify({"passed":checks.values().count(true),"failed":checks.keys().filter(func(k):return not checks[k]),"checks":checks}))
	quit(0 if not false in checks.values() else 1)
func actual(ar,subject:String,code:int)->Array:
	return ar.source_cues.action_audio.receipts.filter(func(r):return r.played and r.subject==subject and r.key.ends_with(".%04d"%code))
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not ck("isolated home",OS.get_environment("HOME").get_file().begins_with("kx-action-sound-") and not FileAccess.file_exists("user://slot-01.json")):finish();return
	var r=Resolver.new();r.setup(source)
	if not ck("real 5670 all exact action rows including explicit values",r.actions.size()==7580 and r.bad_actions.is_empty() and r.actions["0101.999.0330"]=="sound/m001die_1"):finish();return
	var valid=Resolver.parse_sections("[sound/x]\nSound=sound/a.wav\nSound=sound/b.wav")
	ck("ordered multiple exact declared variants, not duplicate ambiguity",valid.rows["sound/x"]==["sound/a.wav","sound/b.wav"])
	var invalid=Resolver.parse_sections("[sound/x]\nSound=sound/a.wav\n[sound/x]\nSound=sound/b.wav\n[sound/y]\nSound=../x.wav")
	ck("duplicate group and unsafe source path fail closed",invalid.rows.is_empty() and invalid.bad.has("sound/x") and invalid.bad.has("sound/y"))
	var pa=Resolver.parse_actions("0001.420.0401=sound/owned.wav\n0001.420.0401=sound/other.wav\n0001.999.0320=sound/../other\n0003.420.0401=sound/M_Man_sword_Atk1.wav")
	ck("duplicate key and traversal rejected; direct exact WAV accepted",pa.rows=={"0003.420.0401":"sound/m_man_sword_atk1.wav"} and pa.bad.size()==2)
	var male=r.resolve_key("0003.420.0401");var female=r.resolve_key("0001.420.0401");var alias=r.resolve_key("0101.999.0330")
	ck("exact partial original male/female groups 3 of 4 and 1 of 4",male.state=="partial" and male.declared.size()==4 and male.available.size()==3 and female.state=="partial" and female.declared.size()==4 and female.available.size()==1)
	ck("real alias original M001Die_1 resolves M005Die_1, no filename guess",alias.state=="complete" and alias.available[0].ref=="sound/m005die_1.wav" and alias.available[0].sha256==FileAccess.get_sha256(source.path_join("sound/M005Die_1.wav")))
	ck("missing cloud original variants and corrupt 36B WAV stay silent",r.resolve_key("0535.999.0401").state=="missing" and r._file("sound/flowingwater-loop.wav").is_empty() and r._file("sound/water-loop.wav").is_empty())
	var audio=Audio.new();root.add_child(audio)
	# Deliberately stale cache inventory, actual original file resolver must
	# register the verified same-root physical name without borrowing audio.
	audio.setup(source,{"sound/m_man_sword_atk.wav":"sound/does-not-exist.wav"})
	var sequence=[]
	for i in 4:
		var p=r.request("0003.420.0401",audio,"hero1")
		if p.played:sequence.append(p.ref)
		audio.retire_action_voices()
	ck("actual original PCM plays; ordered source variants 1/2/3/1",sequence==["sound/m_man_sword_atk.wav","sound/m_man_sword_atk1.wav","sound/m_man_sword_atk2.wav","sound/m_man_sword_atk.wav"] and audio.inventory["sound/m_man_sword_atk.wav"]=="sound/M_Man_sword_Atk.wav")
	r.settings.require_complete_variants=true
	var last=audio.last_ref;var denied=r.request("0003.420.0401",audio)
	ck("strict partial policy silent without unrelated fallback",not denied.played and denied.state=="partial" and audio.last_ref==last)
	r.settings.require_complete_variants=false
	ck("verified player rejects incorrect content SHA without guessing",not audio.play_verified_wav("sound/m001och.wav","sound/M001och.WAV","0".repeat(64)) and audio.last_ref==last)
	audio.shutdown();audio.free()
	var m=School.new().setup_school(6)
	if not ck("actual ordinary school source for phase priority",m.load_source(source,"").get("ok",false)):finish();return
	var row=m.rank_row("600008",12);var route=row.route_proof.duplicate(true)
	var c={"kind":"cast","actor":"hero1","target":"enemy1","skill":"600008","rank":12,"source_route":route.duplicate(true)}
	var e={"kind":"damage","actor":"hero1","target":"enemy1","skill":"600008","rank":12,"amount":15}
	var lookup=func(_id,_rank):return route
	ck("exact original proven 320 with NULL hit sound may use body reaction",Cue.allow_body_hit([c,e],1,lookup))
	var explicit=route.duplicate(true);explicit.sounds.hit="sound/exact-but-missing.wav"
	var ce=c.duplicate(true);ce.source_route=explicit.duplicate(true)
	ck("existing exact skill hit sound wins even if WAV absent",not Cue.allow_body_hit([ce,e],1,func(_id,_rk):return explicit))
	var wrong=e.duplicate();wrong.rank=1
	ck("unverified route, wrong rank, no damage, periodic damage never derives reaction",not Cue.allow_body_hit([c,wrong],1,lookup) and not Cue.allow_body_hit([e],0,lookup) and not Cue.allow_body_hit([c,{"kind":"damage","actor":"hero1","target":"enemy1","skill":"600008","amount":0}],1,lookup) and not Cue.allow_body_hit([c,{"kind":"damage","actor":"hero1","target":"enemy1","skill":"600008","amount":15,"phase":"tick"}],1,lookup))
	# Lightweight real simulator, only two visible original avatars. No map load,
	# no ordinary rewards, no full game host or audio recording.
	var book=Book.new();if not ck("controlled real rules",book.setup().ok):finish();return
	var sim=Battle.new().setup(book);sim.start(Growth.new().setup(book).new_profile(),9)
	sim.actor="hero1";sim.pos=sim.order.find("hero1")
	sim.units.hero1.source_appearance="player_0003";sim.units.enemy1.source_appearance="monster_101"
	sim.units.enemy1.hp=sim.units.enemy1.max_hp
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(800,500);ar._appearance_root=source
	ar.sk_fx=Fx.new();ar.add_child(ar.sk_fx);ar.sk_fx.setup(source,"user://no-prepared-cache")
	ar.source_cues.setup(source)
	for id in ["hero1","enemy1"]:
		var av=Avatar.new();ar.add_child(av);av.hide()
		var body=str(sim.units[id].source_appearance)
		if not ck("actual C3 body "+id,av.configure(source,body,"idle","demo" if id=="hero1" else "")):finish();return
		ar.actors[id]=av;ar.loaded[id]=true;ar.actor_sources[id]=body;ar.flags[id]={};ar.clips[id]=0;ar._seat_generation[id]=0
	ar.source_state=sim.snapshot()
	var res=sim.act("attack","enemy1")
	if not ck("real accepted ordinary action with positive nonlethal damage",res.ok and sim.units.enemy1.hp>0 and res.events.any(func(v):return v.kind=="damage" and v.target=="enemy1" and v.amount>0)):finish();return
	var state=sim.snapshot();var rng=sim.rng.state
	ar.play_events(res.events);ar.update_state(state);await create_timer(.75).timeout
	var attacks=actual(ar,"hero1",401);var hits=actual(ar,"enemy1",320)
	ck("actual ordinary own 401 and actual positive 320 original WAV once",attacks.size()==1 and hits.size()==1 and attacks[0].ref=="sound/m_man_sword_atk.wav" and hits[0].ref=="sound/m001och.wav" and ar.sk_fx.issued_sounds==0)
	ck("audio/UI did not touch authoritative result or battle RNG",sim.snapshot()==state and sim.rng.state==rng)
	var va=ar.actors.hero1;va.set_action("attack");var real_clip=va._active.duplicate()
	va._active=real_clip.duplicate();va._active.src="c3/0001/420/401.c3"
	ck("action label alone cannot authorize playback on a borrowed clip",not ar.source_cues.play_native_action(ar,"hero1",401).get("played",false) and actual(ar,"hero1",401).size()==1)
	va._active=real_clip;va.set_action("idle")
	sim.actor="hero1";sim.pos=sim.order.find("hero1");sim.units.enemy1.hp=1
	ar.update_state(sim.snapshot())
	var lethal=sim.act("attack","enemy1");var after=sim.snapshot();var final_rng=sim.rng.state
	if not ck("real accepted lethal event",lethal.ok and sim.units.enemy1.hp==0 and lethal.events.any(func(v):return v.kind=="defeat" and v.target=="enemy1")):finish();return
	ar.play_events(lethal.events);ar.update_state(after);await create_timer(.85).timeout
	var deaths=actual(ar,"enemy1",330)
	ck("actual 330 on living-to-dead exact alias once, no duplicate lethal hit sound",deaths.size()==1 and deaths[0].ref=="sound/m005die_1.wav" and ar.actors.enemy1.action=="ko" and actual(ar,"enemy1",320).size()==1)
	ar.update_state(after);await create_timer(.3).timeout
	ck("repeated real redraw does not replay death, outcome remains intact",actual(ar,"enemy1",330).size()==1 and sim.snapshot()==after and sim.rng.state==final_rng)
	ar.flags.enemy1.erase("ko");ar.update_state(after);await create_timer(.3).timeout
	ck("initial/already-fallen pose without fresh defeat never speaks",actual(ar,"enemy1",330).size()==1)
	ar.sk_fx.audio.shutdown();ar.free();finish()
