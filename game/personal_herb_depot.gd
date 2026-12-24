extends RefCounted
## Read-only 5670 material catalog; held stock belongs to the named character alone. No pet-bag or recipe ledger access.
const T=preload("res://game/personal_depot_tabs.gd")
const LIMITS="56e36433a944a1db69159debce4e0a0d3ddd8626ec328087ef27cbdd7f4b576a"
const FILES=["ini/skin/default/GUI.ini","ini/StrRes.ini","ini/sdb_tsv/ItemType.tsv"]
static var cache={}
var mode="herb"
const FFILES=["ini/skin/default/GUI.ini","ini/StrRes.ini","ini/sdb_tsv/ItemType.tsv","ini/sdb_tsv/CookSkillType.tsv"]
const FLIMITS="d4dc553b59a88beb8fe378afa0611ca990b9f44ce3fc9fdf4ce21cc240a98f26"
static var fcache={}
func files():return FFILES if mode=="food" else FILES
func target():return 304 if mode=="food" else 1050
var main
var names={}
var stamps={}
var info=""
var pending={}
var who={}
var serial=0
func sample(deep:bool)->Dictionary:
	var d={};var resolver=main.Codec.new();resolver.root_path=main.root
	for file in files():
		var path=resolver._safe_file(Array(file.split("/")))
		if path=="" or FileAccess.get_size(path)<=0 or FileAccess.get_size(path)>(33554432 if file.ends_with(".tsv") else 8388608):return {}
		var row=[path,FileAccess.get_size(path),FileAccess.get_modified_time(path)]
		if deep:row.append(FileAccess.get_sha256(path))
		d[file]=row
	return d
func current(deep:bool)->bool:
	var now=sample(deep)
	for file in files():
		if not stamps.has(file) or not now.has(file) or now[file]!=(stamps[file] if deep else stamps[file].slice(0,3)):return false
	return names.size()==target() and main.current(deep)
func open(depot)->bool:
	main=depot;names={};stamps=sample(true);info=""
	if stamps.is_empty():info="缺原分类仓标签、说明或物品表。";return false
	var hit=fcache if mode=="food" else cache
	if hit.get("stamps")==stamps and hit.get("names",{}).size()==target():names=hit.names.duplicate();return true
	var codec=main.Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var g=FileAccess.get_file_as_bytes(stamps[FILES[0]][0]);var s=FileAccess.get_file_as_bytes(stamps[FILES[1]][0]);var gui=codec._decode(g,codec._utf8_probe(g));var st=codec._decode(s,codec._utf8_probe(s)).replace("\r","").split("\n");var b=main.block(gui,"161-5120")
	if mode=="food":
		b=main.block(gui,"161-5118")
		if main.kv(b,"AniSection")!="Depot_CookingBtn" or main.kv(b,"Title")!="烹饪" or main.kv(b,"x")!="80" or main.kv(b,"y")!="114" or st.count("258077=寄存烹饪材料物品")!=1 or not has_pantries(st):info="原烹饪仓入口或类别未核。";return false
	elif main.kv(b,"AniSection")!="Depot_HerbalBtn" or main.kv(b,"TipID")!="110137" or main.kv(b,"x")!="136" or main.kv(b,"y")!="115" or st.count("110137=寄存草药")!=1:info="原草药仓按钮或说明不符。";return false
	var f=FileAccess.open(stamps[FILES[2]][0],FileAccess.READ);if not f:return false
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var ks=["uID","szName","ucPackNumLimit","unMonopoly","strTypeDesc"];var cols=[]
	for k in ks:
		if h.count(k)!=1:return false
		cols.append(h.find(k))
	if cols[0]!=0:return false
	var want={}
	if mode=="food":
		var cookbook=FileAccess.open(stamps[FFILES[3]][0],FileAccess.READ);if not cookbook:return false
		var ch=cookbook.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var ci=[];var cn=[]
		for i in 30:
			var field="arridItem_"+str(i);var qty="arrusNum_"+str(i)
			if ch.count(field)!=1 or ch.count(qty)!=1:return false
			ci.append(ch.find(field));cn.append(ch.find(qty))
		while cookbook.get_position()<cookbook.get_length():
			var row=cookbook.get_line().trim_suffix("\r").split("\t");if row.size()!=ch.size():continue
			for i in 30:
				if row[cn[i]].is_valid_int() and int(row[cn[i]])>0 and T.food(row[ci[i]]):want[row[ci[i]]]=true
		if want.size()!=target():return false
	var facts=[]
	for line in f.get_as_text().split("\n",false):
		line=line.trim_suffix("\r");var id=line.get_slice("\t",0)
		if not (want.has(id) if mode=="food" else T.herb(id)):continue
		var a=line.split("\t")
		if a.size()!=h.size() or names.has(id) or a[cols[1]]=="" or a[cols[2]]!=("0" if T.limit(id)==1 else "99") or a[cols[3]]!="0" or a[cols[4]]!=("烹饪材料" if mode=="food" else "草药"):names={};return false
		names[id]=a[cols[1]];facts.append("|".join([id,a[cols[1]],a[cols[2]],a[cols[3]],a[cols[4]]]))
	facts.sort()
	if names.size()!=target() or "\n".join(facts).sha256_text()!=(FLIMITS if mode=="food" else LIMITS) or sample(true)!=stamps:names={};info="原分类/单格上限或整表版本不符。";return false
	var record={"stamps":stamps.duplicate(true),"names":names.duplicate()}
	if mode=="food":fcache=record
	else:cache=record
	return true
func state(p:Dictionary)->Dictionary:return T.foods(p) if mode=="food" else T.herbs(p)
func options(p:Dictionary)->Array:
	var ids=[];if state(p).is_empty():return ids
	for id in p.inventory:
		if names.has(id) and T.exact(p.inventory[id],1,999999):ids.append(id)
	ids.sort();return ids
func cancel():pending={};who={}
func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
func prepare(p:Dictionary,op:String,id:String,idx:int)->Dictionary:
	var old=state(p);var base=main.state(p);var cfg=main.config()
	if old.is_empty() or base.is_empty() or cfg.is_empty() or main.blocked(p) or not names.has(id) or not T.exact(idx,1,T.Cap.cap(p)) or int(old.rev)>=2147483647:return no("分类、原料、仓位或人物状态不符。")
	if not current(false):return no("原资料已改变，请重开仓库。")
	var other=T.herbs(p) if mode=="food" else T.foods(p)
	if op=="deposit" and other.is_empty():return no("其他原料仓登记异常，暂停新增占格；本仓仍可取。")
	var k=str(idx);var bag=p.inventory.get(id,0);var prev=old.slots.get(k,{});var c=p.duplicate(true);var next=old.duplicate(true)
	if not T.exact(bag,0,999999):return no("背包数目异常。")
	if op=="deposit":
		if not cfg.allow_deposit or int(bag)<1:return no("未持有这份原料，或已暂停存入。")
		if prev.is_empty() and base.slots.size()+old.slots.size()+other.slots.size()>=T.Cap.admitted(p,cfg):return no("已达本机三类仓共用的存入格数。")
		if not prev.is_empty() and (prev.id!=id or int(prev.n)>=T.limit(id)):return no("此格已有其他原ID或达到本原料的单格上限。")
		next.slots[k]={"id":id,"n":int(prev.get("n",0))+1};c.inventory[id]=int(bag)-1
		if c.inventory[id]==0:c.inventory.erase(id)
	elif op=="withdraw":
		if prev.is_empty() or prev.id!=id or int(bag)>=99:return no("仓格为空、不是同一原ID，或随身同种已达本机99份。")
		if int(prev.n)==1:next.slots.erase(k)
		else:next.slots[k].n=int(prev.n)-1
		c.inventory[id]=int(bag)+1
	else:return no("未知操作。")
	next.rev=int(next.rev)+1;c[T.F if mode=="food" else T.H]=next
	if state(c).is_empty() or int(bag)+int(prev.get("n",0))!=int(c.inventory.get(id,0))+int(next.slots.get(k,{}).get("n",0)):return no("原料数量不守恒。")
	return {"ok":true,"candidate":c,"message":"%s %s ×1（原ID %s，第%d格）。"%[("存入" if op=="deposit" else "取出"),names[id],id,idx]}
func quote(p:Dictionary,op:String,id:String,idx:int,here:Callable)->Dictionary:
	cancel()
	if not here.is_valid() or not here.call():return no("须在实际秦老板柜台。")
	var v=prepare(p,op,id,idx);if not v.ok:return v
	serial+=1;who=p;pending={"s":p.duplicate(true),"t":serial,"op":op,"id":id,"idx":idx,"cfg":main.config()}
	return {"ok":true,"token":serial,"message":v.message}
func commit(p:Dictionary,ticket:int,here:Callable,write:Callable)->Dictionary:
	if not is_same(p,who) or pending.get("t")!=ticket:return no("确认已失效。")
	var q=pending;cancel()
	if not here.is_valid() or not here.call() or not write.is_valid() or not current(true) or main.config()!=q.cfg or p!=q.s:return no("地点、原表、设置或记录已变。")
	var v=prepare(p,q.op,q.id,q.idx);if not v.ok:return v
	var out=write.call(v.candidate.duplicate(true));if not out is Dictionary or not out.get("ok",false):return no("写盘失败，没有移动原料。")
	p.clear();p.merge(v.candidate,true);return {"ok":true,"message":"已保存："+v.message}

func has_pantries(lines:PackedStringArray)->bool:
	for prefix in ["258013=","258014="]:
		var found=0
		for ln in lines:
			if ln.begins_with(prefix) and ln.contains("背包和烹饪仓库") and ln.contains("商店"):found+=1
		if found!=1:return false
	return true
