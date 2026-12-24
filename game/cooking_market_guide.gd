extends RefCounted
## No server endpoints: join the original navigation marker to a shop by its numeric ID,
## never by matching names. Only derive the index from the local user's loose tables.
const Codec=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Pan=preload("res://game/personal_depot_tabs.gd")
const SRC=["version.dat","ini/MapDestination.ini","ini/shop.dat","ini/GameMap.dat","ini/map.dat","ini/sdb_tsv/ItemType.tsv","ini/sdb_tsv/CookSkillType.tsv"]
const NOTE="贩卖各种烹饪材料。"
static var cached={}
var root=""
var codec=Codec.new()
var stamps={}
var sellers={}
var towns={}
var items={}
var where={}
var inputs={}
var why=""
func no(msg:String)->bool:
	why=msg;sellers={};towns={};items={};where={};inputs={};stamps={};return false
func sample(deep:bool)->Dictionary:
	var out={}
	for rel in SRC:
		var p=codec._safe_file(Array(rel.split("/")))
		if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>(33554432 if rel.ends_with(".tsv") else 8388608):return {}
		out[rel]=[p,FileAccess.get_size(p),FileAccess.get_modified_time(p)]
		if deep:
			var h=FileAccess.get_sha256(p);if h.length()!=64:return {}
			out[rel].append(h)
	return out
func current(deep:=false)->bool:
	if stamps.is_empty():return false
	var now=sample(deep)
	for f in stamps:
		if not now.has(f) or now[f]!=(stamps[f] if deep else stamps[f].slice(0,3)):return false
	return true
func txt(rel:String)->String:
	var bytes=FileAccess.get_file_as_bytes(stamps[rel][0])
	if bytes.find(0)>=0:return ""
	return codec._decode(bytes,codec._utf8_probe(bytes))
func blocks(src:String,keys:Array)->Array:
	var result=[];var row={}
	for raw in src.split("\n",false):
		var l=raw.strip_edges()
		if l.begins_with("[") and l.ends_with("]"):
			if not row.is_empty():result.append(row)
			row={"section":l.substr(1,l.length()-2)}
		elif not row.is_empty():
			var pos=l.find("=");if pos<1:continue
			var k=l.left(pos).strip_edges()
			if k not in keys and not ("@item" in keys and k.begins_with("Item") and k.substr(4).is_valid_int()):continue
			if row.has(k):row["duplicate_fields"]=true
			row[k]=l.substr(pos+1).strip_edges()
	if not row.is_empty():result.append(row)
	return result
static func integer(x,lo:int,hi:int)->bool:return x is String and x.is_valid_int() and str(int(x))==x and int(x)>=lo and int(x)<=hi
func open(source:String)->bool:
	root=source;codec.root_path=root;stamps=sample(true)
	if stamps.is_empty():return no("缺原导航、货架、物品或菜谱表。")
	if cached.get("source")==root and cached.get("stamps")==stamps:
		sellers=cached.sellers;towns=cached.towns;items=cached.items;where=cached.where;inputs=cached.inputs;return true
	codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if txt(SRC[0]).strip_edges()!="5670":return no("仅核对过5670版的食材柜台。")
	var locs={};var wanted_towns={}
	for r in blocks(txt(SRC[1]),["mapid","pos","type","mark","npcid"]):
		if r.get("mark")!=NOTE:continue
		var xy=str(r.get("pos","")).split(",");var id=r.get("npcid");var domain=r.get("mapid")
		if r.has("duplicate_fields") or not integer(id,1,99999999) or not integer(domain,1,99999999) or r.get("type")!="2" or xy.size()!=2 or not integer(xy[0],0,8191) or not integer(xy[1],0,8191) or r.section=="" or locs.has(id):return no("原食材商人导航记录重复或损坏。")
		locs[id]={"id":id,"domain":domain,"marker":r.section,"cell":[int(xy[0]),int(xy[1])]};wanted_towns[domain]=true
	var names={}
	for row in txt(SRC[4]).split("\n",false):
		var f=row.strip_edges().replace("\t"," ").split(" ",false)
		if f.size()<2 or not wanted_towns.has(f[0]):continue
		if names.has(f[0]):return no("城市名称与逻辑地图ID不唯一。")
		names[f[0]]=f[1]
	for r in blocks(txt(SRC[3]),["File"]):
		var id=r.section
		if not wanted_towns.has(id):continue
		var path=str(r.get("File","")).to_lower().replace("\\","/")
		if towns.has(id) or not names.has(id) or not path.begins_with("map/map/") or not path.ends_with(".dmap") or path.count("/")!=2 or path.contains("..") or path.contains(":") or r.has("duplicate_fields"):return no("城市物理图、名称或逻辑图不唯一。")
		towns[id]={"id":id,"name":names[id],"path":path,"physical":path.get_file().get_basename()}
	for r in blocks(txt(SRC[2]),["ID","Name","Type","ItemAmount","@item"]):
		var id=r.get("ID","")
		if not locs.has(id):continue
		if not r.section.begins_with("Shop") or not r.section.substr(4).is_valid_int() or r.get("Type")!="1" or not integer(r.get("ItemAmount"),1,1024) or r.get("Name","")=="" or not towns.has(locs[id].domain) or sellers.has(id) or r.has("duplicate_fields"):return no("货架外键不唯一或缺原商店。")
		var sk=[];var row=locs[id].duplicate()
		for i in int(r.ItemAmount):
			var item=r.get("Item"+str(i))
			if not Pan.food(item) or item in sk:return no("原货架含重复或不能确认的货品。")
			sk.append(item)
			if not where.has(item):where[item]=[]
			where[item].append(id)
		row["stock"]=sk;row["title"]=r.Name;sellers[id]=row
	if sellers.size()!=locs.size() or towns.size()!=wanted_towns.size() or sellers.is_empty():return no("原导航与食材柜台未全部匹配。")
	var file=FileAccess.open(stamps[SRC[5]][0],FileAccess.READ);if not file:return no("无法读物品明表。")
	var fields=file.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var col={}
	for k in ["uID","szName","uPrice","strTypeDesc","ucPackNumLimit","unMonopoly"]:
		if fields.count(k)!=1:return no("物品表字段版本不一致。")
		col[k]=fields.find(k)
	if col.uID!=0:return no("物品ID列不符。")
	while file.get_position()<file.get_length():
		var ln=file.get_line().trim_suffix("\r");var id=ln.get_slice("\t",0);if not where.has(id):continue
		var f=ln.split("\t")
		if f.size()!=fields.size() or items.has(id) or f[col.strTypeDesc]!="烹饪材料" or f[col.unMonopoly]!="0" or not integer(f[col.uPrice],1,100000000) or f[col.szName]=="" or f[col.ucPackNumLimit]!=("0" if id.begins_with("424") else "99"):return no("货架条目并非可确认原料，或售价、单格标记不符。")
		items[id]={"id":id,"name":f[col.szName],"price":int(f[col.uPrice]),"stack":int(f[col.ucPackNumLimit])}
	if items.size()!=where.size():return no("有货架引用的物品找不到原始行。")
	file=FileAccess.open(stamps[SRC[6]][0],FileAccess.READ);if not file:return no("无法读菜谱明表。")
	fields=file.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var pairs=[]
	for i in 30:
		var key="arridItem_"+str(i);var quantity="arrusNum_"+str(i)
		if fields.count(key)!=1 or fields.count(quantity)!=1:return no("菜谱数量字段不一致。")
		pairs.append([fields.find(key),fields.find(quantity)])
	while file.get_position()<file.get_length():
		var row=file.get_line();if row.strip_edges()=="":continue
		var f=row.trim_suffix("\r").split("\t");if f.size()!=fields.size():return no("菜谱行列数不符。")
		for pair in pairs:
			var id=f[pair[0]];var n=f[pair[1]]
			if integer(n,1,1000) and Pan.food(id):inputs[id]=true
	for id in inputs:
		if not items.has(id):return no("存在没有可核原柜台的食材。")
	if not current(true):return no("生成索引过程中原数据发生改变。")
	cached={"source":root,"stamps":stamps,"towns":towns,"sellers":sellers,"where":where,"items":items,"inputs":inputs}
	return true
func for_item(id:String)->Array:
	var ids:Array=where.get(id,[]).duplicate()
	ids.sort_custom(func(a,b):return (sellers[a].domain+"/"+a)<(sellers[b].domain+"/"+b))
	return ids
func terrain_label(domain:String)->String:
	if not towns.has(domain):return "未知原图域"
	return "原图文件在本机；尚须实地核验地表" if codec._safe_file(Array(towns[domain].path.split("/")))!="" else "本机未导入原地图，不能在此购买"
