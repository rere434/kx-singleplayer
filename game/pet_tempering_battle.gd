extends RefCounted
## Battle simulation reads an already checked source context and save-only
## consumable ledgers. No new asset loading or random material consumption.
const R=preload("res://game/pet_tempering_receipts.gd")
const Stone=preload("res://game/pet_stone_ledger.gd")
const Hub=preload("res://game/pet_paradise.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
const SecretKey="local_pet_expedition_v1"
const ForgeKey="local_pet_forging_v1"
static func plan(p:Dictionary,context:Dictionary,enabled:bool,source:String)->Dictionary:
	if not enabled or context.is_empty() or not p.has(R.KEY) or Role.opening_mode(p)!="adventure" or R.context(source)!=context:return {}
	var owner=Rest.owner(p);var a=R.state(p,owner)
	if a.is_empty():return {}
	var money=p.get(SecretKey);var forge=p.get(ForgeKey);var stones=p.get(Stone.KEY)
	if not money is Dictionary or money.get("owner")!=owner or not forge is Dictionary or forge.get("owner")!=owner or not forge.get("receipts") is Array or not stones is Dictionary or Stone.validate(p,money,owner).is_empty():return {}
	# Cold battle validates the originating stone rewards, forge costs and gear
	# outcomes, rather than granting from a receipt shape alone. Reuse the
	# established source cache, with its native source-fresh checks.
	var h=Hub.shared(source)
	if h==null or not h.stone_ready() or not h.forging_ready() or h.stone_source.signature!=stones.get("source") or h.forge_source.signature!=forge.get("source"):return {}
	var st=h.stone_source.ledger(p);var fg=h.forge_source.ledger(p)
	if st.is_empty() or fg.is_empty() or st.money!=fg.money:return {}
	var held={}
	for s in forge.receipts:
		if not s is Dictionary or not R.hash_ok(s.get("uid")) or held.has(s.uid):return {}
		held[s.uid]=s
	# Every source-validated material sink must still point at the exact
	# historical picked original gear and original stone account, never a
	# borrowed preview or residual number from a different owner.
	for id in a.gear:
		var r=a.gear[id];var old=held.get(id,{})
		if old.get("picked")!=true or old.get("item")!=r.gear_item or forge.get("source")!=r.forge_source or stones.get("source")!=r.stone_source:return {}
	var out={}
	for uid in a.pets:
		var r=a.pets[uid];var source_row=context.rows.get(r.type,{})
		if r.context!=context.signature or source_row.get("proof")!=r.species_proof or not source_row.get("eligible",false):continue
		out[uid]=r
	return out
static func bonus(n:int,bp:int,tier:int)->int:
	@warning_ignore("integer_division")
	return n*bp*tier/10000
static func apply_entry(u:Dictionary,p:Dictionary,key:String,active:Dictionary,births,plans:Dictionary)->bool:
	if plans.is_empty() or births==null or u.has("local_tempering") or u.get("id") not in ["pet1","pet2"] or u.get("side")!="ally" or u.get("source_pet_id")!=key or not active.get("deployed",false) or not p.get("pets",{}).has(key):return false
	var own=p.pets[key];var b=births.inspect(own)
	if not b.get("ok",false) or not plans.has(b.uid) or Custody.conflict(p,key,b.uid,"roster",key)!="" or active.get("birth6",{}).get("uid")!=b.uid or not own.get("deployed",false) or u.get("source_type")!=own.type_id or str(u.get("source_appearance",""))=="" or u.source_appearance!=own.get("avatar",u.source_appearance):return false
	var r=plans[b.uid]
	if r.pet_fp!=b.rule_fingerprint or r.type!=own.type_id:return false
	var q=R.norm(r.policy);if q.is_empty():return false
	var tier=int(r.tier);var gains={}
	for k in ["hp","atk","def","spd"]:
		var base_key="max_hp" if k=="hp" else k
		var amount=bonus(int(u[base_key]),int(q[k+"_bp"]),tier);gains[k]=amount
		u[base_key]=int(u[base_key])+amount
		if k=="hp":u.hp=int(u.hp)+amount
	u.local_tempering={"tier":tier,"uid":b.uid,"gains":gains,"caption":"本机灵纹（非原飞升）"}
	return true
