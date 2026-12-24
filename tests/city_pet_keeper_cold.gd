extends SceneTree
const Keeper=preload("res://game/city_pet_keeper.gd")
const Ledger=preload("res://game/pet_birth_stats.gd")
const Family=preload("res://game/family_incubator.gd")
const House=preload("res://game/local_home.gd")
const Journal=preload("res://game/pet_journal.gd")
var passed=0;var errors=[]
func ck(x:bool,m:String):
	if x:passed+=1
	else:errors.append(m)
func _initialize():
	var a={};for x in OS.get_cmdline_user_args():
		if x.begins_with("--") and x.contains("="):a[x.get_slice("=",0)]=x.substr(x.find("=")+1)
	for k in ["--slot","--before","--asset-root"]:
		if not a.has(k):printerr("Need --slot, --before, --asset-root");quit(2);return
	if not FileAccess.file_exists(a["--slot"]) or not FileAccess.file_exists(a["--before"]):quit(2);return
	var before_hash=FileAccess.get_sha256(a["--before"]);var after_hash=FileAccess.get_sha256(a["--slot"]);var src=JSON.parse_string(FileAccess.get_file_as_string(a["--before"])).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(a["--slot"])).profile
	var d=Keeper.storage(p);var b=Ledger.new();b.open(a["--asset-root"])
	ck(d.ok and d.pets.keys().size()==2,"public ledger 2 individuals")
	for k in ["hatched_11","hatched_12"]:
		var stored=d.get("pets",{}).get(k,{})
		ck(stored==src.pets[k] and not p.pets.has(k),"entire original record "+k)
		ck(b.inspect(stored).ok and not Journal.proof(stored).is_empty(),"same birth signature and acq "+k)
	var a10=src.pets.hatched_10;ck(p.pets.hatched_10==a10 and not d.get("pets",{}).has("hatched_10"),"original withdrawn pet once")
	ck(p.pets.size()==24 and p[House.KEY]==src[House.KEY] and p.local_pet_offices==src.local_pet_offices,"private house, chef and carry count")
	ck(p.local_spirit_shop==src.local_spirit_shop and p.gold==src.gold,"no currency charged or granted")
	for i in [4,5]:
		var k="海洋系:"+str(i);var egg=src[Family.KEY].slots[k]
		ck(not p[Family.KEY].slots.has(k) and p.pets[egg.id].birth6.uid==egg.pet.birth6.uid,"previously paid egg claimed once "+k)
	ck(FileAccess.get_sha256(a["--before"])==before_hash and FileAccess.get_sha256(a["--slot"])==after_hash,"independent process only read saves")
	print("CITY_KEEPER_COLD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
