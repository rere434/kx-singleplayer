extends "res://tests/main_hand_quality_guard.gd"
func cf(s,p,op:String,id:String,w:Callable)->bool:
	var q=s.quote(p,op,"",id);return q.ok and s.commit(p,q.token,w).ok
func run():
	var h=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-gem-fusion-guard-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not external.is_absolute_path():quit(2);return
	var s=Socket.new();if not s.setup(external):printerr(s.facts.error);quit(3);return
	var total=0
	for gem in State.gem_ids():
		var item=s.facts.gem_catalog.get(gem,{});var recipe=s.facts.fusion_recipe(gem)
		if item.get("live",false) and int(item.rank)<3:
			total+=1
			ck(not recipe.is_empty() and recipe.kind==item.kind and recipe.output==str(int(gem)+1) and recipe.quantity==(10 if int(item.rank)==1 else 30),"original exact same kind/rank fusion "+gem)
		else:ck(recipe.is_empty(),"unimplemented or highest quality does not fuse "+gem)
	ck(total==14 and s.facts.gem_catalog.size()==21,"seven native families fourteen routes, all seven original group entries")
	ck(s.facts.fusion_recipe(State.BLOOD).is_empty() and s.facts.fusion_recipe(Proof.STONE).is_empty(),"white jade and blood stones are not fusion inputs")
	var b=Book.new();b.setup();b.load_accessories(external);b.load_quality(external);b.load_sockets(external);b.load_durability(external)
	var role=Role.new();role.load_local(external);var p=role.candidate(Growth.new().setup(b),1,0,"合石","adventure").profile
	p.gold=10000;p.level=30;p.wins=10;p.inventory["121000"]=1;p.equipment_slots={"wrist":"121000"}
	var w=func(_p):return {"ok":true}
	var failed=func(_p):return {"ok":false}
	var lo=State.MANA_GEM;var mid="8001020";var hi="8001021"
	# Keep an actual low gem physically in an existing socket, not in material stock.
	ck(transact(s,p,"buy_drill","",w) and transact(s,p,"open","121000",w) and transact(s,p,"buy_gem","",w,lo) and transact(s,p,"inlay","121000",w,lo),"true first socket with low gem")
	var marker=State.record(p,"121000").duplicate(true);var bare=Sim.new().setup(b);bare.start(p,91)
	ck(transact(s,p,"buy_gem","",w,"8001016") and transact(s,p,"buy_gem","",w,mid),"legitimate unrelated speed and already held mid item")
	for i in 9:ck(transact(s,p,"buy_gem","",w,lo),"actual low purchase "+str(i))
	var a=State.inspect(p)
	ck(State.socket_quantity(State.socket_supply(a),lo)==9 and not s.quote(p,"fuse","",lo).ok and not s.quote(p,"fuse").ok,"9 material low + one inserted is not 10; no default unchosen fusion")
	var fake=p.duplicate(true);fake.inventory[lo]=10
	ck(not s.quote(fake,"fuse","",lo).ok,"uncertified material counts never fuse")
	var q=s.quote(p,"buy_fusion_input","",lo);var old=p.duplicate(true)
	ck(q.ok and q.produce==1 and q.cost==24 and not s.commit(p,q.token,failed).ok and p==old,"exact one missing only; failed bulk acquisition atomic")
	ck(cf(s,p,"buy_fusion_input",lo,w) and p.inventory[lo]==10 and not s.quote(p,"buy_fusion_input","",lo).ok,"buy only missing, no automatic conversion")
	q=s.quote(p,"fuse","",lo);old=p.duplicate(true)
	ck(q.ok and q.consume==10 and q.produce==1 and q.result_item==mid and q.cost==0 and not s.commit(p,q.token,failed).ok and p==old,"preview original recipe and failed write stock intact")
	q=s.quote(p,"fuse","",lo);s.cancel();ck(not s.commit(p,q.token,w).ok and p==old,"cancel prevents consumption")
	q=s.quote(p,"fuse","",lo);var cash=int(p.gold)
	ck(q.ok and s.commit(p,q.token,w).ok and not p.inventory.has(lo) and p.inventory[mid]==2 and p.inventory["8001016"]==1 and p.gold==cash and State.record(p,"121000")==marker,"10 material low exactly creates one mid while inserted low remains")
	var after=p.duplicate(true);ck(not s.commit(p,q.token,w).ok and p==after,"no replay duplicate result")
	var got=Sim.new().setup(b);got.start(p,91);ck(got.units.hero1.max_mp==bare.units.hero1.max_mp,"loose fused stones do not grant stats before actual installation")
	# Exact shortage purchase uses 28 mid already having two; no arbitrary mixed input.
	q=s.quote(p,"buy_fusion_input","",mid);ck(q.ok and q.produce==28 and q.cost==28*56 and s.commit(p,q.token,w).ok and p.inventory[mid]==30,"exact 30 mid material stock via real purchase")
	old=p.duplicate(true);q=s.quote(p,"fuse","",mid)
	put(Socket.LOCAL,'{"fusion_silver":7,"allow_direct_high_tiers":false}'.to_utf8_buffer())
	ck(q.ok and not s.commit(p,q.token,w).ok and p==old,"changed policy invalidates old quote")
	ck(s.setup(external,b.socket_source) and not s.quote(p,"buy_gem","","8001021").ok and not s.quote(p,"buy_fusion_input","",mid).ok,"config disables optional direct high-tier stock without deleting existing mid")
	q=s.quote(p,"fuse","",mid);cash=int(p.gold)
	ck(q.ok and q.consume==30 and q.result_item==hi and q.cost==7 and s.commit(p,q.token,w).ok and not p.inventory.has(mid) and p.inventory[hi]==1 and p.gold==cash-7 and State.record(p,"121000")==marker,"30 original same mid->1 high, configured separate fee, no change to socket")
	ck(not s.quote(p,"fuse","",hi).ok and transact(s,p,"replace","121000",w,hi) and State.record(p,"121000").uid==marker.uid and State.record(p,"121000").socket.gem==hi and not p.inventory.has(hi),"fused actual high target is a valid native stone for same UID replace")
	var boosted=Sim.new().setup(b);boosted.start(p,91)
	ck(boosted.units.hero1.max_mp==bare.units.hero1.max_mp+250 and boosted.units.hero2.max_mp==bare.units.hero2.max_mp,"actual low replaced by actual +500 high, only owner +250 difference")
	var invalid=p.duplicate(true);var ledger=State.inspect(invalid);var supply=State.socket_supply(ledger)
	State.supply_set(supply,lo,10);State.supply_set(supply,mid,999999);ledger[State.SUPPLY]=supply;invalid.inventory[lo]=10;invalid.inventory[mid]=999999
	ck(not s.quote(invalid,"fuse","",lo).ok,"full output stock refuses consumption")
	invalid=p.duplicate(true);invalid.item_locks={"unknown":true};ck(not s.quote(invalid,"buy_fusion_input","",lo).ok,"unknown bound stock cannot be consumed or supplemented")
	# Temporary actual original source only; commit rejects a changed source.
	var src=ProjectSettings.globalize_path("user://fusion_source");var rels={}
	for rel in preload("res://game/socket_source.gd").FILES+Proof.FILES:rels["/".join(rel)]=true
	for rel in rels:
		var path=src.path_join(rel);DirAccess.make_dir_recursive_absolute(path.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),path)==OK,"copy only permitted original data fixture "+rel)
	var altered=Socket.new()
	if not altered.setup(src):ck(false,altered.facts.error);finish_fusion(total);return
	ck(cf(altered,p,"buy_fusion_input","8001016",w),"real missing speed stones for source stale test")
	q=altered.quote(p,"fuse","","8001016");old=p.duplicate(true)
	var table=src.path_join("ini/sdb_tsv/ItemType.tsv");var bytes=FileAccess.get_file_as_bytes(table)
	put(table,bytes+"\n".to_utf8_buffer())
	ck(q.ok and not altered.commit(p,q.token,w).ok and p==old,"deep source change blocks fusion, old counts and equipment untouched")
	put(table,bytes);ck(altered.setup(src) and cf(altered,p,"fuse","8001016",w) and p.inventory["8001017"]==1,"restored original real source can complete once")
	finish_fusion(total)
func finish_fusion(total:int):
	print("GEM_FUSION_GUARD ",JSON.stringify({"checks":n,"errors":errors,"live_recipes":total}));quit(0 if errors.is_empty() else 1)
