extends RefCounted
## Read exact source model/action links. No guessed attack sounds or unproven effect aliases.
const DB=preload("res://runtime/content_db.gd")
const NAMES={"6101360":"绝命撕咬","100003":"御剑术"}
# Old trial uses its real separately committed HP segments. The formally
# learned sword has one real HP result and its own three native visual beats.
const SWORD="100003"
const Native=preload("res://fx/native_pet_presentation.gd")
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
static func _digits(s:String,width:int)->bool:
	if s.length()!=width:return false
	for c in s.to_ascii_buffer():
		if c<48 or c>57:return false
	return true
static func _read(db,leaf:String)->String:
	var p=db._safe_file(["ini",leaf])
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()>2097152:return ""
	return f.get_as_text()
static func rows(txt:String,effect:bool)->Dictionary:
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
	sound_rows=rows(_read(db,"ActionSound.ini"),false)
	effect_rows=rows(_read(db,"Action3DEffect.ini"),true)
func basic_link(avatar)->Dictionary:
	var id=str(avatar.unit_id)
	var look="";var weapon="999"
	if id.begins_with("monster_"):
		var suffix=id.trim_prefix("monster_")
		if suffix.length()>4 or not _digits(suffix,suffix.length()) or int(suffix)<=0:return {}
		look="%04d"%int(suffix)
	elif id in ["player_0001","player_0003"]:
		look=id.trim_prefix("player_");weapon="000"
		for part in avatar._parts:
			if not part.get("is_weapon",false):continue
			# Only known sword models, as actually resolved by Avatar's binding.
			var model=str(part.src).trim_prefix("c3/weapon/")
			if not _digits(model,6) or not model.begins_with("420"):return {}
			weapon="420"
	else:return {}
	var s=sound_rows.get(look+"."+weapon+".0401","")
	var e=effect_rows.get(look+".0401.000.999","") if look in BASIC_LOOKS else ""
	return {"sound_stem":s,"group":e,"look":look,"weapon":weapon}
func play_basic(stage,who:String)->Array:
	if not stage.loaded.get(who,false):return ["缺自身普攻动作"]
	var avatar=stage.actors[who]
	if avatar.action!="attack":return ["缺自身普攻动作401"]
	var link:=basic_link(avatar)
	var note=[]
	var fx=stage.sk_fx
	if not link.get("sound_stem","").is_empty():
		var candidates=[]
		for ext in [".wav",".ogg"]:
			var k=str(link.sound_stem)+ext
			if fx.audio.inventory.has(k):candidates.append(k)
		if candidates.size()==1 and fx.audio.play(candidates[0]):
			# Existing diagnostics issued_sounds counts MagicType sounds; basic has its own actual receipt.
			pass
		else:note.append("缺原普攻音")
	else:note.append("未核原普攻音")
	if not link.get("group","").is_empty():
		var ref={"name":link.group,"field":"Action3DEffect.401","phase":"attack","anchor":"caster"}
		if not fx._push_layer("basic:"+link.look,ref,stage._chest(who)):note.append("缺原普攻光效")
		else:
			var missing=fx.groups.get(link.group,{}).get("missing",[]).size()
			if missing>0:note.append("原普攻光效缺%d层"%missing)
	elif link.get("look","") in BASIC_LOOKS:note.append("未核原普攻光效")
	return note
