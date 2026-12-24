extends RefCounted
## Read exact source model/action links. No guessed attack sounds or unproven effect aliases.
const DB=preload("res://runtime/content_db.gd")
const NAMES={"6101360":"绝命撕咬","100003":"御剑术"}
# Old trial uses its real separately committed HP segments. The formally
# learned sword has one real HP result and its own three native visual beats.
const SWORD="100003"
const Native=preload("res://fx/native_pet_presentation.gd")
const ActionAudio=preload("res://audio/source_action_sound.gd")
const RankProof=preload("res://game/martial_ranks.gd")
static func learned_sword(c:Dictionary)->bool:
	var grade=Native.rank(c)
	return c.get("kind")=="cast" and str(c.get("skill",""))==SWORD and c.get("learned_sword",false)==true and c.has("source_route") and c.has("rank") and grade>=1 and grade<=12

static func sword_single(events:Array,start:int,actions:Dictionary,chest:Callable,foot:Callable,actual_body:String)->Dictionary:
	if actual_body.is_empty() or start<0 or start>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var cast:Dictionary=events[start]
	if not learned_sword(cast):return {}
	if int(actions.get("bHasAtk",0))!=1 or int(actions.get("uAtkAction",0))!=618 or int(actions.get("uAtkDelay",0))!=1000 or int(actions.get("bHasHit",0))!=1 or int(actions.get("uHitCount",0))!=3 or int(actions.get("uHitInterval",0))!=800 or int(actions.get("bHasIntone",0))!=0 or int(actions.get("uTimeDelayBeforeStart",0))!=0:return {}
	var who=str(cast.get("actor",""));var target=str(cast.get("target",""))
	if who.is_empty() or target.is_empty() or target==who:return {}
	var receipt=-1;var defeated=false;var malformed=false
	for i in range(start+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if str(e.get("skill",""))!=SWORD or e.get("actor")!=who:continue
		if e.get("kind")=="damage":
			if e.get("target")!=target or e.get("learned_sword",false)!=true or not e.has("rank") or Native.rank(e)!=Native.rank(cast) or e.get("source_body")!=actual_body or receipt>=0 or int(e.get("amount",-1))<0:malformed=true;break
			receipt=i
		elif e.get("kind")=="defeat" and e.get("target")==target:defeated=true
	var pulses:Array=[]
	for i in 3:
		var contacts=[];var ground=Vector2.ZERO
		if not malformed and receipt>=0 and int(events[receipt].amount)>0 and (not defeated or i==0):
			var aim=chest.call(target);var feet=foot.call(target)
			if aim is Vector2 and feet is Vector2:contacts.append({"id":target,"pos":aim});ground=feet
		pulses.append({"contacts":contacts,"ground":ground})
	var timing={}
	if not malformed and receipt>=0:timing[receipt]=1.0 if defeated else 2.6
	return {"pulses":pulses,"effect_time":timing,"malformed":malformed,"source_single_result":not malformed and receipt>=0}

## Additional original bodies verified for the LOCAL replacement battles.
## Real native creature appearance, not a claim of original tribulation roster.
const BASIC_LOOKS=["0146","0400","0469","0480","0101","0404","0429","0443"]
var sound_rows={}
var effect_rows={}
var action_audio=ActionAudio.new()
static func _digits(s:String,width:int)->bool:
	if s.length()!=width:return false
	for c in s.to_ascii_buffer():
		if c<48 or c>57:return false
	return true
static func _read(db,leaf:String)->String:
	var p=db._safe_file(["ini",leaf])
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()>2097152:return ""
	return f.get_buffer(f.get_length()).get_string_from_ascii()
static func rows(txt:String,effect:bool)->Dictionary:
	if not effect:return ActionAudio.parse_actions(txt).rows
	var d={};var seen={}
	var re=RegEx.new()
	re.compile("^[A-Za-z0-9_-]{1,96}$" if effect else "^sound/[A-Za-z0-9_-]{1,96}$")
	var widths=[4,4,3,3] if effect else [4,3,4]
	for line in txt.split("\n",false):
		var v=line.strip_edges().split("=",true)
		if v.size()!=2:continue
		var k=v[0].split(".")
		if k.size()!=widths.size():continue
		var valid=true
		for i in k.size():
			if not _digits(k[i],widths[i]):valid=false
		if not valid:continue
		# Duplicate exact keys are unusable even if one value is malformed.
		if seen.has(v[0]):d.erase(v[0]);continue
		seen[v[0]]=true
		if re.search(v[1])!=null:d[v[0]]=v[1].to_lower()
	return d
func setup(source:String)->void:
	var db=DB.new();db.root_path=source
	action_audio.setup(source);sound_rows=action_audio.actions
	effect_rows=rows(_read(db,"Action3DEffect.ini"),true)
static func identity(avatar)->Dictionary:
	var id=str(avatar.unit_id)
	var look="";var weapon="999"
	if id.begins_with("monster_"):
		var suffix=id.trim_prefix("monster_")
		if suffix.length()>4 or not _digits(suffix,suffix.length()) or int(suffix)<=0:return {}
		look="%04d"%int(suffix)
	elif id in ["player_0001","player_0003"]:
		look=id.trim_prefix("player_");weapon="000";var count=0
		for part in avatar._parts:
			if not part.get("is_weapon",false):continue
			# Read the actual bound weapon model, never the skill's class/name.
			var original=str(part.src)
			var model=original.trim_prefix("c3/weapon/")
			if not original.begins_with("c3/weapon/") or not _digits(model,6) or count>0:return {}
			weapon=model.left(3);count+=1
		if count==1 and not str(avatar._anim_dir).ends_with("/"+weapon):return {}
	else:return {}
	return {"look":look,"weapon":weapon}
func action_key(avatar,code:int)->String:
	var own=identity(avatar)
	if own.is_empty() or code not in [401,320,330]:return ""
	var exact="%s.%s.%04d"%[own.look,own.weapon,code]
	if sound_rows.has(exact) or action_audio.bad_actions.has(exact):return exact
	# Actual player body hit/KO rows in 5670 are 0001/0003.999.0320/0330.
	# No weapon wildcard is borrowed for attacks or arbitrary skill actions.
	if code in [320,330] and own.look in ["0001","0003"]:return "%s.999.%04d"%[own.look,code]
	return exact
func basic_link(avatar)->Dictionary:
	var own=identity(avatar)
	if own.is_empty():return {}
	var s=sound_rows.get(action_key(avatar,401),"")
	var e=effect_rows.get(own.look+".0401.000.999","") if own.look in BASIC_LOOKS else ""
	return {"sound_stem":s,"group":e,"look":own.look,"weapon":own.weapon}
func play_native_action(stage,who:String,code:int)->Dictionary:
	if not stage.loaded.get(who,false) or not stage.actors.has(who):return {"played":false,"state":"no_pose"}
	var av=stage.actors[who];var expected={401:"attack",320:"hit",330:"ko"}.get(code,"")
	if expected=="" or not av.action in [expected,"source:"+str(code)] or av._active.is_empty():return {"played":false,"state":"no_pose"}
	var folder=str(av._anim_dir);var wanted=folder+"/%03d.c3"%code
	var id=str(av.unit_id)
	var own_dir=folder=="c3/monster/"+id.trim_prefix("monster_") if id.begins_with("monster_") else folder.begins_with("c3/"+id.trim_prefix("player_")+"/") and folder.count("/")==2
	if not own_dir or str(av._active.get("src",""))!=wanted or int(av._active.get("frames",0))<1:return {"played":false,"state":"no_pose"}
	if code in [320,330] and not action_audio.settings.get("body_reactions",false):return {"played":false,"state":"disabled"}
	var key=action_key(av,code)
	if key=="":return {"played":false,"state":"unmapped"}
	return action_audio.request(key,stage.sk_fx.audio,who)
static func allow_body_hit(events:Array,index:int,lookup:Callable)->bool:
	if index<0 or index>=events.size():return false
	var e=events[index]
	if e.get("kind")!="damage" or int(e.get("amount",0))<=0 or str(e.get("actor",""))=="" or e.get("actor")==e.get("target") or str(e.get("phase","")) not in ["","initial","current_hp_cut"]:return false
	var id=str(e.get("skill",""))
	if id=="attack":return true
	# For a spell, the actual cast must carry this exact original grade route.
	# An existing hit sound is authoritative even when its own file is absent.
	for i in range(index-1,-1,-1):
		var c=events[i]
		if c.get("kind")!="cast":continue
		if c.get("skill")!=id or c.get("actor")!=e.get("actor") or not c.get("source_route") is Dictionary or not c.has("rank") or not lookup.is_valid():return false
		var rank=Native.rank(c)
		if rank<1 or rank>99 or (e.has("rank") and Native.rank(e)!=rank):return false
		var route=lookup.call(id,rank)
		if not route is Dictionary or not RankProof.exact_route(c.source_route,route):return false
		var actions:Dictionary=route.get("actions",{});var sounds:Dictionary=route.get("sounds",{})
		return int(actions.get("bHasHit",0))==1 and int(actions.get("uHitAction",0))==320 and str(sounds.get("hit","")).is_empty()
	return false
func play_basic(stage,who:String)->Array:
	if not stage.loaded.get(who,false):return ["缺自身普攻动作"]
	var avatar=stage.actors[who]
	if avatar.action!="attack":return ["缺自身普攻动作401"]
	var link:=basic_link(avatar)
	var note=[]
	var fx=stage.sk_fx
	if not link.get("sound_stem","").is_empty():
		var receipt=play_native_action(stage,who,401)
		if receipt.get("state","")=="disabled":note.append("原动作音关闭")
		elif not receipt.get("played",false):note.append("原普攻音变体不足" if receipt.get("state","")=="partial" else "缺原普攻音")
		elif receipt.state=="partial":note.append("原普攻音变体%d/%d"%[receipt.readable_count,receipt.declared_count])
		# MagicType issued_sounds remains its own count. ActionAudio has
		# independent exact source receipts for body-only sound.
	else:note.append("未核原普攻音")
	if not link.get("group","").is_empty():
		var ref={"name":link.group,"field":"Action3DEffect.401","phase":"attack","anchor":"caster"}
		if not fx._push_layer("basic:"+link.look,ref,stage._chest(who)):note.append("缺原普攻光效")
		else:
			var missing=fx.groups.get(link.group,{}).get("missing",[]).size()
			if missing>0:note.append("原普攻光效缺%d层"%missing)
	elif link.get("look","") in BASIC_LOOKS:note.append("未核原普攻光效")
	return note
