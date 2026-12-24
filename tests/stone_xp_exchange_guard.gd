extends SceneTree
const S=preload("res://game/stone_xp_exchange.gd")
const Host=preload("res://world/merchant_host.gd")
const Page=preload("res://app/stone_xp_counter.gd")
const Proof=preload("res://world/shop_proof.gd")
const Store=preload("res://app/persistence.gd")
const Book=preload("res://rules/rule_book.gd")
var day="2026-12-24";var checks=0;var errors=[]
func ck(v,msg):
	checks+=1;if not v:errors.append(msg);printerr("FAIL ",msg)
func cfg(data):
	var f=FileAccess.open(S.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if a.size()!=2 or not home.get_file().begins_with("kx-stone-xp-") or not ProjectSettings.globalize_path(S.OVER).begins_with(home+"/"):quit(3);return
	var p=Store.unpack_slot(Store.read_json(a[1]).value).profile;var old=p.duplicate(true)
	var pr=Proof.new();pr.load_facts(a[0]);var r=pr.records.get("4187",{});var book=Book.new();book.setup();book.experience_source.open(a[0]);var m=S.new()
	ck(r.get("domain")=="1000" and r.get("cell")==[277,218] and r.get("approach")==[280,218] and r.get("quest")=="9588","four native sources, distinguish other domain 601 and archival tooltip position")
	if not ckopen(m,a[0],book,pr):end();return
	ck(int(p.level)==144 and int(p.inventory.get(S.BLOOD,0))==1 and not p.has(S.KEY),"original 28-win role, one genuine blood stone and no exchange ledger")
	ck(not m.preview(p,S.BLOOD,"person").ok and m.preview(p,S.BLOOD,"person").message.contains("需要2枚"),"actual held one is insufficient for original 144 grade")
	ck(not m.preview(p,S.BLOOD,"yuan").ok and not m.preview(p,S.WHITE,"person").ok,"strict default is not a mixed edition")
	ck(not m.preview(p,S.BLOOD,"pet").ok and not m.preview(p,"2006270","person").ok,"neither a pet nor a 3-pack is usable as a naked stone")
	for entry in [[49,0],[50,1],[89,1],[90,2],[179,2],[180,3],[250,3]]:
		ck(S.cost(entry[0],S.BLOOD)==entry[1] and S.cost(entry[0],S.WHITE)==(0 if entry[0]<50 else 1),"original grade "+str(entry[0]))
	ck(m.allowance(p).blood==0 and m.allowance(p).white==0 and p==old,"no ledger creation or reward during read-only inspection")
	var q=p.duplicate(true);var l=m.allowance(p);l.blood=1;l.white=1;q[S.KEY]=l
	ck(not m.preview(q,S.BLOOD,"person").ok and m.preview(q,S.BLOOD,"person").message.contains("已用完"),"same-day filled strict allowance blocks before debit")
	cfg({"guide_mode":true});ck(m.allowance(q).blood==1 and m.preview(q,S.BLOOD,"person").message.contains("需要2枚"),"guide switch opens second slot but does not reset first")
	ck(m.preview(q,S.WHITE,"person").message.contains("已用完") and m.preview(q,S.WHITE,"yuan").message.contains("已用完"),"one shared white allowance across distinct targets")
	day="2026-12-25";ck(m.allowance(q).blood==0 and m.allowance(q).white==1,"next date resets only daily blood")
	day="2027-01-01";ck(m.allowance(q).white==0 and m.allowance(q).blood==0,"calendar month boundary resets white")
	day="2026-12-23";ck(m.allowance(q).is_empty(),"local calendar rollback detected")
	day="2026-12-24";q[S.KEY].owner.name="other";ck(m.allowance(q).is_empty(),"receipt belongs to actual local role")
	cfg({"guide_mode":true,"blood_step_bp":10001});ck(S.rules().is_empty(),"invalid overriden payout fails closed")
	cfg({"enabled":true,"blood_step_bp":2000});ck(S.rules().get("blood_step_bp")==2000 and not S.rules().guide_mode,"explicit local formula independent of number of stones and edition")
	var bad="[Quest_ID:9588]\nFinishNpcID=[ok]\n"
	ck(pr._quest_rows((bad+bad).to_utf8_buffer()).is_empty(),"duplicate original quest cannot anchor target")
	ck(not m.quote(p,S.BLOOD,"person",func():return false).ok and old==p and not p.has(S.KEY),"off-site and rejected probes leave actual save unchanged")
	end()
func ckopen(m,src,b,pr)->bool:
	var z=m.open(src,b,pr,func():return day);ck(z and m.rows.size()==2 and pr.current(true,"stone_xp"),"two native naked stone descriptions and current 5670 source bytes");return z
func end():print("STONE_XP_GUARD ",JSON.stringify({"checks":checks,"errors":errors}));quit(0 if errors.is_empty() else 1)
