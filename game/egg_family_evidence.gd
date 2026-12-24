extends RefCounted
## Family classification only. No species bounds or battle data are overridden.
const Packs=preload("res://game/egg_package.gd")
const Proof="res://rules/reviewed_egg_families.json"
const Trade="ini/PetBuyPriceInfo.dat"
const Categories=["人形系","野鬼系","海洋系","灵兽系"]
const Catalog=preload("res://game/egg_codex_family.gd")
var catalog=Catalog.new()
var explanations={}
var by_egg={}
var data_path=""
var source_hash=""
var saved_len=-1
var saved_mtime=0
func prepare(model)->bool:
	by_egg={};explanations={};source_hash="";data_path=""
	if model==null or model.births==null or model.births.version!="5670":return false
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(Proof))
	if not manifest is Dictionary or manifest.get("schema")!="kx.egg-family-review/1" or manifest.get("client")!="5670" or not manifest.get("rows") is Dictionary:return false
	var db=Packs.DB.new();db.root_path=model.root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	data_path=db._safe_file(Array(Trade.split("/")));var raw=Packs.Role._read(db,Trade,1024*1024)
	if raw.is_empty() or raw.has(0):return false
	saved_len=raw.size();source_hash=Packs.digest(raw);saved_mtime=FileAccess.get_modified_time(data_path)
	var pairs={};var names={}
	for line in db._decode(raw,db._utf8_probe(raw)).split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not a[0].is_valid_int():continue
		if a.size()!=5 or pairs.has(a[0]):pairs[a[0]]="";continue
		pairs[a[0]]=a[1];names[a[1]]=int(names.get(a[1],0))+1
	var matches={}
	for id in model.births.rows:
		var b=model.births.rows[id];var key=str(b.name)+"|"+signature(b.local_bounds)
		matches[key]=int(matches.get(key,0))+1
	catalog.read(model.births.codex_input)
	for e in model.facts:
		var f=model.facts[e];var id=str(f.type_id);var r=manifest.rows.get(id,{})
		var birth=model.births.rows.get(id,{})
		var card=model.city_rows.get(Packs.GoldEgg.box_for_egg(e),{})
		if not card.is_empty() and card.get("family") in Categories and card.get("egg")==e and card.get("species")==id and not birth.is_empty():
			# Identical source box row states its family; never invent a public UID/PID or require optional web data for that original relation.
			# If an independently validated current local compendium entry disagrees, withhold family placement (old single slot remains usable).
			var peer=catalog.rows.get(f.name,{})
			if catalog.valid and peer.has("family") and peer.get("bounds")==birth.local_bounds and peer.family!=card.family:
				explanations[e]="本机宝典复核分系与原礼包冲突；不猜分系。";continue
			by_egg[e]={"family":card.family,"pid":int(peer.get("pid",0)) if catalog.valid and peer.get("bounds")==birth.local_bounds and peer.get("family")==card.family else 0,"type_id":id,"name":f.name,"origin":"source_gold_package","also_reviewed":true,"basis":"5670定种礼包实物说明明确分系 + 同ID一只物种 + 原蛋外键。0表示未合并官网PID。"};continue
		if birth.is_empty() or pairs.get(id)!=f.name or names.get(f.name)!=1:
			explanations[e]="独立原交易物种号/名称不唯一或缺少出生行";continue
		var proof=signature(birth.local_bounds)
		if proof=="" or int(birth.local_bounds.get("hp",[0,0])[1])<1 or int(matches.get(str(f.name)+"|"+proof,0))!=1:
			explanations[e]="原出生范围占位或同名相同范围不唯一";continue
		var reviewed=r is Dictionary and r.size()==4 and r.get("family") in Categories and r.get("name")==f.name and r.get("bounds_proof")==proof
		var local=catalog.rows.get(f.name,{})
		if catalog.valid and local.has("family") and local.bounds==birth.local_bounds:
			if reviewed and (r.family!=local.family or int(r.pid)!=int(local.pid)):
				explanations[e]="本机宝典与已审家族或PID有冲突，需重核";continue
			by_egg[e]={"family":local.family,"pid":local.pid,"type_id":id,"name":f.name,"origin":"local_catalog","also_reviewed":reviewed,"basis":"本机宝典唯一同名及12项初始原范围、独立交易表及原实物；仅游戏内分系，不声明原PID外键"}
		elif reviewed:
			# Do not contradict available newer evidence, or invent another family.
			if catalog.valid and not local.is_empty():
				explanations[e]=str(local.get("reason","本机宝典12项初始范围与已审源冲突"));continue
			by_egg[e]={"family":r.family,"pid":r.pid,"type_id":id,"name":f.name,"origin":"bundled_review","also_reviewed":true,"basis":"内置历史家族审阅及当前本机原种号、12项初始范围复核；非原PID外键"}
		else:
			explanations[e]=str(local.get("reason","本机宝典12项与原出生数值不一致" if local.has("bounds") else ("本机宝典无该唯一物种" if catalog.valid else catalog.status)))
	return not by_egg.is_empty()
func admission_reason(egg:String)->String:
	var r=by_egg.get(egg,{})
	if r.is_empty():return str(explanations.get(egg,"没有完整本机分系依据"))
	var mode=Catalog.mode()
	if mode=="":return "本机分系参数不合法，新入格已停止；已有个体不变。"
	if mode=="reviewed_only" and not r.also_reviewed:return "本机只允许内置已审分系，新发现的本地证据仅作预览。"
	return ""
static func signature(b:Dictionary)->String:
	var parts=PackedStringArray()
	for k in ["hp","mp","atk","def","agi","luck"]:
		if not b.get(k) is Array or b[k].size()!=2:return ""
		parts.append(str(int(b[k][0])));parts.append(str(int(b[k][1])))
	return ",".join(parts).sha256_text()
func current(deep:bool=false)->bool:
	return catalog.current(deep) and data_path!="" and FileAccess.file_exists(data_path) and FileAccess.get_size(data_path)==saved_len and FileAccess.get_modified_time(data_path)==saved_mtime and (not deep or FileAccess.get_sha256(data_path)==source_hash)
