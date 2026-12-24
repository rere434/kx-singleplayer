extends SceneTree
## Two actual profiles NEVER mixed: city observer cannot claim, distant member's UI candidate is in-memory only.
const W=preload("res://world/kx_world.gd")
const H=preload("res://world/merchant_host.gd")
const Pg=preload("res://world/blessing_counter.gd")
const M=preload("res://game/blessing_experience.gd")
const D=preload("res://app/persistence.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var w;var h;var pg;var n=0;var err=[];var writes=0;var capture={};var allow=false
func ck(q,msg)->bool:
	n+=1;if not q:err.append(msg);printerr("FAIL ",msg)
	return q
func denied(_p):writes+=1;return {"ok":false,"message":"只读测试不写城档。"}
func virtual_cas(candidate):
	if not allow:return {"ok":false,"message":"模拟CAS拒绝"}
	capture=candidate.duplicate(true);return {"ok":true}
func done():
	if is_instance_valid(pg):pg.free()
	if is_instance_valid(h):h.free()
	if is_instance_valid(w):w.free()
	print("BLESSING_COUNTER_SPLIT ",JSON.stringify({"checks":n,"errors":err,"city_grants":writes,"disk_writes":0,"member":"separate real bamboo role; real page, memory CAS only","city":"authored terrain and real 5670 domain/coordinates"}));quit(0 if err.is_empty() else 1)
func go(pt:Vector2i)->bool:
	if not w.move_to_cell(pt):return false
	for i in 1000:
		w._process(.13)
		if w.state().steps_left==0:break
	return w.state().cell==[pt.x,pt.y]
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=3 or not OS.get_environment("HOME").get_file().begins_with("kx-bless-split-"):quit(3);return
	var fixture=a[0];var city=D.unpack_slot(D.read_json(a[1]).value);var member=D.unpack_slot(D.read_json(a[2]).value)
	var sha1=FileAccess.get_sha256(a[1]);var sha2=FileAccess.get_sha256(a[2]);var c=city.profile;var m=member.profile
	if not ck(c.wins==28 and city.world.logical_arrival=="1000" and not c.has(M.Practice.KEY) and m.wins==6 and member.world.map=="bamboo" and not m.has(M.KEY) and m.get(M.Practice.KEY,{}).get("id")=="2001142","two independent preexisting earned saves; no shared resources/position"):done();return
	w=W.new();root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(fixture,"centercity03") and w._install_map("centercity03",Vector2i(int(city.world.cell[0]),int(city.world.cell[1])),"1000"),"restore real city owner's saved cell/domain on clearly authored test ground"):done();return
	h=H.new();root.add_child(h);h.setup(w,c,fixture,denied)
	if not ck(go(Vector2i(303,260)) and not h.offer(),"map flag is not counter navigation position"):done();return
	if not ck(go(Vector2i(306,260)) and w.request_source_quest() and h.current.id=="1693" and h.chat.disabled and not h.shop.disabled,"walk to exact native navigation, F opens original blessing source, not fake quest"):done();return
	h.shop.pressed.emit();var page=h.page
	if not ck(is_instance_valid(page) and page.claim.disabled and page.status.text.contains("须真实原祝福"),"unblessed real city owner denied in visible page"):done();return
	page.ask();page.pay();ck(writes==0 and not c.has(M.KEY),"disabled / direct confirm cannot claim; city writer never called")
	h.close();h.free();h=null;w.free();w=null
	var real=m.duplicate(true);pg=Pg.new();root.add_child(pg);pg.setup(m,fixture,func():return true,virtual_cas)
	if not ck(pg.model!=null and pg.model.practice.inspect(m,M.Rest.now()).active and not pg.claim.disabled,"different original earned Star Blessing role still entitled, independent UI test (no city position supplied)"):done();return
	pg.claim.pressed.emit();ck(pg.confirm.visible and not pg.prior.is_empty(),"actual page opens daily quote")
	pg.cancel.pressed.emit();ck(not pg.confirm.visible and Compare.same_data(m,real),"cancel candidate and membership unchanged")
	pg.claim.pressed.emit();pg.confirm.pressed.emit();ck(capture.is_empty() and Compare.same_data(m,real) and pg.status.text.contains("未能写入"),"failed isolated CAS leaves even memory quota unused")
	allow=true;pg.claim.pressed.emit();pg.confirm.pressed.emit()
	if not ck(m.has(M.KEY) and capture.has(M.KEY) and pg.claim.disabled and m[M.KEY].end-m[M.KEY].start==3600 and m[M.KEY].source==m[M.Practice.KEY].source,"successful memory CAS = existing source, original one hour, not another currency/flag"):done();return
	var copy=m.duplicate(true);copy.erase(M.KEY)
	ck(Compare.same_data(copy,real),"zero changes to every other profile field, no points/coins/items")
	ck(not M.cached(fixture).available(m,M.Rest.now()).ok and not M.cached(fixture).grant(m,M.Rest.now()).ok,"same M49 API used by original general claim refuses double grant")
	ck(FileAccess.get_sha256(a[1])==sha1 and FileAccess.get_sha256(a[2])==sha2,"both actual stored profiles byte-identical")
	done()
