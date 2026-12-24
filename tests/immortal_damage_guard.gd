extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Damage=preload("res://game/school_immortal_damage.gd")
const GP=preload("res://game/god_power.gd")
const Sim=preload("res://game/battle_sim.gd")
const Recovery=preload("res://game/school_recovery.gd")
var passed=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passed+=1
	else:errors.append(s);printerr("IMMORTAL_DAMAGE_FAIL ",s)
	return v
func end():
	print("IMMORTAL_DAMAGE_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(v:Dictionary):
	var f=FileAccess.open(Damage.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func sim_(b,real,src,row,count_:int):
	var s=Sim.new().setup(b);s.start(real,731)
	s._school_rows[row.id]=row.duplicate(true)
	if not ck(s.enable_god_power(real,src),"detached real GP ledger plus controlled skill admission"):return null
	var u=s.units.hero1;s.actor="hero1";s.order.erase("hero1");s.order.push_front("hero1");s.pos=0
	u.mp=2000;u.max_mp=2000
	for i in range(1,count_+1):
		var key="enemy"+str(i)
		if not s.units.has(key):
			var d=s.units.enemy2.duplicate(true);d.id=key;s.units[key]=d
		var v=s.units[key];v.hp=20000;v.max_hp=20000
	return s
func run():
	var src="";var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):path=arg.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(path);var r=JSON.parse_string(bytes.get_string_from_utf8())
	if not ck(r is Dictionary and r.profile is Dictionary,"real earlier actual rank11 archive only as detached controlled GP engine seed"):end();return
	var p=r.profile;var book=Book.new();book.setup()
	if not ck(book.load_school_training(src).ok and GP.authority(p,src).rank==11,"real native sources and genuine first ascent"):end();return
	var zen=book.combat_school_advanced[4];var moon=book.combat_school_advanced[5]
	if not ck(zen.immortal_damage.limit.get(Damage.TIGER)==12 and moon.immortal_damage.limit.get(Damage.RAINBOW)==0 and moon.rows.get(Damage.RAINBOW,{}).is_empty() and moon.immortal_damage.gap[Damage.RAINBOW].contains("燃烧"),"strict twelve white tiger and explicit contradictory rainbow lock"):print("DAMAGE_GAPS ",zen.immortal_damage.gap," ",moon.immortal_damage.gap);end();return
	for n in range(1,13):
		var row=zen.rank_row(Damage.TIGER,n)
		if not ck(row.rank==n and row.cost==121 and row.gp_cost==300 and row.required_god_rank==13 and row.percent==Damage.FACT[Damage.TIGER].pct[n-1] and row.max_hp_pct==Damage.FACT[Damage.TIGER].dot[n-1] and row.turns==3 and row.status_group=="NULL" and row.tick_group=="NULL" and row.route_proof.groups.is_empty() and row.route_proof.sounds.is_empty() and row.route_proof.actions.uAtkAction=="607" and GP.binds(Damage.TIGER,row),"true white tiger source "+str(n)):end();return
		ck(zen.current_row(p,Damage.TIGER).is_empty() and Damage.eligible(p,src,row).is_empty(),"real first ascent not original rank13")
		ck(moon.rank_row(Damage.RAINBOW,n).is_empty(),"strict rainbow not admitted even when actual original route available")
	put({"gate_mode":"first_ascension_local","rainbow_mode":"official_direct"})
	ck(zen.rank_row(Damage.TIGER,12).is_empty(),"stale mode source not reused")
	zen.load_source(src);moon.load_source(src)
	if not ck(zen.immortal_damage.limit[Damage.TIGER]==12 and moon.immortal_damage.limit[Damage.RAINBOW]==12,"explicit two validated ordinary chains"):print("DAMAGE_GAPS ",moon.immortal_damage.gap);end();return
	for n in range(1,13):
		var x=moon.rank_row(Damage.RAINBOW,n)
		ck(x.rank==n and x.source_mode=="official_direct" and x.cost==68 and x.gp_cost==300 and x.required_god_rank==11 and x.percent==Damage.FACT[Damage.RAINBOW].pct[n-1] and x.targets==3 and x.target_kind=="self" and x.source_visual_beats==3 and x.route_proof.actions.uAtkAction=="751" and x.route_proof.actions.uHitInterval=="150" and x.route_proof.groups.size()==2 and GP.binds(Damage.RAINBOW,x),"exact explicit current direct arrow "+str(n))
	ck(zen.rank_row(Damage.TIGER,92).is_empty() and moon.rank_row(Damage.RAINBOW,92).is_empty() and moon.rank_row(Damage.RAINBOW,13).is_empty(),"raw 92 is not original paid tree")
	var sk=zen.rank_row(Damage.TIGER,12);var s=sim_(book,p,src,sk,2)
	if s==null:end();return
	var u=s.units.hero1;var v=s.units.enemy1;var mana=int(u.mp);var gp=int(u.god_power);var initial=int(v.hp)
	var z=s.act(Damage.TIGER,v.id);var cast=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==Damage.TIGER);var d=z.get("events",[]).filter(func(e):return e.kind=="damage" and e.skill==Damage.TIGER and e.phase=="initial");var deb=z.get("events",[]).filter(func(e):return e.kind=="debuff" and e.skill==Damage.TIGER)
	if not ck(z.ok and cast.size()==1 and d.size()==1 and deb.size()==1 and cast[0].gp_before==gp and cast[0].gp_after==gp-300 and cast[0].mp_before==mana and cast[0].mp_after==mana-121 and d[0].amount>0 and deb[0].max_hp_pct==18 and deb[0].rank==12 and deb[0].target_body==v.source_appearance and deb[0].source_status_group=="NULL" and Damage.state(v).rank==12,"detached real one-batch initial loss and true rank identity max HP wound"):end();return
	var st=Damage.state(v)
	var held=st.duplicate(true);held.basis="cast_max"
	ck(Damage.wound_raw({"max_hp":16000},held)==3600,"explicit alternative fixed cast maximum rather than current maximum")
	var low=zen.rank_row(Damage.TIGER,1).duplicate(true);low.refresh=false;s._school_rows[Damage.TIGER]=low
	s.actor="hero1";s.pos=s.order.find("hero1");var z2=s.act(Damage.TIGER,v.id)
	var again=z2.get("events",[]).filter(func(x):return x.kind=="debuff" and x.skill==Damage.TIGER)
	ck(z2.ok and again.size()==1 and again[0].attempt_rank==1 and again[0].rank==12 and not again[0].refreshed and Damage.state(v).max_hp_pct==18,"controlled no-refresh stores true previous higher rank rather than replacing source")
	st=Damage.state(v)
	var remaining=int(st.turns);var e=[]
	# Prevent an ordinary target turn/tick already in actual advance from
	# being counted twice: only continue its remaining stored duration.
	if not ck(remaining>=1 and remaining<=3,"remaining actual victim-turn status"):end();return
	v.max_hp=16000
	for n in range(remaining):
		var hp=int(v.hp);var expected=mini(hp,s.core_reduce_damage(v,2880))
		var h=e.size();var died=Damage.tick(s,e,v)
		ck(not died and e.size()==h+1 and e[-1].phase=="tick" and e[-1].amount==expected and hp-v.hp==expected and e[-1].rank==12 and e[-1].source_event_group=="NULL" and e[-1].source_body==u.source_appearance and e[-1].max_hp_basis==16000,"exact current maximum HP 18% victim turn, no fabricated initial repeat")
	ck(Damage.state(v).is_empty() and not Damage.tick(s,e,v),"exact expiration; no fourth tick")
	# Test the actual strict incoming cleanse path with a detached live status.
	v[SupportKey()]= {Damage.TIGER:st.duplicate(true)}
	v[SupportKey()][Damage.TIGER].turns=2
	ck(Damage.TIGER in Recovery.removable(v,true) and Damage.TIGER in Recovery.cleanse(v,true) and Damage.state(v).is_empty(),"native removal clears new independent wound")
	var invalid=held.duplicate(true);invalid.target_body="foreign";invalid.turns=3
	v[SupportKey()]={Damage.TIGER:invalid};var hp0=v.hp
	ck(Damage.state(v).is_empty() and not Damage.tick(s,e,v) and v.hp==hp0 and not v.has(SupportKey()),"foreign body cannot receive inherited periodic state")
	for count_ in [2,6]:
		var row=moon.rank_row(Damage.RAINBOW,12);s=sim_(book,p,src,row,count_)
		if s==null:end();return
		u=s.units.hero1;var before_gp=int(u.god_power);var before={}
		for key in s.units:
			if s.units[key].side=="enemy":before[key]=s.units[key].hp
		if not ck(s.targets(Damage.RAINBOW)==["hero1"],"explicit random activation self only"):end();return
		z=s.act(Damage.RAINBOW,"hero1")
		cast=z.get("events",[]).filter(func(y):return y.kind=="cast" and y.skill==Damage.RAINBOW);d=z.get("events",[]).filter(func(y):return y.kind=="damage" and y.skill==Damage.RAINBOW)
		var count_expected=mini(count_,3)
		if not ck(z.ok and cast.size()==1 and d.size()==count_expected and cast[0].random_enemy_targets.size()==count_expected and cast[0].target_count==count_expected and cast[0].gp_before==before_gp and cast[0].gp_after==before_gp-300 and cast[0].mp_before-cast[0].mp_after==68 and cast[0].source_mode=="official_direct","random actual distinct ≤3, one true cost and no selection padding"):end();return
		var seen={}
		for x in d:
			ck(not seen.has(x.target) and x.target_index>=1 and x.target_index<=3 and cast[0].random_enemy_targets[x.target_index-1]==x.target and x.amount==int(before[x.target])-int(s.units[x.target].hp) and x.rank==12 and x.source_visual_beats==3,"one actual direct HP change per selected enemy, no repeated visual multiplication")
			seen[x.target]=true
		ck(not z.events.any(func(x):return x.kind=="debuff" and x.skill==Damage.RAINBOW) and s.units.values().all(func(x):return x.get(SupportKey(),{}).get(Damage.RAINBOW,{}).is_empty()),"conflicting five-row/DoT never blended")
		ck(GP.reconcile({Damage.RAINBOW:1},300,1) and not GP.reconcile({Damage.RAINBOW:2},300,2),"exact root GP receipt")
	put({});moon.load_source(src);zen.load_source(src)
	ck(moon.rank_row(Damage.RAINBOW,1).is_empty() and zen.rank_row(Damage.TIGER,12).required_god_rank==13,"strict restore current proof")
	ck(FileAccess.get_file_as_bytes(path)==bytes,"actual seed bytes unchanged")
	end()
func SupportKey()->String:return "school_support_status"
