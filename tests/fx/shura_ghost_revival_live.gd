extends "res://tests/god_power_host.gd"
## Opt-in positive audit of real playback, separate from the numeric rule fixture.
## Never inject an individual, change its health, grant skills, or write the input slot.
const Ghost=preload("res://fx/ghost_revival_presentation.gd")
var proof={}
func stop(status:String,reason:String,code:int):
	proof.status=status;proof.reason=reason
	if is_instance_valid(ui):ui.free()
	print("GHOST_LIVE_MEDIA ",JSON.stringify(proof));quit(code)
func run():
	root.size=Vector2i(1150,780)
	var h=OS.get_environment("KX_GHOST_MEDIA_HOME").simplify_path()
	if not h.is_absolute_path() or not h.get_file().begins_with("kx-ghost-media-") or not ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") or not FileAccess.file_exists(SLOT):
		stop("ERROR","Refusing to open any ordinary player save location.",2);return
	proof.start_sha256=FileAccess.get_sha256(SLOT)
	if not await start_host():stop("ERROR","Real Godot host could not open the copied save and external root.",2);return
	var row=ui.profile.get("martial_lessons",{}).get("known",{}).get(Ghost.ID,0)
	if ui.profile.get("created_role",{}).get("school_id")!=3 or row<1 or row>9 or ui.profile.get("wins",0)<1:
		stop("BLOCKED","Requires an ordinary Shura save that has actually learned 300078 I–IX.",3);return
	if not click("进入斗法") or not await yuan_turn():stop("BLOCKED","No living caster turn in an ordinary battle.",3);return
	var s=ui.sim;var a=ui.stage;var fx=a.sk_fx;var tier=int(row)
	if not Ghost.ID in s.units.hero1.skills or s._skill(Ghost.ID).get("rank")!=tier:stop("ERROR","The real battle did not expose the saved, earned rank.",1);return
	proof.rank=tier;proof.verified_deployed=[]
	for id in ["pet1","pet2"]:
		var unit=s.units.get(id,{})
		if unit.has("shura_revival_individual"):proof.verified_deployed.append(id)
	if proof.verified_deployed.is_empty():stop("BLOCKED","No verified eligible original ghost is actually deployed; no resurrection, sound or effect is claimed.",3);return
	var seat=""
	for turn in 80:
		if s.result!="" or not await yuan_turn():break
		var choices=s.targets(Ghost.ID)
		if not choices.is_empty():seat=str(choices.front());break
		if not (await actual_cmd("defend","hero1")).get("ok",false):break
	if seat=="":stop("BLOCKED","No verified allied ghost died naturally before battle ended or the 80-action limit.",3);return
	var cost=int(s._skill(Ghost.ID).cost)
	if int(s.units.hero1.mp)<cost:stop("BLOCKED","Caster lacks the earned mana for this rank.",3);return
	if not a.loaded.get(seat,false) or not a.loaded.get("hero1",false):stop("BLOCKED","Caster or revived individual's actual display body could not be loaded.",3);return
	var corpse=s.units[seat];var before_dead=int(corpse.hp);var ident=corpse.shura_revival_individual.duplicate();var mana=int(s.units.hero1.mp)
	var start=fx.issued_sounds;var phases=[];var seen={};var numbers={};var has612=a.actors.hero1.has_source_action(612);var played612=false
	var label="";var route=fx.describe(Ghost.ID,tier);var got_route=Ghost.original(route,tier)
	var available=[];var missing=[];var wav_ok=false
	if got_route:
		for ref in route.groups:
			var key=ref.anchor+":"+ref.name
			if fx._material_texture(ref.name)!=null:available.append(key)
			else:missing.append(key)
		wav_ok=fx.audio.source_length(route.sounds.attack)>0
	fx.action_cue.connect(func(id,phase,code):
		if str(id)==Ghost.ID:phases.append([phase,code]))
	# Enter at an actual active owner turn. No mutation of the real actor or target.
	var r=await actual_cmd(Ghost.ID,seat)
	ui.auto_t.stop() # do not mix an unrelated later enemy turn into this observation window
	if not r.get("ok",false):stop("ERROR","Legal ordinary cast was refused.",1);return
	var rev=r.events.filter(func(e):return e.kind=="revive" and e.skill==Ghost.ID and e.target==seat)
	if rev.size()!=1 or before_dead!=0 or rev[0].uid!=ident[1] or rev[0].target_type!=ident[2] or rev[0].target_body!=ident[3] or rev[0].source_pet_id!=ident[0] or rev[0].rank!=tier or rev[0].after_hp!=s.units[seat].hp or rev[0].before_hp!=0 or rev[0].amount<=0 or mana-int(s.units.hero1.mp)!=cost:
		stop("ERROR","Wrong individual, mana, rank or HP in real serverless combat receipt.",1);return
	label="复起 +%d"%int(rev[0].amount)
	# Check the actually visible coordinates and labels, not just a prepared-file flag.
	var anchors={"caster":a._chest("hero1"),"target":a._chest(seat)}
	var deadline=Time.get_ticks_msec()+22000
	while Time.get_ticks_msec()<deadline:
		played612=played612 or a.actors.hero1.action=="source:612"
		for v in fx.active:
			if str(v.get("skill_id",""))==Ghost.ID:
				var kind=str(v.get("anchor_kind",""))
				if not anchors.has(kind) or not Vector2(v.pos).is_equal_approx(anchors[kind]):stop("ERROR","Original group painted at the wrong battle anchor.",1);return
				seen[kind+":"+str(v.source_group)]=true
		for t in a.tips:
			if t.text==label:numbers[t.id]=true
		if not a.presentation_blocked() and not numbers.is_empty():break
		await process_frame
	var sound_delta=fx.issued_sounds-start
	proof.merge({"original_rank_cache":got_route,"mp_spent":mana-int(s.units.hero1.mp),"target":seat,"hp_restored":rev[0].amount,"own_612_available":has612,"own_612_played":played612,"sound_source_decoded":wav_ok,"actual_sound_requests":sound_delta,"observed_phases":phases,"drawn_groups":seen.keys(),"missing_original_groups":missing,"number_at_real_seat":numbers.keys()},true)
	if sound_delta!=int(wav_ok) or (wav_ok and fx.audio.last_ref.to_lower()!="sound/tskill-magic.wav") or (got_route and has612)!=played612 or numbers.keys()!=[seat] or seen.size()!=available.size() or not available.all(func(k):return seen.has(k)) or phases!=([["attack",612],["hit",0]] if got_route else []):
		stop("ERROR","Observed playback did not match this exact local source and target.",1);return
	if not got_route or not missing.is_empty() or not has612 or not wav_ok:stop("PARTIAL","Actual revival and available original presentation verified; some local original media is absent.",4);return
	stop("PASS","Natural death, paid same-individual revival, original sound, two spatial groups, own 612 and HP number verified.",0)
