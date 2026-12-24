extends SceneTree
const Facts=preload("res://world/shop_proof.gd")
const W=preload("res://world/kx_world.gd")
const H=preload("res://world/merchant_host.gd")
const State=preload("res://game/addition_state.gd")
const Disk=preload("res://app/persistence.gd")
const SLOT="user://slot-01.json"
var revision:=""
var save_attempts:=0
const Pair=preload("res://game/paired_reserve.gd")
var w=W.new()
var h=H.new()
var p={}
var visits=[];var failures=[];var checks=0;var paid=0
var rejected=false
func ck(a,msg):
	checks+=1
	if not a:failures.append(msg);printerr("MENDER_FAIL ",msg)
	return a
func save(candidate:Dictionary):
	save_attempts+=1
	if rejected:return {"ok":false,"message":"隔离测试：拒绝写档"}
	var r=Disk.write_json_if_sha(SLOT,Disk.pack_slot(candidate,w.save_state(),"5670"),revision)
	if r.ok:revision=r.sha256;paid+=1
	return r
func done():
	if is_instance_valid(w):w.free()
	if is_instance_valid(h):h.free()
	print("NATIVE_MENDER ",JSON.stringify({"checks":checks,"errors":failures,"wages_paid":paid,"final_silver":int(p.get("gold",0)),"synthetic_terrain":true}));quit(0 if failures.is_empty() else 1)
func walk():
	for step in 150:w._process(.12)
func select(pg,id):
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=int(i/40);pg.refresh();pg.cells[i%40].pressed.emit();return pg.chosen==id
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();var root_=a[0];var orig=a[1];var seed=Disk.read_json(a[2]);var first=Disk.write_first_slot(SLOT,seed.value)
	if not ck(first.ok,"isolated earned slot initialized, original not modified"):done();return
	revision=first.sha256;p=Disk.unpack_slot(seed.value).profile
	var real=Facts.new();real.load_facts(orig);var row=real.records.get("10800",{})
	if not ck(row.get("nickname")=="补天仙" and row.get("cell")==[225,262] and row.get("domain")=="1000" and row.get("kind")=="mender" and row.get("quest")=="6741" and row.get("other_source_quest")=="6718" and real.current(true,"mender"),"true original four-source mender binding"):done();return
	var table=Facts.new();table.load_facts(root_);var m=table.records.get("10800",{})
	if not ck(table.records.size()==6 and m.get("cell")==[6,2] and not m.has("shop") and table.current(true,"mender"),"the specialist is not a sixth merchandise seller"):done();return
	root.add_child(w);w.set_avatar_enabled(false);w.size=Vector2(1150,710);await process_frame
	if not ck(w.setup(root_,"fifth") and w.state().external,"explicit private test terrain, no original city assumed"):done();return
	w.add_child(h);h.setup(w,p,root_,save);w.source_quest_requested.connect(func(d,i,c):visits.append([d,i,c]))
	if not ck(w.navigate_source_quest("1000","10800",Vector2i(6,2)),"verified site reachable"):done();return
	walk()
	if not ck(w.request_source_quest() and h.blocked() and h.current.kind=="mender" and h.shop.text=="请求特修" and paid==0,"F opens original task or separate specialist, no payment"):done();return
	h.chat.pressed.emit()
	if not ck(visits==[["1000","10800",Vector2i(6,2)]] and paid==0,"original task dialogue not replaced by a payment"):done();return
	if not ck(h.offer() and h.current.id=="10800","return to same verified specialist"):done();return
	h.shop.pressed.emit();var pg=h.page;var scene=w.save_state()
	if not ck(is_instance_valid(pg) and pg.special_site and not pg.ordinary_shop and pg.counter_name=="补天仙" and pg.special_button.visible and not pg.ore_button.visible and not pg.normal_button.visible,"true specialist shows only special repair, not normal repair or stock"):done();return
	var saved=pg.persist_profile;var id="150030";var wrist="121071";var m0=State.record(p,id).duplicate(true);m0.wear=0
	if not ck(p.gold==9114 and p.wins==34 and State.record(p,id).uid==14 and State.record(p,id).wear==550 and Pair.inspect(p).pieces["12"].wear==650 and not p.inventory.has(State.GOLD_ORE),"actual broken earned pieces, no minerals granted"):done();return
	pg.request("normal");pg.request("buy")
	if not ck(pg.token==0 and not pg.confirm.visible and paid==0,"hidden alternate operations cannot even open a quote"):done();return
	if not ck(select(pg,wrist) and pg.special_button.disabled and pg.system.preview(p,"special",wrist).code=="ore" and select(pg,id) and not pg.special_button.disabled,"true grade-one without gold ore refuses, grade-zero is eligible"):done();return
	pg.special_button.pressed.emit()
	if not ck(pg.confirm.visible and pg.system.pending.quote.ore_count==0 and pg.system.pending.quote.cost==20 and p.gold==9114,"correct original quality plus local fee, no debit at quote"):done();return
	rejected=true;pg.confirm.pressed.emit();rejected=false
	print("FIRST_CONFIRM ",save_attempts," / ",pg.status.text)
	if not ck(save_attempts==1 and paid==0 and p.gold==9114 and State.record(p,id).wear==550,"declined store transaction preserves money, wear and originals"):done();return
	pg.special_button.pressed.emit();pg.confirm.pressed.emit()
	print("SECOND_CONFIRM ",save_attempts," / ",pg.status.text)
	var f=Disk.read_json(SLOT).value
	if not ck(paid==1 and p.gold==9094 and f.profile.gold==9094 and JSON.parse_string(JSON.stringify(State.record(p,id)))==JSON.parse_string(JSON.stringify(m0)) and not p.inventory.has(State.GOLD_ORE) and Pair.inspect(p).pieces["12"].wear==650 and State.record(p,wrist).wear==1350,"accepted exactly once: #14 repair and local wage, untouched #12 and #2"):done();return
	pg.close()
	if not ck(not h.blocked() and w.save_state()==scene and not saved.call(p).ok and paid==1,"close returns to same cell; stale special mender writer invalid"):done();return
	if not ck(h.offer(),"reopen former mender"):done();return
	var st=h.serial;var path=root_.path_join("ini/MapFlagNPC.ini");var before=FileAccess.get_file_as_string(path);var o=FileAccess.open(path,FileAccess.WRITE);o.store_string(before.replace("pos=6,2","pos=7,2"));o.close()
	h.open_counter(st)
	if not ck(not h.blocked() and paid==1,"mapping changed before entering, stale special venue cannot open"):done();return
	var later=Facts.new();later.load_facts(root_)
	ck(not later.records.has("10800") and later.records.has("5"),"mender and original task no longer match; independent armor merchant intact")
	done()
