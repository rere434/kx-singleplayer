extends RefCounted
## Source-scoped links for the three EXISTING local capture destinations, not eligibility for wild battle.
const Codec=preload("res://runtime/content_db.gd")
const R=preload("res://game/role_creation.gd")
const KNOW={"training":{"200110":["10022","101"]},"contract":{"100110":["10033","400"],"401800":["10007","480"]}}
var ledger
var verified={};var root_path=""
func setup(path:String,births)->bool:
	ledger=births;verified={};root_path=path
	if ledger==null or path!=ledger.root_path or ledger.version!="5670" or ledger.rows.is_empty():return false
	var db=Codec.new();db.root_path=path;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var raw=R._read(db,"ini/monstertype.ini",4*1024*1024)
	var records={};var wanted={}
	for group in KNOW.values():
		for pair in group.values():wanted[pair[0]]=true
	for l in db._decode(raw,false).split("\n",false):
		var f=l.strip_edges().split(" ",false)
		if f.size()<3 or not wanted.has(f[0]):continue
		records[f[0]]=[] if records.has(f[0]) else [f[1],f[2]]
	var types={}
	for l in R._read(db,"ini/EudemonType.ini",4*1024*1024).get_string_from_ascii().split("\n",false):
		var f=l.strip_edges().split("\t",true)
		if f.size()<81:continue
		var k=f[0]
		if not KNOW.training.has(k) and not KNOW.contract.has(k):continue
		types[k]=[] if types.has(k) else [f[79],f[80]]
	for kind in KNOW:
		for id in KNOW[kind]:
			var t=ledger.rows.get(id);var v=KNOW[kind][id];var mob=records.get(v[0],[])
			if t==null or mob.size()!=2 or mob[1]!=id or mob[0]!=t.name or types.get(id)!=[v[1],v[1]]:continue
			verified[id]={"kind":kind,"monster_id":v[0],"avatar":"monster_"+v[1],"name":t.name}
	return not verified.is_empty()
func issue(p:Dictionary,pet:Dictionary,key:String,kind:String,receipt:String)->bool:
	# Acquisition only. Never call when opening a cage, viewing a pet or migrating saved files.
	if ledger==null or root_path!=ledger.root_path or p.get("pet_individual_schema")!=ledger.SCHEMA:return false
	var a=verified.get(pet.get("type_id"))
	if not a is Dictionary or a.avatar!=pet.get("avatar") or a.name!=pet.get("name") or receipt.is_empty():return false
	var forest=kind=="bamboo_field_contract" and a.kind=="training" and a.monster_id=="10022" and pet.get("type_id")=="200110" and receipt=="kx-field:202:10022:v1"
	var f=receipt.split(":",true)
	var ordinary=kind=="ordinary_local" and f.size()==5 and f[0]=="ordinary" and not f[2].is_empty() and f[3] in ["enemy1","enemy2"] and f[4]==pet.type_id and pet.get("origin")=="ordinary_local" and ((f[1]=="southgate" and f[4] in ["100110","401800"]) or (f[1]=="hou-pk01" and f[4]=="200110"))
	if a.kind!=kind and not forest and not ordinary:return false
	if pet.has("birth6"):return ledger.inspect(pet).ok # no edits, including when the existing record is bad
	# Formal accounts already carry a durable per-character identity. No account, no invented link.
	var role=R.get_role(p)
	if role.is_empty():return false
	var owner=[str(role.name),int(role.school_id),int(role.leader)]
	var seed_text=JSON.stringify([owner,receipt,key,kind,pet.type_id]);var digest=seed_text.sha256_text()
	var rng=RandomNumberGenerator.new();rng.seed=digest.left(15).hex_to_int()
	if not ledger.assign_new(pet,key,rng,"caught-"+digest):return false
	pet.birth6["acquired"]={"route":kind,"monster_id":a.monster_id,"type_id":pet.type_id,"avatar":a.avatar,"receipt":receipt}
	return true
## Narrow second acquisition route, not a generic wild-eligibility expansion.
func issue_school(p:Dictionary,pet:Dictionary,key:String,model,offer:Dictionary)->bool:
	var Park=load("res://game/school_park_state.gd")
	if Park==null or model==null or ledger==null or root_path!=ledger.root_path or root_path!=model.root or p.get("pet_individual_schema")!=ledger.SCHEMA or ledger.version!="5670" or pet.has("birth6"):return false
	var d=Park.state(p)
	if d.is_empty() or int(d.school)!=model.active or not Park.active(p) or d.visit.battle.is_empty() or not d.visit.battle.native or d.visit.battle.finished!="" or d.visit.battle.caught!="" or offer.get("ticket")!=d.visit.battle.ticket or offer.get("receipt")!=Park.capture_receipt(d.visit,int(d.school)) or not model.current(d.visit.domain) or not model.media_current() or d.visit.ground!=model.visit_stamp() or d.visit.media!=model.media.binding:return false
	var RPark=Park.R;var q=RPark.PARK[int(d.school)]
	if pet!=RPark.local_pet(int(d.school),d.visit.policy) or ledger.rows.get(q[4],{}).get("name")!=q[5] or not key.begins_with("captured_"):return false
	var uid=Park.expected_uid(d.owner,offer.receipt,key,q[4]);var rng=RandomNumberGenerator.new();rng.seed=uid.substr(7,15).hex_to_int()
	if not ledger.assign_new(pet,key,rng,uid):return false
	pet.birth6["acquired"]={"route":"local_school_park","monster_id":q[7],"type_id":q[4],"avatar":pet.avatar,"receipt":offer.receipt}
	return Park.pet_shape(pet,key,int(d.school))
func describe(pet:Dictionary)->String:
	if pet.is_empty() or ledger==null:return ""
	var b=ledger.inspect(pet)
	if not b.ok:return "无可核验的个体出生记录｜不按外观或现有面板补抽。"
	var rec:Dictionary=pet.birth6;var who=rec.get("acquired",{})
	var words=[]
	for k in ledger.Keys:words.append(ledger.Titles[k]+str(int(rec.born[k]))+"→"+str(b["values"][k]) if int(rec.born[k])!=int(b["values"][k]) else ledger.Titles[k]+str(int(rec.born[k])))
	var info="购蛋时独立登记" if who is Dictionary and who.get("route")=="local_egg_hatch" else ("入笼时独立登记" if who is Dictionary and not who.is_empty() else "本机出生记录")
	return info+"（出生→当前）\n"+"  ".join(words)+"\n物种 "+str(pet.type_id)+" · "+b.authority
