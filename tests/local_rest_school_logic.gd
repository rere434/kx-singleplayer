extends "res://tests/school_assistance_logic.gd"
const Rest=preload("res://game/local_rest.gd")
func activated(rest,p:Dictionary)->Dictionary:
	# Explicit fixed-time ledger fixture; full actual 30s tested by local_rest_host.
	var n=p.duplicate(true);var t=Rest.now();var d=rest.ledger(n)
	d.state="finished";d.nonce="a".repeat(64);d.last=t-1;d.started_at=t-31;d.completed_at=t-1;d.active_until=t+299;d.next_allowed=t+7199;d.bonus_pct=100
	n[Rest.KEY]=d;return n
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-assistance-logic-"),"isolated genuine school tests"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"native school combat records"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var m=b.combat_school_advanced[1];var p=role.candidate(g,1,0,"天机修行者","adventure").profile;p.level=40;p.gold=10000
	for id in m.BASE_COURSES[1]+Aid.COURSES[1]:
		if not ck(learn(m,p,id),"learn "+id):finish();return
	var rest=Rest.new()
	if not ck(rest.prepare(src),"real original rest metadata"):finish();return
	var s=Sim.new().setup(b);s.start(p,33)
	if not ck(victory(s,["100001"]),"real actual sword formation ordinary victory"):finish();return
	var snap=s.snapshot();var active=activated(rest,p);var prior=p.duplicate(true)
	var base=g.claim_reward(prior,snap,true);var result_=g.claim_reward(active,snap,true)
	if not ck(base.ok and result_.ok and base.xp==46 and result_.xp==92 and result_.rest_bonus_xp==46 and result_.gold==base.gold and result_.pet_xp_awarded==base.pet_xp_awarded,"Tianji +2% yields46 first, then rest doubles only hero46→92"):finish();return
	evidence.tianji=[base.xp,result_.xp,result_.rest_bonus_xp]
	var breeder=activated(rest,p)
	if not ck(Brewer.change(breeder,true,func(_x):return {"ok":true}).ok,"real breeder enabled"):finish();return
	var div=g.claim_reward(breeder,snap,true)
	ck(div.ok and div.xp==0 and div.breeder_xp==46 and div.rest_bonus_xp==0,"Tianji46 → exclusive breeder, no rest multiplication")
	var infant=activated(rest,p);infant.level=70
	var q=Infant.quote(infant,src)
	if not ck(q.ok and Infant.commit(infant,src,q,func(_x):return {"ok":true}).ok,"actual source Yuan record"):finish();return
	s.start(infant,33)
	if not ck(s.enable_yuanying(infant,src) and victory(s,["100001"]),"real victory with Yuan route"):finish();return
	var ysnap=s.snapshot();var alternative=infant.duplicate(true);alternative[Rest.KEY].yuan_share=true
	var split_=g.claim_reward(infant,ysnap,true);var expanded=g.claim_reward(alternative,ysnap,true)
	ck(split_.ok and expanded.ok and split_.rest_bonus_xp==0 and expanded.xp==split_.xp*2 and expanded.yuan_xp==split_.yuan_xp and expanded.rest_bonus_xp==split_.xp,"default Yuan unchanged; explicit setting only doubles split hero share")
	evidence.yuan={"base_hero":split_.xp,"base_yuan":split_.yuan_xp,"opt_hero":expanded.xp,"opt_yuan":expanded.yuan_xp}
	finish()
