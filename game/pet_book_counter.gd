extends RefCounted
## Paid counter and exact innate 610003501 share one reaction and one individual ledger.
const R=preload("res://game/role_creation.gd")
const Local=preload("res://runtime/local_path.gd")
const Legacy=preload("res://game/school_counter.gd")
const Trait=preload("res://game/native_pet_traits.gd")
const Star=preload("res://game/local_star_assessment.gd")
const ID="6100035"
const SKU="2000041"
const FLAG="pet_second_counter"
const NODES={"200300":"21540","401100":"24220","412100":"24420"}
const BASE="res://rules/pet_book_counter.json"
const OVER="user://pet_book_counter.local.json"
static func config(d,o)->Dictionary:
	if not d is Dictionary or d.size()!=5 or d.get("schema")!="kx.pet-counter/1" or not o is Dictionary:return {}
	var r=d.duplicate();r.erase("schema")
	for k in o:
		if not r.has(k):return {}
		r[k]=o[k]
	return r if r.enabled is bool and r.melee_only is bool and r.window in ["round","battle"] and R._exact_int(r.damage_pct,1,200) else {}
static func settings()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));var o={};var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		o=JSON.parse_string(f.get_as_text())
	return config(d,o)
static func same(u:Dictionary,pet:Dictionary)->bool:
	var uid=pet.get("birth6",{}).get("uid","")
	return uid is String and not uid.is_empty() and u.get("birth_source_uid")==uid and pet.get("deployed")==true and u.get("source_type")==pet.get("type_id") and u.get("side")=="ally" and u.get("id") in ["pet1","pet2"] and u.get("source_pet_id","")!=""
static func attach(u:Dictionary,pet:Dictionary,record:Dictionary,book:String="",native_id:String=""):
	if not same(u,pet) or (book=="" and native_id=="") or record.get("skill")!=ID or record.get("attr")!="second_counter" or record.get("percent")!=20:return
	var c=settings();if not c.get("enabled",false):return
	var f=u.get(FLAG,{});var uid=u.birth_source_uid
	if not f.is_empty() and (f.get("uid")!=uid or f.get("source_pet_id")!=u.source_pet_id):return
	if f.is_empty():f={"uid":uid,"source_pet_id":u.source_pet_id,"skill":ID,"book_proof":"","trait":"","policy":c}
	if book!="":
		if book.length()!=64 or not book.is_valid_hex_number() or pet.get("local_learned_books_v1",{}).get(SKU)!=book:return
		f.book_proof=book
	if native_id!="":
		if NODES.get(pet.type_id)!=native_id:return
		f["trait"]=native_id
	u[FLAG]=f
## Load only the three source families with known unupgraded links. Both tables must agree.
static func innate(root:String,species:String,star:int)->String:
	if species not in NODES or star<0 or star>150:return ""
	var t=Trait.new();t.c.root_path=root;t.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var b=t.blob("ini/EudemonCharacter.ini");var exp_=t.blob("ini/EudemonCharacterExplain.ini")
	if b.is_empty() or exp_.is_empty():return ""
	var row=t.sections(exp_,{NODES[species]:true}).get(NODES[species],{});var amount=str(row.get("SkillAmount","")).to_int()
	if amount<=0 or amount>40:return ""
	var ids=[]
	for i in range(1,amount+1):ids.append(str(row.get("Skill"+str(i),"")))
	if ids.count(ID+"01")!=1:return ""
	var selected=-1;var result=false;var seen={};var active=false;var sections=0
	for l in b.get_string_from_ascii().split("\n",false):
		var s=l.strip_edges()
		if s.begins_with("["):
			active=s=="[Character]";sections+=int(active);continue
		if not active or not (s.begins_with(species+" ") or s.begins_with(species+"\t")):continue
		var a=s.replace("\t"," ").split(" ",false)
		if a.size()!=26 or a[0]!=species or not a[1].is_valid_int():return ""
		var n=int(a[1]);if n<0 or n>150 or seen.has(n):return ""
		seen[n]=true
		if n<=star and n>selected:selected=n;result=Array(a.slice(2,22)).count(NODES[species])==1
	return NODES[species] if sections==1 and selected>=0 and result else ""
static func leave(sim,u:Dictionary)->void:
	var f=u.get(FLAG,{})
	if not f is Dictionary or f.get("uid","")=="" or f.get("uid")!=u.get("birth_source_uid"):return
	var s=sim.pet_counter_record.get(f.uid,{})
	# Break a half-finished sequence. An already drawn opportunity, even a miss, is never restored.
	if s.get("contacts",-1)==1:s.contacts=0
static func alive_uncontrolled(v:Dictionary)->bool:
	if int(v.get("hp",0))<=0:return false
	for k in ["sleep","bind","shura_sleep","pet_stun"]:
		if int(v.get(k,0))>0:return false
	if not v.get("trap_frozen",{}).is_empty():return false
	return Legacy.Seal.family_id(v,"stone")=="" and Legacy.Seal.family_id(v,"confusion")==""
## True means this particular real hit was already answered/blocked by the learned/trait reaction.
## Returning false leaves the historical 900003 rule entirely intact.
static func after_basic(sim,e:Array,u:Dictionary,v:Dictionary,first:int)->bool:
	var f=v.get(FLAG,{});var cfg=f.get("policy",{}) if f is Dictionary else {}
	if not cfg.get("enabled",false) or f.get("skill")!=ID or (f.get("book_proof","")=="" and f.get("trait","")==""):return false
	if not v.get("birth_source_uid") is String or f.get("uid")!=v.birth_source_uid or f.get("source_pet_id")!=v.get("source_pet_id") or v.get("id") not in ["pet1","pet2"] or v.get("side")!="ally" or u.get("side")!="enemy" or sim.actor!=u.get("id") or not is_same(sim.units.get(v.id),v) or not is_same(sim.units.get(u.id),u):return false
	if not alive_uncontrolled(v) or int(u.get("hp",0))<=0 or (cfg.melee_only and u.get(Legacy.MELEE)!=true) or first<0 or first>=e.size():return false
	var primary=false
	for x in e.slice(first):
		if x.get("kind")=="pet_counter_contact" and x.get("uid")==f.uid:return x.get("intercepted",false)
		if x.get("kind") in ["defeat","revive"] and x.get("target") in [v.id,u.id]:return false
		if x.get("kind")=="damage" and x.get("actor")==u.id and x.get("target")==v.id and x.get("skill")=="attack" and x.get("amount",0)>0:primary=true
	if not primary:return false
	var interval=int(sim.round_no) if cfg.window=="round" else 0
	var state=sim.pet_counter_record.get(f.uid,{})
	if state.get("window",-1)!=interval:state={"window":interval,"contacts":0,"done":false}
	state.contacts+=1;sim.pet_counter_record[f.uid]=state
	sim._ev(e,"pet_counter_contact",v.id,u.id,ID,0);var event:Dictionary=e[-1]
	event.merge({"uid":f.uid,"source_pet_id":f.source_pet_id,"trait":f["trait"],"learning_coupon":f.book_proof,"round":sim.round_no,"contact":state.contacts,"original_chance":20,"intercepted":false,"draw":0,"triggered":false,"window":cfg.window})
	if state.contacts!=2 or state.done:return false
	var blocked=Legacy.immune(u)
	if blocked!="":
		event.intercepted=true;event.immune=blocked;sim._ev(e,"counter_immune",u.id,v.id,blocked,0);e[-1].counter_skill=ID;return true
	var roll=sim.rng.randi_range(1,100);event.draw=roll
	if roll>20:return false
	state.done=true;event.intercepted=true;event.triggered=true
	var first_extra=e.size();var expected=maxi(1,roundi(sim._damage(v,u,1.)*.01*int(cfg.damage_pct)))
	sim._ev(e,"counter_attack",v.id,u.id,ID,0);e[-1].merge({"uid":f.uid,"source_body":v.get("source_appearance",""),"target_body":u.get("source_appearance",""),"round":sim.round_no,"local_damage_pct":int(cfg.damage_pct)})
	sim._apply(e,v,u,ID,expected) # Do not enter act(), do not award another turn or recursively advance contacts.
	for i in range(first_extra,e.size()):
		if e[i].get("kind")=="damage" and e[i].get("skill")==ID:e[i].phase="pet_book_counter";e[i].source_pet_uid=f.uid
	return true
