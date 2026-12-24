extends SceneTree
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const M=preload("res://game/local_spirit_shop.gd")
const J=preload("res://game/pet_journal.gd")
const C=P.Crystal
var good=0
var bad=[]
func ck(v:bool,t:String)->bool:
	if v:good+=1
	else:bad.append(t);printerr("CRYSTAL_SHARED_COLD_FAIL ",t)
	return v
func done():
	print("CRYSTAL_SHARED_COLD ",JSON.stringify({"passed":good,"errors":bad,"disk_writes":0}))
	quit(0 if bad.is_empty() else 1)
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size()!=3 or not ck(FileAccess.get_sha256(a[1])==a[2],"exact previously paid source save"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(a[1])).profile
	var b=B.new();b.open(a[0]);var m=P.source(a[0],b,true)
	if not ck(m!=null and m.crystal_binding.length()==64 and not m.ledger(p).is_empty(),"real paid parcel is accepted by both shared and school ledger"):done();return
	var pets=p.pets.keys().filter(func(k):return p.pets[k].get("type_id")==C.SPEC)
	if not ck(pets.size()==1 and M.ledger(p).balance==6 and int(p.gold)==50216 and int(p.wins)==3,"exact one acquired ordinary donor with cold real balances"):done();return
	var k=pets[0];var pet=p.pets[k];var acq=pet.birth6.acquired
	var d=m.ledger(p)
	ck(d.opened.get(C.BOX,{}).get(C.EGG,0)==1 and d.started.get(C.EGG,0)==1 and not p.inventory.has(C.BOX) and not p.inventory.has(C.EGG),"used parcel and hatched one egg not double-held")
	ck(b.inspect(pet).ok and m.receipt_valid(p,{"id":k,"pet":pet,"fingerprint":acq.egg_binding}),"actual same born UID and source receipt remains valid")
	ck(C.witness(p,C.EGG,int(str(k).trim_prefix("hatched_")))==acq.ordinary_crystal_receipt and J.valid(p[J.KEY]),"independent birth journal and reviewed receipt intact")
	ck(FileAccess.get_sha256(a[1])==a[2],"original real archive unchanged")
	done()
