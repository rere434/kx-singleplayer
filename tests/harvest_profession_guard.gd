extends SceneTree
## Real previous Lv147 paid tool slot and real Lv13 low legacy slot. All
## work/purchase/upgrade below is explicit source candidate only, no new real
## elapsed work, no player file write.
const Raw=preload("res://game/raw_collection.gd")
const Prof=preload("res://game/harvest_profession.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Rest=preload("res://game/local_rest.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("HARVEST_PROF_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func put_(o:Dictionary):
	var f=FileAccess.open(Prof.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(o));f.close()
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-harvest-prof-") or not args.has("--source") or not args.has("--high") or not args.has("--low") or not args.has("--legacy"):quit(2);return
	var source=args["--source"];var hf=args["--high"];var lf=args["--low"];var cf=args["--legacy"];var hhash=FileAccess.get_sha256(hf);var lhash=FileAccess.get_sha256(lf);var chash=FileAccess.get_sha256(cf)
	var high=JSON.parse_string(FileAccess.get_file_as_string(hf)).profile;var low=JSON.parse_string(FileAccess.get_file_as_string(lf)).profile;var legacy=JSON.parse_string(FileAccess.get_file_as_string(cf)).profile
	var raw=Raw.new()
	if not ck(raw.prepare(source,true) and raw.profession_ready and raw.profession.fresh() and raw.profession.levels.size()==2,"actual two 5670 profession types/20 source levels/qualification and tool requirement text"):printerr(raw.profession.why);quit(1);return
	ck(raw.profession.levels["4001"].size()==10 and raw.profession.levels["3001"].size()==10 and raw.profession.levels["4001"][0].hero==30 and raw.profession.levels["3001"][9].hero==120 and raw.profession.levels["4001"][0].raw_next==45000,"actual source quantities/hero requirements, not invented profession XP awards")
	ck(raw.profession.threshold("4001",3,1,"cumulative")==535500 and raw.profession.threshold("3001",3,1,"incremental")==580500,"both explicit interpretations retain source thresholds and separate policy")
	var blank=raw.profession.inspect(high)
	var budget=raw.profession.record_budget(blank.stats,0,500)
	ck(raw.profession.policy.xp_per_unit==100 and budget.needed==3116 and not budget.insufficient and budget.remaining==8192,"default explicitly local XP100 per material permits both theoretical Lv10 within 8192 receipts")
	ck(raw.profession.record_budget(blank.stats,8192-100,500).near,"near-limit budget preflight safely warns before exhaustion")
	put_({"xp_per_unit":1})
	raw=Raw.new();raw.prepare(source,true)
	var slow=raw.profession.record_budget(raw.profession.inspect(high).stats,0,500)
	ck(slow.insufficient and slow.needed==311402,"very slow custom local progression warning; original thresholds untouched")

	ck(high.level==147 and high.gold==9079 and high.wins==34 and high.inventory.get("811010")==1 and not high.inventory.has("812010") and raw.ledger(high).cargo.is_empty() and not high.has(Prof.KEY),"actual eligible hero and actual paid pick/cart, no profession record fabricated")
	ck(int(low.level)==13 and low.inventory.get("811010")==1 and not low.has(Prof.KEY) and not legacy.has(Prof.KEY) and legacy.inventory.get("811021")==1,"real low paid and older high-level tool slots without backfilled progress")
	var now=Rest.now()
	var low_job=raw.gather(low,"121","bamboo/5,5/121",now)
	ck(low_job.ok and not low_job.profile.has(Prof.KEY) and raw.ledger(low_job.profile).cargo.get("121",0)==500,"Lv13 actual tool compatibility candidate works but no false profession qualification")
	var first=raw.gather(high,"121","bamboo/18,22/121",now)
	if not ck(first.ok and first.profile.has(Prof.KEY),"real Lv147 source candidate with corresponding paid tool qualifies first actual work only"):printerr(first.get("message",""));quit(1);return
	var miner=raw.profession.status(first.profile,"4001");var wood=raw.profession.status(first.profile,"3001")
	ck(miner.rank==1 and miner.xp==0 and miner.jobs==1 and wood.rank==0 and wood.xp==0,"first success Lv1 qualification, no startup XP or wood qualification")
	var lr=raw.profession.inspect(first.profile).ledger
	ck(lr.events[0][4]=="811010" and lr.events[0][5]==high[Raw.Production.KEY].families["811"].uid and lr.events[0][8]==500,"actual paid pick same original UID and exact real candidate units")
	ck(not raw.gather(first.profile,"121","bamboo/18,22/121",now).ok,"same work/site cannot repeat before actual cooldown")
	var next=raw.gather(first.profile,"120","bamboo/20,21/120",now+1)
	if not ck(next.ok and raw.profession.status(next.profile,"4001").xp==500 and raw.profession.status(next.profile,"4001").rank==1 and raw.profession.status(next.profile,"3001").rank==0,"second real ore candidate earns only default local 500 XP; raw source 45k unchanged"):printerr(next.get("message",""));quit(1);return
	ck(not raw.gather(next.profile,"200","bamboo/20,24/200",now+2).ok,"missing real lumber axe cannot qualify or create XP")
	var bought=raw.buy(next.profile,"812010")
	if not ck(bought.ok and bought.profile.gold==next.profile.gold-5 and raw.profession.status(bought.profile,"3001").rank==0,"real source axe purchase candidate consumes 5 silver but not yet qualification"):quit(1);return
	var lumber=raw.gather(bought.profile,"200","bamboo/20,24/200",now+2)
	if not ck(lumber.ok and raw.profession.status(lumber.profile,"3001").rank==1 and raw.profession.status(lumber.profile,"3001").xp==0 and raw.profession.status(lumber.profile,"4001").xp==500,"only first new tree candidate qualifies wood, ore separate"):quit(1);return
	var processed=raw.process_cargo(lumber.profile,now+3)
	if not ck(processed.ok and Compare.same_data(processed.profile[Prof.KEY],lumber.profile[Prof.KEY]) and raw.ledger(processed.profile).cargo.is_empty(),"processing no additional profession XP, old genuine work events retained"):quit(1);return
	var compat=raw.upgrade_quote(processed.profile,"811","level")
	ck(compat.ok and compat.has("profession") and compat.profession.notice.contains("暂无法装备") and compat.target_tool.req==2,"compatibility actual upgrade quote explicitly warns original occupation level, not role level")
	put_({"strict_tool_level":true,"threshold_divisor":100,"xp_per_unit":1})
	ck(not raw.eligibility(processed.profile,"121","bamboo/19,22/121",now+4).ok,"changed work config cannot silently grant profession")
	raw=Raw.new()
	if not ck(raw.prepare(source,true) and raw.profession_ready and raw.profession.status(processed.profile,"4001").rank==1,"lowering local threshold alone never retroactively raises already earned occupation"):quit(1);return
	ck(not raw.upgrade_quote(processed.profile,"811","level").ok and raw.upgrade_quote(processed.profile,"811","level").message.contains("唯一"),"strict refuses irreversible upgrade of sole currently usable tool beyond earned rank")
	ck(not raw.eligibility(low,"121","bamboo/19,22/121",now+4).ok and low.inventory.get("811010")==1,"strict original role min30; legacy item stays held")
	var eligible=raw.eligibility(processed.profile,"121","bamboo/19,22/121",now+4)
	ck(eligible.ok,"strict correctly allows existing qualifying rank1 tool")
	var higher=raw.gather(processed.profile,"121","bamboo/19,22/121",now+4)
	if not ck(higher.ok and raw.profession.status(higher.profile,"4001").xp==1000 and raw.profession.status(higher.profile,"4001").rank==2 and raw.profession.status(higher.profile,"3001").rank==1,"explicit compressed thresholds only apply after new successful work and real hero threshold"):printerr(higher.get("message",""));quit(1);return
	var finished=raw.process_cargo(higher.profile,now+5)
	var up=raw.upgrade_quote(finished.profile,"811","level")
	if not ck(up.ok and up.profession.effective==2 and up.target_tool.req==2,"after actual earned occupation candidate reaches level2 proper upgrade permitted"):quit(1);return
	var upgraded=raw.upgrade(finished.profile,up,now+6)
	ck(upgraded.ok and upgraded.profile.inventory.get("811020")==1 and upgraded.profile[Raw.Production.KEY].families["811"].uid==high[Raw.Production.KEY].families["811"].uid and Compare.same_data(upgraded.profile[Prof.KEY],finished.profile[Prof.KEY]),"actual source tool upgrade candidate retains same UID, does not grant profession XP")
	var altered=finished.profile.duplicate(true);altered[Prof.KEY].events[-1][13]+=1
	ck(raw.profession.inspect(altered).is_empty() and not raw.eligibility(altered,"121","bamboo/30,30/121",now+7).ok,"tampered profession total/rank fails closed in strict mode")
	put_({"strict_tool_level":false,"threshold_divisor":1,"xp_per_unit":1})
	raw=Raw.new();raw.prepare(source,true)
	ck(raw.profession.status(higher.profile,"4001").rank==2 and raw.profession.status(higher.profile,"4001").xp==1000,"restoring unscaled thresholds does not revoke earned rank or rewrite old XP")
	var legacy_empty=raw.process_cargo(legacy,now+7)
	ck(legacy_empty.ok and not legacy_empty.profile.has(Prof.KEY) and raw.upgrade_quote(legacy_empty.profile,"811","level").ok,"old actual advanced pick kept after compatibility processing, no retroactive occupation")
	# Explicit synthetic candidate-only fast policy to establish a source-valid
	# maximum-level branch; never claim this is a player's earned high rank.
	put_({"strict_tool_level":true,"xp_per_unit":10000,"threshold_divisor":100000})
	raw=Raw.new();raw.prepare(source,true)
	var maxfirst=raw.gather(high,"121","bamboo/14,23/121",now+8)
	var maxsecond=raw.gather(maxfirst.profile,"120","bamboo/15,23/120",now+9) if maxfirst.ok else {}
	var maxthird=raw.gather(maxsecond.profile,"110","bamboo/16,23/110",now+10) if maxsecond.get("ok",false) else {}
	ck(maxthird.get("ok",false) and raw.profession.status(maxsecond.profile,"4001").rank==10 and Compare.same_data(maxthird.profile[Prof.KEY],maxsecond.profile[Prof.KEY]) and raw.ledger(maxthird.profile).cargo.get("110",0)==500,"max-rank synthetic candidate continues actual source material without new profession XP or consuming an extra ledger slot")
	var u={"enabled":false,"strict_tool_level":true};put_(u)
	raw=Raw.new();raw.prepare(source,true)
	ck(not raw.eligibility(high,"121","bamboo/6,5/121",now+8).ok,"malformed enabled/strict combination no silent fallback")
	ck(FileAccess.get_sha256(hf)==hhash and FileAccess.get_sha256(lf)==lhash and FileAccess.get_sha256(cf)==chash,"all actual predecessor files untouched")
	print("HARVEST_PROFESSION_GUARD ",JSON.stringify({"checks":n,"errors":errors,"actual_source_rows":20,"fixture_candidate_only":true,"durable_player_writes":0}));quit(0 if errors.is_empty() else 1)
