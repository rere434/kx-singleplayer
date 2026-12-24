extends SceneTree
const Smith=preload("res://game/addition_smith.gd")
const State=preload("res://game/addition_state.gd")
const Donor=preload("res://game/addition_donor.gd")
func _initialize():run.call_deferred()
func run():
	var h=OS.get_environment("HOME").simplify_path();var slot="user://slot-01.json";var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var errors=[]
	if not h.get_file().begins_with("kx-donor-host-") or not ProjectSettings.globalize_path(slot).begins_with(h+"/") or not FileAccess.file_exists(slot):quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile;var smith=Smith.new()
	if p.wins!=26 or p.gold!=1159 or not smith.setup(external):quit(2);return
	# Test-only profile copies; no writer, no grants to the actual saved record.
	var main="110023";var donor="110010";var q=p.duplicate(true);var ledger=q[State.KEY];ledger.pieces[donor]={"uid":int(ledger.next),"rank":3,"points":7};ledger.next=int(ledger.next)+1
	var cfg=smith.policy.duplicate(true);var r=smith.preview(q,"donor",main,0,donor)
	if not r.ok or r.points_added!=187 or r.piece.rank!=3 or r.piece.points!=127:errors.append("new default actual source transfer")
	cfg.donor_historical_rank_limit=true
	if Donor.preview(q,main,donor,cfg,smith.facts).code!="historical_rank":errors.append("optional 2007/09 rank guard")
	cfg.donor_historical_rank_limit=false;cfg.donor_silver=1200
	if Donor.preview(q,main,donor,cfg,smith.facts).code!="money":errors.append("configurable fee guard")
	cfg.donor_silver=9
	if Donor.preview(q,main,donor,cfg,smith.facts).get("fee")!=9:errors.append("configurable fee quote")
	cfg.max_rank=3
	if Donor.preview(q,main,donor,cfg,smith.facts).code!="cap":errors.append("no physical donor overflow")
	cfg.max_rank=12;cfg.donor_enabled=false
	if Donor.preview(q,main,donor,cfg,smith.facts).code!="disabled":errors.append("configurable enable guard")
	cfg.donor_enabled=true;var top="110014";q.inventory[top]=1;ledger.pieces[top]=ledger.pieces[donor];ledger.pieces.erase(donor)
	if Donor.preview(q,main,top,cfg,smith.facts).code!="valuable":errors.append("default precious material lock")
	cfg.donor_allow_top_quality=true
	if not Donor.preview(q,main,top,cfg,smith.facts).ok:errors.append("explicit precious opt-in")
	print("EQUIPMENT_DONOR_POLICY_PROBE ",JSON.stringify({"checks":8,"errors":errors,"readonly":true}));quit(0 if errors.is_empty() else 1)
