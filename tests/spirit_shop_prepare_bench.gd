extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
func _initialize():call_deferred("run")
func timed(model,src:String,b)->Dictionary:
	b.refine_source=preload("res://game/equipment_refine_source.gd").new();b.refine_source.root=src
	var t=Time.get_ticks_usec();var ok=model.prepare(src,true,b);var elapsed=Time.get_ticks_usec()-t
	var counts={};var routes={};var candidates=0;var socket_total=0;var socket_ids=0
	for id in model.goods:
		var r=model.goods[id]
		var route=str(r.route);routes[id]=[route,r.price,r.stack];counts[route]=int(counts.get(route,0))+1
		if r.price<1 or int(r.uAmountLimit)!=1 or int(r.usRequiredLevel)!=0 or int(r.ucRequiredSex)!=0 or int(r.ucRequiredProfession)!=0 or int(r.unReqStatus)!=0:continue
		candidates+=1
		if route in ["","socket"]:socket_total+=1
		if model.socket.facts.materials.has(id):socket_ids+=1
	return {"ok":ok,"us":elapsed,"reused_socket":is_same(model.socket.facts,b.socket_source),"goods":model.goods.size(),"categories":model.categories.size(),"counts":counts,"candidates":candidates,"previous_socket_checks":socket_total,"real_socket_material_candidates":socket_ids,"routes":routes,"why":model.why}
func run():
	if not OS.get_environment("HOME").get_file().begins_with("kx-mall-bench-"):quit(2);return
	var src="";var legacy_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--legacy="):legacy_path=a.trim_prefix("--legacy=")
	var b=Book.new();b.setup();var t=Time.get_ticks_usec()
	var checks=[b.load_accessories(src).ok,b.load_quality(src).ok,b.load_additions(src),b.load_sockets(src)]
	print("MALL_BOOK_PREP ",JSON.stringify({"checks":checks,"us":Time.get_ticks_usec()-t}))
	if checks.has(false):quit(1);return
	var after={};var before={}
	if legacy_path!="":
		before=timed(load(legacy_path).new(),src,b)
		var brief=before.duplicate();brief.erase("routes");print("MALL_OLD ",JSON.stringify(brief))
	after=timed(Mall.new(),src,b)
	var details=after.duplicate();details.erase("routes");print("MALL_CURRENT ",JSON.stringify(details))
	var same=before.is_empty() or (before.ok and before.routes==after.routes and after.goods==before.goods and after.categories==before.categories)
	print("MALL_BENCH ",JSON.stringify({"same_goods_prices_routes":same,"old_us":before.get("us",-1),"new_us":after.us}))
	quit(0 if after.ok and same else 1)
