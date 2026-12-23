extends RefCounted
## Actual approach-triggered passive. MagicType's CardShow/GetMp stub is
## not the shooting event. Only original actor's own verified bow class
## and 401 motion may be used as an explicit local adaptation.
const ID="500021"
const Native=preload("res://fx/native_pet_presentation.gd")
const Grid=preload("res://game/trap_grid.gd")
const Seal=preload("res://game/school_control.gd")
static func unit(s:Dictionary,id:String)->Dictionary:
	for u in s.get("units",[]):
		if u.get("id")==id:return u
	return {}
static func receipt(s:Dictionary,looks:Dictionary,events:Array,index:int)->Dictionary:
	var e=events[index];var who=str(e.get("actor",""));var target=str(e.get("target",""));var grade=Native.rank(e)
	if e.get("kind")!="initiative_strike" or e.get("skill")!=ID or who!="hero1" or not e.has("rank") or grade<1 or grade>12 or e.get("phase")!="before_basic" or s.get("actor")!=target or e.get("round")!=s.get("round"):return {}
	var from=unit(s,who);var to=unit(s,target)
	if from.is_empty() or to.is_empty() or from.get("side")!="ally" or to.get("side")=="ally" or int(from.get("hp",0))<=0 or int(to.get("hp",0))<=0 or to.get("local_counter_melee")!=true or from.get("source_appearance")!=e.get("source_body") or to.get("source_appearance")!=e.get("target_body") or looks.get(who)!=e.get("source_body") or looks.get(target)!=e.get("target_body"):return {}
	if not typeof(e.get("chance_pct")) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(e.chance_pct)) or float(e.chance_pct)<=0. or float(e.chance_pct)>100. or not typeof(e.get("damage_pct")) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(e.damage_pct)) or float(e.damage_pct)<=0. or float(e.damage_pct)>100.:return {}
	for field in ["sleep","bind","shura_sleep","pet_stun"]:
		if int(from.get(field,0))>0:return {}
	if not from.get("trap_frozen",{}).is_empty() or Seal.family_id(from,"stone")!="" or Seal.family_id(from,"confusion")!="":return {}
	var proof=from.get("school_initiative",{})
	if not proof is Dictionary or proof.get("rank")!=grade or proof.get("chance_pct")!=e.chance_pct or proof.get("percent")!=e.damage_pct or e.get("source_id")!=who or e.get("source_appearance")!=e.get("source_body"):return {}
	var units={}
	for u in s.get("units",[]):units[str(u.id)]=u
	if not e.get("cells") is Array or e.cells!=Grid.path(units,target,who):return {}
	if e.cells.is_empty():
		var occupied=Grid.occupied(units)
		if not occupied.has(who) or not occupied.has(target) or Grid.distance(occupied[who],occupied[target])!=1:return {}
	for prior in events.slice(0,index):
		if prior.get("kind")=="trap_move" and prior.get("actor")==target and (prior.get("cancelled") or prior.get("cells")!=e.cells):return {}
		if prior.get("kind")=="cast" and prior.get("actor")==target:return {} # shot must precede the normal attack
		if prior.get("kind")=="defeat" and prior.get("target") in [who,target]:return {}
	var hit=-1;var evade=-1
	for j in range(index+1,events.size()):
		var q=events[j]
		if q.get("kind") in ["cast","initiative_strike"]:break
		if q.get("actor")!=who or q.get("target")!=target:continue
		if q.get("kind")=="damage" and q.get("skill")==ID:
			if hit>=0 or evade>=0 or Native.rank(q)!=grade or q.get("source_id")!=who or q.get("source_appearance")!=e.source_appearance or q.get("source_body")!=e.source_body or q.get("target_body")!=e.target_body or int(q.get("amount",-1))<0:return {}
			hit=j
		if q.get("kind")=="evade" and q.get("incoming_skill")==ID and int(q.get("amount",-1))==0:
			if hit>=0 or evade>=0 or Native.rank(q)!=grade or q.get("source_id")!=who or q.get("source_body")!=e.source_body or q.get("target_body")!=e.target_body:return {}
			evade=j
	return {"hit":hit,"evade":evade} if hit>=0 or evade>=0 else {}

static func own_bow(avatar)->bool:
	if not is_instance_valid(avatar) or str(avatar.unit_id) not in ["player_0001","player_0003"] or not str(avatar._anim_dir).ends_with("/500"):return false
	var weapons=avatar._parts.filter(func(x):return x.get("is_weapon",false))
	if weapons.size()!=1:return false
	var look=str(weapons[0].src).trim_prefix("c3/weapon/")
	return look.length()==6 and look.is_valid_int() and look.begins_with("500") and avatar.has_source_action(401)

static func own_bow_sound(stage,who:String)->bool:
	if not own_bow(stage.actors[who]):return false
	var look=str(stage.actors[who].unit_id).trim_prefix("player_")
	# Actual same class/sex/ordinary action source ActionSound.ini row.
	var sound=str(stage.source_cues.sound_rows.get(look+".500.0401",""))
	var refs=[]
	for ext in [".wav",".ogg"]:
		if not sound.is_empty() and stage.sk_fx.audio.inventory.has(sound+ext):refs.append(sound+ext)
	return refs.size()==1 and stage.sk_fx.audio.play(refs[0])
