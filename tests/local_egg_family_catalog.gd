extends SceneTree
const E=preload("res://game/egg_codex_family.gd")
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const F=preload("res://game/family_incubator.gd")
var total=0;var fails=[]
func _initialize():call_deferred("run")
func ck(ok:bool,s:String)->bool:
	total+=1
	if not ok:fails.append(s);printerr("FAMILY_CATALOG_FAIL "+s)
	return ok
func finish():print("LOCAL_FAMILY_CATALOG ",JSON.stringify({"passed":total-fails.size(),"errors":fails}));quit(0 if fails.is_empty() else 1)
func write(p:String,v):
	var f=FileAccess.open(p,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	var src="";var original="";var seed=""
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--asset-root="):src=v.trim_prefix("--asset-root=")
		if v.begins_with("--codex="):original=v.trim_prefix("--codex=")
		if v.begins_with("--verified-slot="):seed=v.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-egg-codex-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and FileAccess.file_exists(original) and FileAccess.file_exists(seed),"private home and ordinary paid state required"):finish();return
	var file="user://catalog.json";var j=JSON.parse_string(FileAccess.get_file_as_string(original));var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var hash_=FileAccess.get_sha256(seed);var book_hash=FileAccess.get_sha256(original)
	write(file,j);var b=B.new()
	if not ck(b.open(src,file).ok,"5670 plus real imported local codex"):finish();return
	var m=P.source(src,b,true);var h=F.new();var reviewed=JSON.parse_string(FileAccess.get_file_as_string("res://rules/reviewed_dedicated_egg_links.json")).rows
	if not ck(h.open(m) and h.families.by_egg.values().filter(func(v):return v.origin!="source_gold_package").size()>=46 and reviewed.keys().all(func(e):return h.eligible_family(e)==reviewed[e].family) and h.families.by_egg.values().filter(func(v):return v.origin=="source_gold_package").size()==2 and h.families.catalog.valid,"old source proofs plus all 16 reviewed family proofs independently corroborated by actual 124-entry catalog"):finish();return
	var id="10100800";var c=E.new();var row=h.families.by_egg[id]
	ck(row.origin=="local_catalog" and row.family=="海洋系" and row.pid==20 and h.families.by_egg["10100300"].pid==41,"not ID/truncated-ID guesses: born red knife species and Bubu have separate catalog identities")
	ck(h.families.explanations["10100700"].contains("不一致") and not h.families.by_egg.has("10211900"),"agility conflict for magic lamp / real restricted purchase do not become verified")
	var q=h.quote(p,row.family,id,1,"held");ck(q.ok and q.total==0,"original paid held egg can use local category")
	var before=JSON.stringify(p);var malformed=j.duplicate(true);malformed.pets[0].pid=malformed.pets[1].pid;write(file,malformed)
	ck(not h.families.current(true) and not h.place(p,q).ok and JSON.stringify(p)==before,"even changes of equal-ish size cannot silently fulfill previously priced inventory on stale evidence")
	ck(not c.read(file),"duplicate official PID invalidates optional index")
	malformed=j.duplicate(true);malformed.conflict_count=1;write(file,malformed);ck(not c.read(file),"import conflicts cannot silently supply new category")
	var i=0;while j.pets[i].name!="红刀":i+=1
	var repeat=j.duplicate(true);repeat.pets[0].name="红刀";write(file,repeat);ck(c.read(file) and c.rows["红刀"].has("reason"),"two different PIDs with the same official name cannot bind")
	var unknown=j.duplicate(true);unknown.pets[i].initial.hp.min=null;write(file,unknown);ck(c.read(file) and c.rows["红刀"].has("reason"),"unknown initial field stays unknown, never zero")
	var local=j.duplicate(true);local.pets[i].sources.local={"row":42};write(file,local);ck(c.read(file) and c.rows["红刀"].has("reason"),"unreviewed local supplemental identity cannot override raw book")
	var shifted=j.duplicate(true);shifted.pets[i].category="人形系";write(file,shifted);h.open(m)
	ck(not h.families.by_egg.has(id) and h.families.explanations[id].contains("冲突"),"different official-vs-reviewed family needs review; no cross-family insertion")
	write(file,j);m=P.source(src,b,true);h.open(m);ck(h.families.current(true) and h.families.admission_reason(id)=="","restored real index rechecks")
	write(E.OVERRIDE,{"mode":"invalid"});ck(not h.quote(p,row.family,id,1,"held").ok,"bad local switch stops new egg action visibly")
	write(E.OVERRIDE,{"mode":"reviewed_only"});ck(h.quote(p,row.family,id,1,"held").ok,"terminal revalidated retained previous known family")
	# New local-only membership can be previewed without relaxing the documented optional policy.
	var sample=h.families.by_egg[id].duplicate(true);sample.also_reviewed=false;h.families.by_egg[id]=sample
	ck(not h.quote(p,row.family,id,1,"held").ok,"reviewed-only explicitly blocks new local-only category")
	write(E.OVERRIDE,{"mode":"local_and_reviewed"});ck(h.quote(p,row.family,id,1,"held").ok,"new local-only eligibility allowed when both sources match, not automatically bought")
	var t=h.place(p,h.quote(p,row.family,id,1,"held"));ck(t.ok and t.profile.inventory.get(id,0)==int(p.inventory[id])-1 and t.profile.gold==p.gold,"actual held red knife accepted exactly once in a candidate; no new fee")
	ck(FileAccess.get_sha256(original)==book_hash and FileAccess.get_sha256(seed)==hash_ and JSON.stringify(p)==before,"original purchased save/book unchanged")
	finish()
