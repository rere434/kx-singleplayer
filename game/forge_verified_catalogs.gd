extends RefCounted
## A new UI service can borrow parsed facts, not another character's mutable
## transaction, receipt, lock, model, or visual service. Never used at payment.
static func tables(to,from,keys:Array)->void:
	for k in keys:to.set(k,from.get(k).duplicate(true))
static func armor_rows(to,from,root:String)->bool:
	if from==null or from.get_script()!=to.get_script() or from.root!=root or not from.current(true):return false
	# The shared rows can already include upgraded variants. Seed with only the
	# actual white merchant IDs; caller independently attaches its verified tiers.
	var plain={}
	for id in from.ids:
		if not from.rows.has(id):return false
		plain[id]=from.rows[id].duplicate(true)
	if plain.is_empty():return false
	to.root=root;to.rows=plain;to.ids=from.ids.duplicate();to.sources=from.sources.duplicate(true);to.grade_source=null;to.error=""
	return true
static func quality(to,from,root:String)->bool:
	if from==null or from.source!=root or not from.current(true):return false
	var a=from.armor_grade
	if a==null or a.root!=root or not a.current(true):return false
	to.source=root;to.error=""
	tables(to,from,["snapshots","items","edges","converted","conversion_bases","advanced_items","advanced_edges","advanced_levels","level_stone","gem"])
	to.armor_grade.root=root;tables(to.armor_grade,a,["files","items","edges","advanced_items","advanced_edges","advanced_levels","stone","review_settings","reviewed_exceptions"])
	# This forge never uses Quality.weapon_grade; the active weapon proves its
	# actual ordinary and upgraded sources as a separate consumer below.
	return true
static func weapon(to,socket,root:String)->bool:
	if socket==null or socket.root!=root or not socket.current(true):return false
	var w=socket.weapon_source
	if w==null or w.root!=root or not w.current(true) or w.grade_source==null or w.grade_source.root!=root or not w.grade_source.current(true):return false
	to.root=root;to.error="";to.service=null;to.key=[]
	tables(to,w,["files","rows","grade_rows","advanced_rows"])
	to.grade_source.root=root
	tables(to.grade_source,w.grade_source,["files","rows","edges","advanced_rows","advanced_edges","advanced_levels","proficiency"])
	return true

## Original transfer guards below revalidate both source and destination again at
## quote and pay. Where the prepared catalog lacks either endpoint, fall back to
## the independent loader; a formerly partial source cannot mask new files.
static func transfer_facts(book,path:String,p:Dictionary,src:String,dst:String,cache:Dictionary,state)->void:
	if book==null:return
	if cache.get("root","")!=path:cache.clear();cache.root=path
	var piece=state.record(p,src);if piece.is_empty():return
	var needed=[]
	if int(piece.get("rank",0))>0 or int(piece.get("points",0))>0:needed.append(["res://game/addition_source.gd",book.addition_source])
	if piece.has("socket"):needed.append(["res://game/socket_source.gd",book.socket_source])
	if piece.has("wear"):needed.append(["res://game/durability_source.gd",book.wear_source])
	for t in needed:
		var obj=t[1];var key=str(t[0])
		# Pin the initially admitted proof for this window. Do not rebase it on
		# changed original bytes between quote and commit; the consumer will
		# recheck the old deep stamps on both endpoints for each actual operation.
		if cache.has(key):continue
		var fits=obj!=null and obj.root==path and obj.quality.source==path and obj.current(true)
		if fits:
			if key.ends_with("/addition_source.gd"):
				fits=obj.armor.armor.root==path and obj.armor.robe.root==path and obj.weapons.root==path and obj.weapons.grade_source.root==path
			else:
				fits=obj.belt_source.root==path and obj.robe_source.root==path and obj.weapon_source.root==path and obj.weapon_source.grade_source.root==path
		fits=fits and obj.quality.armor_grade.root==path and obj.item_current(src,true) and obj.item_current(dst,true)
		if fits:cache[key]=obj
