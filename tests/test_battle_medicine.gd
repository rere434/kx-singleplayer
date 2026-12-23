extends SceneTree
const M=preload("res://game/battle_medicine.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const G=preload("res://game/progression.gd")
var count=0
var fails=[]
var evidence=[]
func ck(v:bool,case_:String)->bool:
	count+=1
	if not v:fails.append(case_);printerr("MEDICINE_FAIL ",case_)
	return v
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func fixture()->String:
	var s="uID\tszName\tucUseRule\tuIDAction\tstrTypeDesc\tstrDesc\tunAttrValueAdd_0\tunAttrValueAdd_1\tuAmountLimit\tusRequiredLevel\tucRequiredSex\tucRequiredProfession\tunReqStatus\n"
	for id in M.FACTS:
		var fact=M.FACTS[id]
		s+=("%s\t%s\t2\t0\t丹药\t测试：战斗内\t%d\t%d\t1\t0\t0\t0\t0\n"%[id,fact[0],fact[2] if fact[1]=="hp" else 0,fact[2] if fact[1]=="mp" else 0])
	return s
func run_input(src:String,kind:String):
	var m=M.new();if not ck(m.load_source(src,""),kind+" load "+m.why):return
	var book=B.new();book.setup();var g=G.new().setup(book);var sim=S.new().setup(book);var p=g.new_profile()
	var dur={};var calls=[0];var good=func(x):dur.data=JSON.parse_string(JSON.stringify(x));calls[0]+=1;return {"ok":true}
	var fail=func(_x):return {"ok":false}
	var clean=p.duplicate(true)
	ck(not m.claim(p,src,true,good).ok and p==clean,kind+" no opening gift")
	p.wins=1;ck(not m.eligible(p),kind+" no receipt no gift");p.wins=0
	sim.start(p,33)
	while sim.result=="":sim.auto_step()
	if not ck(sim.result=="win" and g.claim_reward(p,sim.snapshot()).ok,kind+" genuine win"):return
	clean=p.duplicate(true)
	for permit in [false,true]:
		ck(not m.claim(p,src,permit,fail).ok and p==clean,kind+" rejected bundle "+str(permit))
	ck(not m.claim(p,src+"/other",true,good).ok and p==clean,kind+" root mismatch")
	ck(m.claim(p,src,true,good).ok and m._valid(p) and p[M.KEY].kit and dur.data[M.KEY].kit,kind+" genuine persisted bundle")
	var gold=p.gold;var exp=p.xp;var wins=p.wins
	ck(not m.claim(p,src,true,good).ok and calls[0]==1,kind+" one-time")
	for id in M.FACTS:ck(int(p.inventory.get(id,0))==(1 if id in M.KIT_IDS else 0),kind+" only old free stock "+id)
	for id in M.KIT_IDS:
		sim.start(p,47);var who="hero1" if id in ["1100000","1100007"] else "hero2";sim.actor=who;sim.pos=sim.order.find(who)
		var fact=M.FACTS[id];var field=fact[1];var tok=m.turn_key(sim);var u=sim.units[who];var max_=int(u["max_"+field])
		ck(not m.preview(p,sim,id,who,tok,src,true).ok,kind+" full cap wastes none "+id)
		var delta=mini(19,max_-1);u[field]=max_-delta
		var ps=p.duplicate(true);var bs=sim.snapshot();var pc=calls[0]
		for target in ["pet1","enemy1","hero2" if who=="hero1" else "hero1"]:
			ck(not m.use(p,sim,id,target,tok,src,true,good).ok,kind+" cannot target "+target+" "+id)
		for wrong in ["potion",""]:
			ck(not m.use(p,sim,wrong,who,tok,src,true,good).ok,kind+" unknown item "+wrong+" "+id)
		ck(not m.use(p,sim,id,who,tok+"stale",src,true,good).ok and not m.use(p,sim,id,who,tok,src,false,good).ok,kind+" stale or rehearsal "+id)
		u.sleep=1;ck(not m.use(p,sim,id,who,tok,src,true,good).ok,kind+" control");u.sleep=0
		var oldhp=u.hp;u.hp=0;ck(not m.use(p,sim,id,who,tok,src,true,good).ok,kind+" cannot revive");u.hp=oldhp
		ck(not m.use(p,sim,id,who,tok,src,true,fail).ok and sim.snapshot()==bs and p==ps and calls[0]==pc,kind+" durable write error no turn/stat/inventory change")
		var plan=m.preview(p,sim,id,who,tok,src,true);ck(plan.ok and plan.gain==delta and plan.nominal==fact[2],kind+" exact capped preview "+id)
		var out=m.use(p,sim,id,who,tok,src,true,good)
		ck(out.ok and out.actual==delta and u[field]==max_ and m.turn_key(sim)!=tok and calls[0]==pc+1 and not p.inventory.has(id),kind+" heal and spend one action and item "+id)
		ck(out.events[0].kind==("heal" if field=="hp" else "mana_recover") and out.events[0].amount==delta,kind+" actual event "+id)
		ck(not m.use(p,sim,id,who,tok,src,true,good).ok and dur.data[M.KEY].last_turn==tok and not dur.data.inventory.has(id),kind+" durable one-use receipt "+id)
		p=dur.data.duplicate(true)
	ck(p.gold==gold and p.wins==wins and p.xp==exp,kind+" no unrelated mutation")
	var damaged=p.duplicate(true);damaged[M.KEY]="invalid";ck(not m._valid(damaged) and not m.eligible(damaged),kind+" corrupt state rejected")
	damaged=p.duplicate(true);damaged.inventory["1100000"]=-1;ck(not m._valid(damaged),kind+" negative stock")
	evidence.append({"fixture":kind,"verified_items":m.items.size(),"atomic_writes":calls[0]})
func _initialize():call_deferred("go")
func go():
	var temp=DirAccess.create_temp("kx-med-test-")
	if not temp:quit(1);return
	var path=temp.get_current_dir()
	temp.make_dir_recursive("ini/sdb_tsv");var t=path+"/ini/sdb_tsv/ItemType.tsv";var data=fixture();put(t,data)
	run_input(path,"synthetic")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):run_input(a.trim_prefix("--asset-root="),"real")
	var m=M.new()
	for malformed in [data.get_slice("1100007",0),data+data.get_slice("\n",1)+"\n",data.replace("\t3000\t0\t","\t2999\t0\t"),data.replace("\t2\t0\t丹药","\t1\t0\t丹药"),data.replace("uIDAction","uID"),data.replace("\t0\t0\t0\t0\n","\t1\t0\t0\t0\n")]:
		put(t,malformed);ck(not m.load_source(path,"") and m.items.is_empty(),"source fail closed")
	put(t,data);ck(m.load_source(path,"") and m.available(path,true),"healthy rescan")
	put(t,data+"\n");ck(not m.available(path,true),"source changed after open")
	put(t,data)
	for bad in ['{"enabled":false}','{"bundle_each":0}','{"source_ids":[]}','{"source_ids":["new"]}','{"source_ids":["1100000","1100000"]}','{"action_cost":"none"}','[]']:
		put(path+"/override.json",bad);ck(not m.load_source(path,path+"/override.json") and m.items.is_empty(),"bad override "+bad)
	put(path+"/override.json",'{"source_ids":["1100000"],"bundle_each":3}')
	ck(m.load_source(path,path+"/override.json") and m.items.size()==1 and m.config.bundle_each==3,"bounded subset allowed")
	print("MEDICINE_TEST ",JSON.stringify({"checks":count,"fails":fails,"evidence":evidence}));quit(0 if fails.is_empty() else 1)
