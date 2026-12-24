extends SceneTree
## Genuine previous archives remain byte-for-byte read-only; component UI uses a
## controlled in-memory writer, never a real player transaction or battle.
const Growth=preload("res://game/hero_growth.gd")
const Page=preload("res://app/hero_points_page.gd")
const Policy="user://hero_training.local.json"
const Files=["UserManualPointConfigScenario.ini","ManualPointConfigType.ini","FreePointAddType.ini","UserAttributeType.ini"]
var checks:=0
var failed=[]
var commits=[]
var write_ok=false
var did_apply=0
var page
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failed.append(msg);printerr("FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func save_candidate(p:Dictionary)->Dictionary:
	commits.append(p.duplicate(true));return {"ok":write_ok}
func override_policy(d:Dictionary)->void:
	var f=FileAccess.open(Policy,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func drop_policy()->void:
	if FileAccess.file_exists(Policy):DirAccess.remove_absolute(ProjectSettings.globalize_path(Policy))
func read_profile(path:String)->Dictionary:
	var j=JSON.parse_string(FileAccess.get_file_as_string(path))
	return j.get("profile",{}) if j is Dictionary else {}
func except_growth(p:Dictionary)->Dictionary:
	var d=p.duplicate(true);d.erase(Growth.KEY);return d
func run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):var n=a.find("=");args[a.substr(2,n-2)]=a.substr(n+1)
	var path=str(args.get("asset-root",""));var manual_path=str(args.get("manual-profile",""));var auto_path=str(args.get("auto-profile",""))
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-hero-250-") and path.is_absolute_path() and manual_path.is_absolute_path() and auto_path.is_absolute_path() and not FileAccess.file_exists(Policy),"isolated HOME and genuine read-only archive paths"):done();return
	var manual=read_profile(manual_path);var auto=read_profile(auto_path)
	var sha_a=FileAccess.get_sha256(manual_path);var sha_b=FileAccess.get_sha256(auto_path)
	var original_a=manual.duplicate(true);var original_b=auto.duplicate(true)
	if not ck(int(manual.get("level",0))==193 and manual.get(Growth.KEY,{}).get("mode")=="manual" and int(manual[Growth.KEY].get("settled",0))==185 and Growth.new()._arr(manual[Growth.KEY].alloc)==[0,0,0,756,0] and int(auto.get("level",0))==282 and auto.get(Growth.KEY,{}).get("mode")=="auto","exact two prior real archives, 193 manual and 282 historical auto"):done();return
	override_policy({"highest_verified_level":185})
	var old=Growth.new()
	if not ck(old.prepare(path).ok and old.signature==manual[Growth.KEY].src and old.signature==auto[Growth.KEY].src and old.legacy_185_signature=="","exact old rules reproduce genuine prior fingerprints; explicit old cap stays old"):done();return
	var old_m=old.status(manual);var old_a=old.status(auto)
	ck(old_m.ok and old_m.reserve==0 and old_m.earned==756 and old._sum(old_m.fixed)==516,"genuine old manual points stay at previous 185 cap")
	drop_policy()
	var m=Growth.new()
	if not ck(m.prepare(path).ok and m.total.size()==250 and m.group.size()==6 and m.signature!=old.signature and m.legacy_185_signature==old.signature,"current full original source with exact old-prefix hash"):done();return
	ck([m.total[185],m.total[186],m.total[193],m.total[201],m.total[250]]==[782,794,890,1016,1840],"actual dual original cumulative curve endpoints")
	for sid in range(1,7):
		var valid=true
		for lev in range(1,251):
			if not m.group[sid].rates.has(lev):valid=false
			elif lev<=185 and m.group[sid].rates[lev]!=old.group[sid].rates[lev]:valid=false
		ck(valid and m.group[sid].rates.size()==250,"six actual source schools have all levels and retained prefix "+str(sid))
	var exact=m.status(manual)
	if not ck(exact.ok and exact.get("migration_from_185",false) and exact.verified_through==193 and exact.alloc==old_m.alloc and exact.reserve==108 and exact.earned==864 and m._sum(exact.fixed)==540 and exact.message.contains("185"),"read-only exact real 193 manual migration, 108 earned and 24 fixed only"):done();return
	ck(manual==original_a and m._read(manual).s.src==m.signature and manual[Growth.KEY].src==old.signature,"only private candidate signature migrated, original untouched")
	var high=m.status(auto)
	ck(high.ok and high.verified_through==250 and high.level==282 and high.earned-old_a.earned==1058 and m._sum(high.fixed)-m._sum(old_a.fixed)==195 and high.reserve==old_a.reserve,"true historical 282 retained, verified 250 growth only")
	ck(high.ok and range(5).all(func(i):return high.alloc[i]>=old_a.alloc[i]) and m._sum(high.alloc)-m._sum(old_a.alloc)==1058,"auto uses only new earned points, no existing allocation reduced")
	ck(m.bonus(manual)==exact.bonus and m.bonus(auto)==high.bonus and auto==original_b,"actual combat bonus consumer uses read-only same projection")
	# Explicitly controlled low-level copy, not a second real old archive.
	var low={"level":16,"created_role":manual.created_role.duplicate(true),Growth.KEY:old._blank(13,2,"manual")}
	var before_low=old.status(low);var after_low=m.status(low)
	ck(before_low.ok and after_low.ok and after_low.earned==6 and after_low.reserve==6 and before_low.alloc==after_low.alloc and before_low.fixed==after_low.fixed and before_low.bonus==after_low.bonus,"old lower-level fixture gains no unearned higher points")
	var born={"level":13,"created_role":manual.created_role.duplicate(true)}
	m.at_birth(born)
	ck(born[Growth.KEY].src==m.signature and m.status(born).earned==0,"new formal birth on extended source, no retroactive birth point grant")
	born.level=186
	ck(m.status(born).earned==768 and m._sum(m.status(born).fixed)==519,"controlled new level186 follows actual curve")
	born.level=251
	ck(m.status(born).earned==1814 and m.status(born).verified_through==250,"no invented 251st-level curve")
	# Rejection of the old signature with invalid identity/balance or impossible old stage.
	var bad=manual.duplicate(true);bad[Growth.KEY].school=1
	var retained=m.status(bad)
	ck(retained.ok and retained.get("legacy_preserved_185",false) and retained.verified_through==185 and retained.reserve==0 and m._read(bad).s.src==old.signature,"old hash alone cannot extend historic non-own school; exact old cap retained")
	bad=manual.duplicate(true);bad[Growth.KEY].settled=186;bad[Growth.KEY].reserve=12
	ck(not m.status(bad).ok,"impossible historical 186-settled record rejected even if new total would balance")
	bad=manual.duplicate(true);bad[Growth.KEY].alloc[3]+=1
	ck(not m.status(bad).ok,"old unbalanced allocated/remaining ledger rejected")
	bad=manual.duplicate(true);bad[Growth.KEY].src="not-the-old-signature"
	ck(not m.status(bad).ok,"arbitrary old digest rejected")
	var anonymous={"level":193,Growth.KEY:old._blank(13,2,"manual")}
	var legacy_view=m.status(anonymous)
	ck(old.status(anonymous).ok and legacy_view.ok and legacy_view.get("legacy_preserved_185",false) and legacy_view.verified_through==185 and legacy_view.reserve==756,"valid anonymous old example preserves exact 185 cap and old signature")
	var legacy_q=m.preview(anonymous,"assign",{"points":[1,0,0,0,0]})
	ck(legacy_q.ok and legacy_q.next_profile[Growth.KEY].src==old.signature and legacy_q.next_profile[Growth.KEY].settled==185 and legacy_q.view.reserve==755,"legacy valid example may continue its confirmed old-cap growth, no 186+ grant")
	bad=manual.duplicate(true);bad.created_role={"school_id":2}
	ck(not m.status(bad).ok,"damaged formal role cannot use either extended or preserved old template")
	bad=manual.duplicate(true);bad.level=184
	ck(not m.status(bad).ok,"reject level lower than prior settled, no rebalance")
	override_policy({"highest_verified_level":200})
	var custom=Growth.new()
	ck(custom.prepare(path).ok and custom.total.size()==200 and custom.legacy_185_signature=="" and not custom.status(manual).ok,"other explicit point-source cap does not silently migrate 185 record")
	override_policy({"fixed_points_per_level":4})
	var other=Growth.new()
	ck(other.prepare(path).ok and other.legacy_185_signature!=old.signature and not other.status(manual).ok,"changing another local policy cannot use known old prefix to migrate")
	override_policy({"growth_variant":1})
	var variant=Growth.new()
	ck(variant.prepare(path).ok and variant.group.size()==6 and variant.total.size()==250 and variant.legacy_185_signature!=old.signature and not variant.status(manual).ok,"alternate 6-school growth variant is sourced but cannot rewrite chosen old variant")
	drop_policy()
	# Two private copied source-table variants, never edits under original root.
	var fixture=ProjectSettings.globalize_path("user://curve-fixture")
	DirAccess.make_dir_recursive_absolute(fixture.path_join("ini"))
	for fn in Files:
		if not ck(DirAccess.copy_absolute(path.path_join("ini").path_join(fn),fixture.path_join("ini").path_join(fn))==OK,"isolated original-table copy "+fn):done();return
	var curve=fixture.path_join("ini/FreePointAddType.ini")
	var curve_text=FileAccess.get_file_as_string(curve)
	var f=FileAccess.open(curve,FileAccess.WRITE)
	f.store_string(curve_text.replace("1 13 26","1 13 27").replace("2 13 26","2 13 27"));f.close()
	var changed=Growth.new()
	ck(changed.prepare(fixture).ok and changed.total[13]==27 and changed.legacy_185_signature!=old.signature and not changed.status(manual).ok,"even internally valid changed low-level source prefix rejects old signature")
	f=FileAccess.open(curve,FileAccess.WRITE);f.store_string(curve_text.replace("1 186 794","1 186 795"));f.close()
	ck(not Growth.new().prepare(fixture).ok,"conflicting newly extended two raw source rows fail closed")
	f=FileAccess.open(curve,FileAccess.WRITE);f.store_string(curve_text);f.close()
	var coeff=fixture.path_join("ini/UserAttributeType.ini");var coeff_text=FileAccess.get_file_as_string(coeff)
	var dup=""
	for line in coeff_text.split("\n",false):
		if line.begins_with("201 21 ") and line.split(" ",false)[9]=="0":dup=line;break
	f=FileAccess.open(coeff,FileAccess.WRITE);f.store_string(coeff_text+"\n"+dup+"\n");f.close()
	ck(not dup.is_empty() and not Growth.new().prepare(fixture).ok,"one over-185 school duplicate prevents partial six-school migration")
	# The actual page is used with the same previous 193 manual profile in memory.
	page=Page.new();root.add_child(page);page.setup(m,manual,save_candidate,path);page.applied.connect(func():did_apply+=1)
	await process_frame
	ck(page.live.ok and page.live.reserve==108 and page.reset.disabled and commits.is_empty() and manual==original_a,"page displays earned delta, used daily reset remains disabled, no write on entry")
	page.buttons_plus[0].pressed.emit()
	ck(page.quoted.view.reserve==107 and page.quoted.view.alloc==[1,0,0,756,0] and manual==original_a,"actual point control previews one new point only")
	write_ok=false;page.advance.pressed.emit()
	ck(commits.size()==1 and did_apply==0 and manual==original_a,"controlled CAS refusal leaves old hash and balance")
	page.buttons_plus[0].pressed.emit()
	manual.gold=int(manual.gold)+1
	page.advance.pressed.emit()
	ck(commits.size()==1 and did_apply==0 and manual[Growth.KEY]==original_a[Growth.KEY],"stale unrelated currency edit rejects old candidate")
	manual.assign(original_a.duplicate(true));page.setup(m,manual,save_candidate,path)
	page.buttons_plus[0].pressed.emit()
	write_ok=true;page.advance.pressed.emit()
	if not ck(commits.size()==2 and did_apply==1 and manual[Growth.KEY].src==m.signature and manual[Growth.KEY].settled==193 and manual[Growth.KEY].alloc==[1,0,0,756,0] and manual[Growth.KEY].reserve==107,"one legal allocation persists exact new signature with old spent points and newly allocated one"):done();return
	ck(except_growth(manual)==except_growth(original_a) and manual[Growth.KEY].reset_day==original_a[Growth.KEY].reset_day and manual[Growth.KEY].reset_count==original_a[Growth.KEY].reset_count and manual[Growth.KEY].achievement_points==original_a[Growth.KEY].achievement_points,"no other asset/level/yuan/wallet/source day receipt changed")
	var cold=JSON.parse_string(JSON.stringify(manual));var re=m.status(cold)
	ck(re.ok and not re.get("migration_from_185",false) and re.alloc==[1,0,0,756,0] and re.reserve==107 and re.reset_today and not m.preview(cold,"reset").ok,"controlled JSON cold read, no repeat growth grant or reset")
	ck(FileAccess.get_sha256(manual_path)==sha_a and FileAccess.get_sha256(auto_path)==sha_b,"both true original archives SHA unchanged")
	print("HERO_250_PROOF ",JSON.stringify({"manual_sha":sha_a,"historical_high_sha":sha_b,"legacy_hash":old.signature,"new_hash":m.signature,"manual_old_spent":756,"manual_new_earned":108,"fixed_at_193_increment":24,"historical_250_delta":1058,"writer_calls":commits.size(),"real_player_writes":0,"controlled":true}))
	done()
func done():
	drop_policy()
	print("HERO_SOURCE_GROWTH_250_GUARD ",JSON.stringify({"checks":checks,"failed":failed}))
	quit(0 if failed.is_empty() else 1)
