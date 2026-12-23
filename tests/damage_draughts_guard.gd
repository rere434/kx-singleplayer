extends SceneTree
## Independent guard, controlled unit fixtures and detached old actual QA profile.
const V=preload("res://game/vital_draughts.gd")
const A=preload("res://game/alchemy.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const OUT=["1100035","1100036","1100037","1100038","1100039"]
const IN=["1100040","1100041","1100042","1100043","1100044"]
var checks=0
var errors=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg);printerr("DAMAGE_GUARD_FAIL ",msg)
func put(path:String,str_:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(str_);f.close()
func unit(id:String,side:String)->Dictionary:
	return {"id":id,"side":side,"hp":3000,"max_hp":3000,"mp":100,"max_mp":100,"atk":100,"def":50,"spd":100,"guard":false}
func marker(u:Dictionary,id:String,t:int):
	var fact=V.FACTS[id]
	if not u.has(V.UNIT):u[V.UNIT]={}
	u[V.UNIT][fact[1]]={"item":id,"amount":fact[2],"at":t,"until":t+1800}
func damages(e:Array,target:String)->int:
	var total=0
	for row in e:
		if row.kind=="damage" and row.target==target:total+=int(row.amount)
	return total
func _initialize():call_deferred("run")
func run():
	var src="";var prev=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--profile="):prev=arg.trim_prefix("--profile=")
	if src=="" or prev=="" or not FileAccess.file_exists(prev):quit(2);return
	var sha=FileAccess.get_sha256(prev);var old=JSON.parse_string(FileAccess.get_file_as_string(prev)).profile
	var b=Birth.new();b.open(src);var v=V.new()
	if not v.load_source(src,b):printerr(v.why);quit(2);return
	var ts=[int(old[V.KEY].last_clock)+2000];var t=int(ts[0]);v.clock=func():return ts[0]
	var yes=func(_c):return {"ok":true}
	ck(v.items.size()==25 and v.cfg.damage_bonus_duration_seconds==1800 and v.cfg.damage_reduce_duration_seconds==1800,"all direct records plus old fifteen, default duration independent")
	for id in OUT+IN:
		var p=old.duplicate(true);p.inventory[id]=1;var q=v.quote(p,"hero",id);var saved=p.duplicate(true)
		ck(q.ok and not v.commit(p,q.token,func(_x):return {"ok":false}).ok and p==saved,"write error does not issue status or consume "+id)
		q=v.quote(p,"hero",id)
		if not ck(q.ok and v.commit(p,q.token,yes).ok and not p.inventory.has(id),"retained item consumed exactly once "+id):continue
		var u=unit("hero1","ally");var foe=unit("enemy1","enemy");var base=u.duplicate(true)
		var active=v.active_records(p,"hero",t);V.apply_unit(u,active,t);V.apply_unit(u,active,t)
		var fact=V.FACTS[id];var out=id in OUT
		var delta=V.direct_damage(u,foe,1000) if out else V.direct_damage(foe,u,1000)
		ck(delta==1000+(10 if out else -10)*fact[2] and u.hp==base.hp and u.mp==base.mp and u.atk==base.atk and u.def==base.def and u.spd==base.spd and u.max_hp==base.max_hp,"exact percent marker only, doesn't reapply twice "+id)
		ck(V.direct_damage(u,unit("pet1","ally"),1000)==1000 and V.direct_damage(u,foe,0)==0 and V.direct_damage(foe,u,1)==1,"no same-side, zero event or fabricated lost final 1hp")
		V.expire_unit(u,t+1799);ck(u.has(V.UNIT),"still active until exact deadline")
		V.expire_unit(u,t+1800);V.expire_unit(u,t+1800)
		ck(u==base and V.direct_damage(u,foe,1000)==1000 and V.direct_damage(foe,u,1000)==1000,"expiry only marker, actual stat invariant "+id)
	# Guard exact pipeline using controlled unit fixtures, not actual player losses.
	var book=Book.new();book.setup();var sim=Sim.new().setup(book);sim._v=book.values
	var attacker=unit("hero1","ally");var enemy=unit("enemy1","enemy")
	marker(attacker,"1100039",t);marker(enemy,"1100044",t)
	sim.units={"hero1":attacker,"enemy1":enemy}
	var e=[];sim._apply(e,attacker,enemy,"attack",1000,3)
	ck(damages(e,"enemy1")==1050 and enemy.hp==1950 and e.filter(func(x):return x.kind=="damage").size()==3,"same direct total boosted once then split into actual three hits; enemy unowned marker ignored")
	var foe=unit("enemy1","enemy");var owner=unit("hero1","ally");marker(owner,"1100044",t);owner.socket_reduce_pct=10;sim.units={"enemy1":foe,"hero1":owner};e=[]
	sim._apply(e,foe,owner,"attack",1000,3)
	ck(damages(e,"hero1")==855 and owner.hp==2145,"incoming 5% once then preserved separate 10% socket multiplier, exact sum")
	# Guardian allocation: existing final target loss is split once; redirected loss not scaled a second time.
	owner=unit("hero1","ally");var pet=unit("pet1","ally");pet.native_guard_id="6199150";marker(owner,"1100044",t);marker(pet,"1100044",t)
	book.native_traits.guardian.values={"share_percent":50,"scope":"basic_only","pet_guard":"owner_only"}
	sim.units={"enemy1":foe,"hero1":owner,"pet1":pet};e=[];sim._apply(e,foe,owner,"attack",1000)
	ck(damages(e,"hero1")==475 and damages(e,"pet1")==475 and owner.hp==2525 and pet.hp==2525,"selected target 5% applied before existing50% split; no repeated recipient reduction on transferred damage")
	# Local final cap is not inside this function. Integration must leave its cap after this helper.
	ck(mini(7000,V.direct_damage(attacker,enemy,6990))==7000,"configured final cap remains exact when applied after added layer (guard-only, not actual blood-poison skill)")
	# Existing real engine bleed tick intentionally never calls new direct multiplier.
	var p=old.duplicate(true);p.erase(V.KEY);sim.start(p,33);var victim=sim.units.hero1;var oldhp=int(victim.hp)
	marker(victim,"1100044",t);victim.bleed=1;victim.bleed_power=123;victim.bleed_from="enemy1"
	sim.pos=sim.order.find("hero1")-1;e=[];sim._advance(e)
	var bleed=e.filter(func(x):return x.kind=="bleed")
	ck(not bleed.is_empty() and int(bleed[0].amount)==123 and victim.hp==oldhp-123,"existing derived periodic bleed does not get a second mitigation")
	# Real old-profile identity and cross-group coexistence (controlled inventories only).
	var qprofile=old.duplicate(true);qprofile.inventory["1100039"]=1;qprofile.inventory["1100044"]=1;qprofile.inventory["1100025"]=1;qprofile.inventory["1100045"]=1
	for id in ["1100039","1100044","1100025","1100045"]:
		var q=v.quote(qprofile,"hero",id)
		ck(q.ok and v.commit(qprofile,q.token,yes).ok,"separate active slot "+id)
	ck(qprofile[V.KEY].targets.hero.size()==4,"outgoing, incoming, HP, speed can coexist without overwrite")
	var low=qprofile.duplicate(true);low.inventory["1100035"]=1;low.inventory["1100040"]=1;var frozen=low.duplicate(true)
	ck(not v.quote(low,"hero","1100035").ok and not v.quote(low,"hero","1100040").ok and low==frozen,"stronger active groups independently block weaker")
	var q=v.quote(low,"pet/hatched_1","1100035")
	ck(q.ok and v.commit(low,q.token,yes).ok and v.active_records(low,"pet/hatched_1",t).outgoing_damage_pct.amount==1,"real prior pet UID own independent outgoing group")
	q=v.quote(low,"yuan","1100040")
	ck(q.ok and v.commit(low,q.token,yes).ok and v.active_records(low,"yuan",t).incoming_reduce_pct.amount==1,"real prior own Yuan distinct reduction")
	put(V.LOCAL,'{"damage_bonus_enabled":false}')
	var snap=v.battle_snapshot(qprofile)
	ck(snap.hero.has("incoming_reduce_pct") and snap.hero.has("max_hp") and snap.hero.has("spd") and not snap.hero.has("outgoing_damage_pct"),"live independent disable suppresses only attack group despite previously loaded service")
	var a=A.new();ck(a.load_local(src,"","").ok and a.recipes.size()==74 and not a.recipes.has("10801") and a.recipes.has("10905"),"off only blocks five outgoing recipes, previous29+incoming+sleep survive")
	put(V.LOCAL,'{"damage_bonus_duration_seconds":2,"damage_reduce_duration_seconds":3}')
	var short=V.new();short.load_source(src,b);short.clock=v.clock
	ck(short.active_records(qprofile,"hero",t).outgoing_damage_pct.until==t+1800 and short.active_records(qprofile,"hero",t).incoming_reduce_pct.until==t+1800,"reconfig later doesn't re-time older two paid states")
	var fixture=DirAccess.create_temp("kx-damage-source-");fixture.make_dir_recursive("ini/sdb_tsv")
	var path=fixture.get_current_dir().path_join("ini/sdb_tsv/ItemType.tsv");var text=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var lines=[]
	for line in text.split("\n"):lines.append(line.replace("增加1%的伤害","增加6%的伤害") if line.begins_with("1100035\t") else line)
	put(path,"\n".join(lines));DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),fixture.get_current_dir().path_join("ini/PrescriptionType.ini"))
	DirAccess.copy_absolute(src.path_join("version.dat"),fixture.get_current_dir().path_join("version.dat"))
	ck(a.load_local(fixture.get_current_dir(),"","").ok and a.recipes.size()==74 and not a.recipes.has("10805") and a.recipes.has("10905"),"wrong native numeric type/value refuses whole affected chain, not unrelated families")
	ck(FileAccess.get_sha256(prev)==sha,"old actual QA file remains unchanged")
	print("DAMAGE_DRAUGHTS_GUARD ",JSON.stringify({"checks":checks,"errors":errors,"prior_sha256":sha}));quit(0 if errors.is_empty() else 1)
