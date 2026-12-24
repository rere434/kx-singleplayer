extends "res://tests/production_tools_host.gd"
## True inherited Lv147 actual paid slot, no role/stat modification. Uses
## four real timed work jobs, actual acquisition and upgrade buttons.
## --resume-existing continues one failed test's isolated real newer slot and
## skips every already saved job/payment, never overwrites prior receipt.
const Prof=preload("res://game/harvest_profession.gd")
const PCompare=preload("res://quests/bamboo_trial/trial.gd")
const PRest=preload("res://game/local_rest.gd")
const JOBS=["121","200","120","210"]
func finish():
	if is_instance_valid(ui):ui.free()
	print("HARVEST_PROFESSION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func put(path:String,o:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func state(g)->Dictionary:return g.model.profession.inspect(disk().profile)
func preserve(p:Dictionary,b:Dictionary)->bool:
	return p.wins==b.wins and p.xp==b.xp and p.level==b.level and PRest.owner(p)==PRest.owner(b)
func actual_prefix(g,prior:Dictionary)->bool:
	var p=disk().profile;var d=state(g);var t=g.model.production.state(p)
	if d.is_empty() or t.is_empty() or not preserve(p,prior) or d.ledger.events.size()>JOBS.size():return false
	for i in d.ledger.events.size():
		var e=d.ledger.events[i];var k="811" if i%2==0 else "812"
		if e[6]!=JOBS[i] or e[4]!=k+"010" or e[5]!=t.families.get(k,{}).get("uid","") or int(e[3])!=147 or int(e[8])!=500 or int(e[10])!=100 or e[11]!="cumulative":return false
	return true
func strict_refused(g)->bool:
	var w=await open_tools(g)
	if w==null:return false
	var b=w.find_child("Tool811level",true,false)
	var same=disk().profile
	var ok=b!=null and b.disabled and b.tooltip_text.contains("唯一现持工具") and not press(w,"811","level") and PCompare.same_data(same,disk().profile)
	w.queue_free();await process_frame
	return ok
func process_remaining(g)->bool:
	var old=disk().profile;var l=g.model.ledger(old)
	if l.cargo.is_empty():return true
	if not await walk_to(g,true) or not click("加工车载原料") or not await wait_job(g):return false
	var now=disk().profile
	return g.model.ledger(now).cargo.is_empty() and PCompare.same_data(now.get(Prof.KEY,{}),old.get(Prof.KEY,{})) and preserve(now,old) and now.gold==old.gold
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	var seed="";var source="";var extra="";var resume=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--before="):seed=a.trim_prefix("--before=")
		elif a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
		elif a=="--resume-existing":resume=true
	var sp=ProjectSettings.globalize_path(SLOT).simplify_path()
	if not ck(home.get_file().begins_with("kx-harvest-prof-host-") and sp.begins_with(home+"/") and FileAccess.file_exists(seed) and seed.simplify_path()!=sp and FileAccess.file_exists(SLOT)==resume,"explicit isolated old-slot copy or resume same genuine later isolated state"):finish();return
	var hash=FileAccess.get_sha256(seed)
	var prior=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(int(prior.level)==147 and int(prior.wins)==34 and int(prior.gold)==9079 and Tools.hold(prior,"811")=="811010" and Tools.hold(prior,"840")=="840010" and Tools.hold(prior,"812")=="" and not prior.has(Prof.KEY),"actual high-role paid pick/cart with no old occupation or axe"):finish();return
	var cfg={"strict_tool_level":true,"threshold_divisor":100,"xp_per_unit":1}
	if not resume:
		put("user://connection.json",{"root":source,"supplement":extra});put(Prof.LOCAL,cfg)
		var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	else:
		if not ck(PCompare.same_data(JSON.parse_string(FileAccess.get_file_as_string("user://connection.json")),{"root":source,"supplement":extra}) and PCompare.same_data(JSON.parse_string(FileAccess.get_file_as_string(Prof.LOCAL)),cfg),"resume exact source and identical isolated parameters"):finish();return
	if not ck(await start_host() and ui.world_view.state().map=="bamboo" and ui.world_view.state().external,"actual existing role on original bamboo domain"):finish();return
	var g=await gather_host()
	if not ck(g!=null and g.loaded and g.model.profession_ready and g.model.profession.fresh() and g.model.profession.policy.threshold_divisor==100 and g.model.profession.policy.xp_per_unit==1 and g.model.profession.policy.strict_tool_level and g.model.settings.batch_units==500 and actual_prefix(g,prior),"twenty original rows, real ground and immutable predecessor with test-only threshold /100"):finish();return
	var initial=g.model.production.state(prior);var original_pick=initial.families["811"].uid;var original_cart=initial.families["840"].uid
	var cur=disk().profile;var progress=state(g).ledger.events.size()
	if Tools.hold(cur,"812")=="":
		if not ck(progress==0 and await walk_to(g,true) and click(g.buy_axe.text) and int(disk().profile.gold)==int(prior.gold)-5 and Tools.hold(disk().profile,"812")=="812010" and not disk().profile.has(Prof.KEY),"actual new silver purchase of exact original base axe; not a profession gift"):finish();return
	else:
		if not ck(resume and Tools.hold(cur,"812")=="812010" and int(cur.gold)<=int(prior.gold)-5,"already actually purchased axe in same isolated continuing slot; no duplicate payment"):finish();return
	var axe_uid=g.model.production.state(disk().profile).families["812"].uid
	if progress==0:
		if not ck(await strict_refused(g),"strict initial sole pick upgrade disabled before actual work and paid cost unchanged"):finish();return
	elif progress==1:
		if not ck(await process_remaining(g) and await strict_refused(g),"resumed first true ore receipt, existing raw processed once and rank1 upgrade remains forbidden"):finish();return
	for i in range(progress,JOBS.size()):
		var id=JOBS[i]
		if not ck(select_g(g,id) and await walk_to(g,false) and not g.work_btn.disabled and click("开始采集") and g.task=="gather" and g.task_ms==15200,"actual job "+str(i+1)+": native footing and default fifteen-point-two seconds"):print(g.message);finish();return
		if not ck(await wait_job(g) and state(g).ledger.events.size()==i+1 and actual_prefix(g,prior),"actual elapsed completion saves single exact tool/source/500-unit receipt "+str(i+1)):print(g.message);finish();return
		var st=state(g).stats
		var expected_m=1 if i<2 else 2
		var expected_w=0 if i==0 else (1 if i<3 else 2)
		if not ck(int(st["4001"].rank)==expected_m and int(st["3001"].rank)==expected_w and int(st["4001"].xp)==(0 if i<2 else 500) and int(st["3001"].xp)==(0 if i<3 else 500),"true saved branch ranks/experience separated after job "+str(i+1)):finish();return
		if i==0:
			if not ck(await process_remaining(g) and await strict_refused(g),"after paying actual first work, processing grants zero XP and rank1 still cannot irreversibly upgrade sole pick"):finish();return
	if not ck(await process_remaining(g) and state(g).ledger.events.size()==4,"actual remaining new stock processed, profession receipt unchanged"):finish();return
	var old=disk().profile
	var fee=0
	if Tools.hold(old,"811")=="811010":
		var w=await open_tools(g)
		if not ck(w!=null,"actual source tool window with valid rank2 and empty cargo"):finish();return
		var q=g.model.upgrade_quote(old,"811","level")
		if not ck(q.ok and q.profession.effective==2 and q.target_tool.req==2 and press(w,"811","level") and w.confirm.dialog_text.contains("当前实际有效Lv2"),"actual level quote now uses earned profession, not the Lv147 character shortcut"):finish();return
		fee=int(q.fee)
		w.confirm.get_ok_button().pressed.emit();w.confirm.hide();await process_frame
		var current=disk().profile
		if not ck(Tools.hold(current,"811")=="811020" and int(current.gold)==int(old.gold)-fee and PCompare.same_data(current[Prof.KEY],old[Prof.KEY]),"actual next-level pick paid once and original occupation not granted by upgrade"):print(g.message);finish();return
		w.queue_free();await process_frame
	else:
		var receipt=g.model.production.state(old).families["811"]
		if not ck(resume and receipt.current=="811020" and receipt.steps.size()==2 and receipt.steps[-1].op=="level","previous actual resumed upgrade, no duplicate"):finish();return
		fee=int(receipt.steps[-1].fee)
	var before_cold=disk().profile.duplicate(true)
	var prior_inv=prior.inventory.duplicate(true)
	var final_inv=before_cold.inventory
	var inv_ok=true
	for id in JOBS:
		var product=g.model.raw[id].product
		inv_ok=inv_ok and int(final_inv.get(product,0))==int(prior_inv.get(product,0))+500
	if not ck(inv_ok and int(before_cold.gold)==int(prior.gold)-5-fee and preserve(before_cold,prior),"exact four actual 500-unit finished goods and only legitimate axe plus upgrade spending"):finish();return
	g.close();await process_frame
	if not ck(await reload_host(),"actual cold reload after four new jobs and paid upgrade"):finish();return
	g=await gather_host()
	var final=disk().profile;var r=g.model.production.state(final);var review=state(g)
	ck(g.loaded and actual_prefix(g,prior) and PCompare.same_data(final[Prof.KEY],before_cold[Prof.KEY]) and g.model.ledger(final).cargo.is_empty() and review.stats["4001"].rank==2 and review.stats["3001"].rank==2 and review.stats["4001"].xp==500 and review.stats["3001"].xp==500,"cold independent occupation ledgers, four exact receipts and no cargo duplication")
	ck(r.families["811"].uid==original_pick and r.families["811"].current=="811020" and r.families["812"].uid==axe_uid and r.families["840"].uid==original_cart and int(final.gold)==int(prior.gold)-5-fee and preserve(final,prior),"cold old pick/cart same UID and newly purchased axe, exact cost and original battle history")
	ck(FileAccess.get_sha256(seed)==hash,"original 34-win slot byte-identical")
	measures={"slot":sp,"actual_jobs":review.ledger.events.size(),"job_ms":15200,"batch":500,"isolated_threshold_divisor":100,"default_threshold_divisor":1,"mine":review.stats["4001"],"wood":review.stats["3001"],"silver":final.gold,"axe_uid":axe_uid,"pick_uid":original_pick,"cart_uid":original_cart,"upgrade_fee":fee,"wins":final.wins}
	finish()
