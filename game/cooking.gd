extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Reads local plaintext cooking recipes / item definitions. Offline silver and food XP are separately configurable.
const Db=preload("res://runtime/content_db.gd")
const Pantry=preload("res://game/personal_depot_tabs.gd")
const Role=preload("res://game/role_creation.gd")
const GradeSource=preload("res://game/cooking_levels.gd")
const ChefOfficer=preload("res://game/cooking_office.gd")
const Practice=preload("res://game/active_practice_record.gd")
const BUN="2008338"
const BUN_XP=10000
const CAP=1000000000
const WALLET="res://game/immortal_vessel.gd"
const CFG="res://rules/cooking.json"
const LOCAL="user://cooking.local.json"
const KEY="singleplayer_cooking"
const LEVEL_XP=[0,30326,101606,217728,435456,746496,1269043,1959552,3151872,4665600]
const CUISINES={1:"鲁菜",2:"粤菜",3:"川菜",4:"湘菜",5:"闽菜",6:"浙菜",7:"苏菜",8:"徽菜"}
var db=Db.new()
var grade_source=GradeSource.new()
var source_stamps=[]
static var cached_cook
var settings={}
var recipes={}
var items={}
var bad=0
var source=""
var signature=""
var reason=""
static func config()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not v is Dictionary or v.get("schema")!="kx.cooking/1":return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(LOCAL.get_file()) or ud.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var file=FileAccess.open(LOCAL,FileAccess.READ)
		if file==null or file.get_length()>8192:return {}
		var o=JSON.parse_string(file.get_as_text())
		if not o is Dictionary:return {}
		for field in o:
			if field not in ["enabled","allow_apprentice","allow_hall_entry","allow_legacy_assignment","allow_office_chef","learn_fee","price_divisor","time_divisor","fresh_seconds","meal_xp","meals_per_day"]:return {}
			v[field]=o[field]
	for k in ["enabled","allow_apprentice","allow_hall_entry","allow_legacy_assignment","allow_office_chef"]:
		if not v.get(k) is bool:return {}
	for x in [["learn_fee",1,1000000],["price_divisor",1,10000],["time_divisor",1,100],["fresh_seconds",60,172800],["meal_xp",1,1000],["meals_per_day",1,32]]:
		if not Role._exact_int(v.get(x[0]),x[1],x[2]):return {}
		v[x[0]]=int(v[x[0]])
	return v
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func integer(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and str(int(s))==s and int(s)>=lo and int(s)<=hi
func _path(name:String)->String:return db._safe_file(["ini","sdb_tsv",name])
func _seal()->String:
	var ids=[]
	for n in ["CookSkillType.tsv","ItemType.tsv"]:
		var p=_path(n)
		if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>64*1024*1024:return ""
		ids.append(FileAccess.get_sha256(p))
	return "/".join(ids)
func _bad(s:String)->bool:
	reason=s;recipes.clear();items.clear();signature="";return false
func _read_columns(f,required:Array)->Dictionary:
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var out={}
	for k in required:
		if h.count(k)!=1:return {}
		out[k]=h.find(k)
	out["_len"]=h.size()
	return out
func prepare(src:String)->bool:
	source=src;db.root_path=src;settings=config();bad=0;recipes={};items={};signature=""
	if settings.is_empty() or not settings.enabled:return _bad("烹饪已关闭或本机参数无效。")
	grade_source=GradeSource.new();source_stamps=[]
	if not grade_source.prepare(src):return _bad("原职业类型／菜系等级表未核。")
	var p=_path("CookSkillType.tsv");var it=_path("ItemType.tsv")
	if p=="" or it=="" or FileAccess.get_size(p)>16*1024*1024 or FileAccess.get_size(it)>64*1024*1024:return _bad("缺少可读菜谱表或物品表。")
	var f=FileAccess.open(p,FileAccess.READ)
	if not f:return _bad("菜谱表不能读。")
	var keys=["idTypeLev","idCookSkill","nCuisine","strCookSkillName","nLev","nReqCookerLev","nUseSp","usStepSecs","nSkillExp","nProfessionExp","nUpLevelExp","idNewItem"]
	for i in 30:keys.append("arridItem_"+str(i));keys.append("arrusNum_"+str(i))
	var c=_read_columns(f,keys)
	if c.is_empty():return _bad("菜谱列名不匹配。")
	var wanted={};var raw={};var seen={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>8192:return _bad("菜谱行超长。")
		var a=line.split("\t")
		if a.size()!=c._len:bad+=1;continue
		var id=a[c.idCookSkill];var lev=a[c.nLev]
		if not integer(id,1,999999) or not integer(lev,1,10):bad+=1;continue
		var key=id+"/"+lev
		if seen.has(key):raw.erase(key);bad+=1;continue
		seen[key]=true
		if a[c.idTypeLev]!=str(int(id)*100+int(lev)) or not integer(a[c.nCuisine],1,8) or not integer(a[c.nReqCookerLev],1,10) or not integer(a[c.nUseSp],0,100000) or not integer(a[c.usStepSecs],1,3600) or not integer(a[c.nSkillExp],0,10000000) or not integer(a[c.nProfessionExp],0,10000000) or not integer(a[c.nUpLevelExp],0,100000000) or not integer(a[c.idNewItem],4200000,4299999):bad+=1;continue
		var need={};var ok=true
		for i in 30:
			var mat=a[c["arridItem_"+str(i)]];var count=a[c["arrusNum_"+str(i)]]
			if mat=="0" and count=="0":continue
			if not integer(mat,4200000,4299999) or not integer(count,1,99) or mat==a[c.idNewItem]:ok=false;break
			need[mat]=int(need.get(mat,0))+int(count)
		if not ok or need.is_empty():bad+=1;continue
		var item=a[c.idNewItem];wanted[item]=true
		for k in need:wanted[k]=true
		raw[key]={"id":id,"level":int(lev),"name":a[c.strCookSkillName],"cuisine":int(a[c.nCuisine]),"req":int(a[c.nReqCookerLev]),"seconds":int(a[c.usStepSecs]),"skill":int(a[c.nSkillExp]),"profession":int(a[c.nProfessionExp]),"next_xp":int(a[c.nUpLevelExp]),"sp":int(a[c.nUseSp]),"product":item,"ingredients":need}
	f=FileAccess.open(it,FileAccess.READ)
	if not f:return _bad("无法读取物品定义。")
	c=_read_columns(f,["uID","szName","uPrice","strTypeDesc","strDesc"])
	if c.is_empty() or c.uID!=0:return _bad("物品表列名不匹配。")
	var unique={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32000:return _bad("物品行超长。")
		var id=line.get_slice("\t",0)
		if not wanted.has(id):continue
		var a=line.split("\t")
		if unique.has(id):items.erase(id);continue
		unique[id]=true
		if a.size()!=c._len or a[c.strTypeDesc]!="烹饪材料" or not integer(a[c.uPrice],0,100000000):continue
		items[id]={"name":a[c.szName],"price":int(a[c.uPrice]),"dish":id.begins_with("425") and a[c.strDesc].contains("佳肴")}
	for key in raw:
		var r=raw[key]
		if not items.has(r.product) or items[r.product].name!=r.name or r.sp>0:bad+=1;continue
		var valid=true
		for k in r.ingredients:
			if not items.has(k) or items[k].dish or items[k].price<=0:valid=false;break
		if not valid:bad+=1;continue
		if not recipes.has(r.id):recipes[r.id]={}
		recipes[r.id][r.level]=r
	for id in recipes.keys():
		if not recipes[id].has(1):recipes.erase(id)
	signature=_seal()
	for filename in ["CookSkillType.tsv","ItemType.tsv"]:
		var path=_path(filename);source_stamps.append({"path":path,"size":FileAccess.get_size(path),"mtime":FileAccess.get_modified_time(path)})
	if signature.is_empty() or recipes.is_empty():return _bad("没有品名、原料和费用共同匹配的菜谱。")
	return true
func fresh(deep:bool=true)->bool:
	if signature.is_empty() or settings!=config() or not grade_source.fresh(deep) or source_stamps.size()!=2:return false
	for f in source_stamps:
		if FileAccess.get_size(f.path)!=f.size or FileAccess.get_modified_time(f.path)!=f.mtime:return false
	return not deep or signature==_seal()
static func cached(root:String):
	if cached_cook==null or cached_cook.source!=root or not cached_cook.fresh(false):
		cached_cook=load("res://game/cooking.gd").new()
		if not cached_cook.prepare(root):return null
	return cached_cook
func empty_cuisines()->Dictionary:
	var r={}
	for c in CUISINES:r[str(c)]=0
	return r
func empty_state()->Dictionary:return {"version":2,"profession_xp":0,"learned":{},"job":{},"plates":[],"meal_receipts":[],"cuisine_xp":empty_cuisines(),"unassigned_xp":0,"bun_used":0}
func ledger(p:Dictionary)->Dictionary:
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Role._exact_int(p.get("gold"),0,CAP) or not Role._exact_int(p.get("level"),1,100000) or not Role._exact_int(p.get("xp"),0,CAP):return {}
	var v=p.get(KEY,empty_state())
	if not v is Dictionary or not Role._exact_int(v.get("version"),1,2) or not Role._exact_int(v.get("profession_xp"),0,CAP) or not v.get("learned") is Dictionary or v.learned.size()>1000 or not v.get("job") is Dictionary or not v.get("plates") is Array or v.plates.size()>64 or not v.get("meal_receipts") is Array or v.meal_receipts.size()>32:return {}
	var copy=v.duplicate(true)
	if copy.version==1:
		if copy.size()!=6 or copy.has("cuisine_xp") or copy.has("unassigned_xp") or copy.has("bun_used"):return {}
		copy.version=2;copy.cuisine_xp=empty_cuisines();copy.unassigned_xp=int(v.profession_xp);copy.bun_used=0
	elif copy.size()!=9:return {}
	if not copy.get("cuisine_xp") is Dictionary or copy.cuisine_xp.size()!=8 or not Role._exact_int(copy.get("unassigned_xp"),0,CAP) or not Role._exact_int(copy.get("bun_used"),0,CAP/BUN_XP):return {}
	var total=int(copy.unassigned_xp)
	for c in CUISINES:
		if not Role._exact_int(copy.cuisine_xp.get(str(c)),0,CAP):return {}
		total+=int(copy.cuisine_xp[str(c)])
	if total!=int(copy.profession_xp):return {}
	for key in v.learned:
		var row=v.learned[key]
		if not key is String or not integer(key,1,999999) or not row is Dictionary or row.size()!=2 or not Role._exact_int(row.get("level"),1,10) or not Role._exact_int(row.get("xp"),0,100000000):return {}
	var qty={};var actual_practice_score=-2
	for plate in v.plates:
		if not plate is Dictionary or plate.size() not in [2,3] or not plate.get("item") is String or not integer(plate.item,4250000,4259999) or not Role._exact_int(plate.get("expires"),1,4102444800):return {}
		if plate.size()==3:
			if actual_practice_score==-2:actual_practice_score=Practice.cooking_score(p)
			if actual_practice_score<1 or not Role._exact_int(plate.get("practice_score_bonus"),1,mini(50,actual_practice_score)):return {}
		qty[plate.item]=int(qty.get(plate.item,0))+1
	for k in qty:
		if not Role._exact_int(p.inventory.get(k),qty[k],999999):return {}
	for t in v.meal_receipts:
		if not Role._exact_int(t,1,4102444800):return {}
	return copy
func cuisine_xp(l:Dictionary,c:int)->int:return int(l.get("cuisine_xp",{}).get(str(c),0))
func grade(p:Dictionary,l:Dictionary,c:int=0)->int:
	if l.is_empty() or settings.is_empty() or grade_source.levels.size()!=8:return 0
	if c==0:
		var highest=0
		for k in CUISINES:highest=maxi(highest,grade(p,l,k))
		return highest
	if not CUISINES.has(c):return 0
	var n=0;var rows=grade_source.levels[c];var xp=cuisine_xp(l,c)
	for i in rows.size():
		if (int(p.level)>=int(rows[i].hero) or (i==0 and settings.allow_apprentice)) and xp>=int(rows[i].xp):n=i+1
	return n
func can_cook_learned(p:Dictionary,l:Dictionary,r:Dictionary)->bool:
	# Do not revoke a lawfully learnt recipe when migrating old global XP; ordinary source
	# access at this cooker still excludes genuinely unlearned recipes of another cuisine.
	return not l.is_empty() and not r.is_empty() and l.learned.has(r.id) and grade(p,l,int(r.cuisine))>=1
func assign_legacy(p:Dictionary,c:int)->Dictionary:
	if not fresh() or not settings.allow_legacy_assignment or not CUISINES.has(c):return no("旧档经验迁移关闭或原菜系未核。")
	var l=ledger(p)
	if l.is_empty() or l.unassigned_xp<1:return no("没有尚未分配的旧全局厨师经验。")
	var value=int(l.unassigned_xp)
	l.cuisine_xp[str(c)]+=value;l.unassigned_xp=0
	return _after(p,l,"旧全局经验一次性归入%s +%d；已学菜谱保留。"%[CUISINES[c],value])
static func bun_purchase_ready(root:String,p:Dictionary,bought:int)->bool:
	var m=cached(root)
	if m==null or int(p.get("level",0))<30 or bought<0:return false
	var l=m.ledger(p)
	return not l.is_empty() and bought>=int(l.bun_used) and bought-int(l.bun_used)==p.inventory.get(BUN,0) and int(l.profession_xp)<=CAP-BUN_XP
func bun_ready(p:Dictionary,c:int)->bool:
	if not CUISINES.has(c) or not fresh(false) or not ResourceLoader.exists(WALLET) or int(p.get("level",0))<30:return false
	var l=ledger(p)
	if l.is_empty() or int(l.profession_xp)>CAP-BUN_XP or not Role._exact_int(p.inventory.get(BUN,0),1,99):return false
	var wallet=load(WALLET);var bought=wallet.cook_purchased(p,source)
	return bought>int(l.bun_used) and bought-int(l.bun_used)==p.inventory.get(BUN,0)
func use_bun(p:Dictionary,c:int)->Dictionary:
	if not fresh() or not bun_ready(p,c):return no("未找到真实已付账厨神包点、原菜系等级未核或经验已满。")
	var l=ledger(p);var wallet=load(WALLET)
	if not wallet.cook_recheck(p,source):return no("原商城资料已变化，未消费。")
	l.cuisine_xp[str(c)]+=BUN_XP;l.profession_xp+=BUN_XP;l.bun_used+=1
	var out=_after(p,l,"厨神包点 ×1：%s厨师经验 +%d。"%[CUISINES[c],BUN_XP])
	var qty=int(p.inventory[BUN])-1
	if qty==0:out.profile.inventory.erase(BUN)
	else:out.profile.inventory[BUN]=qty
	return out
func current_recipe(p:Dictionary,id:String)->Dictionary:
	var l=ledger(p)
	if l.is_empty() or not recipes.has(id):return {}
	return recipes[id].get(int(l.learned.get(id,{}).get("level",1)),{})
func offer(p:Dictionary,id:String)->Dictionary:
	var l=ledger(p);var r=current_recipe(p,id)
	if l.is_empty() or r.is_empty():return no("人物或原菜谱不可用。")
	if not l.learned.has(id):return no("先学习此菜谱。")
	if not can_cook_learned(p,l,r):return no("此菜系厨师还未开放。")
	if not l.job.is_empty():return no("已有灶上订单，先出锅。")
	var stock=material_offer(p,r);if not stock.ok:return stock
	var cost=int(stock.cost)
	if p.gold<cost:return no("需%d本机银两购买不足的原配材。"%cost)
	if not Role._exact_int(p.inventory.get(r.product,0),0,999998):return no("成品数量超限。")
	if items[r.product].dish and l.plates.size()>=64:return no("菜肴已满；先食用或丢弃过期份。")
	stock.recipe=r;stock.duration=maxi(1,ceili(float(r.seconds)/settings.time_divisor));return stock
func material_offer(p:Dictionary,r:Dictionary)->Dictionary:
	var shelf=Pantry.foods(p)
	if shelf.is_empty():return no("烹饪仓登记异常，未改库存或自动多收补料银。")
	var held={};var pantry={};var lines=[];var raw_cost=0
	for mat in r.ingredients:
		var have=p.inventory.get(mat,0);var need=int(r.ingredients[mat])
		if not Role._exact_int(have,0,999999) or not items.has(mat):return no("材料背包数目或食材来源无效。")
		var take=mini(int(have),need);var stored=mini(need-take,Pantry.available(shelf,mat));var missing=need-take-stored
		if take>0:held[mat]=take
		if stored>0:pantry[mat]=stored
		raw_cost+=items[mat].price*missing
		lines.append([items[mat].name,need,missing,items[mat].price,take,stored])
	return {"ok":true,"cost":ceili(float(raw_cost)/settings.price_divisor),"held":held,"pantry":pantry,"lines":lines}
func _after(p:Dictionary,l:Dictionary,msg:String)->Dictionary:
	var after=p.duplicate(true);after[KEY]=l;return {"ok":true,"profile":after,"message":msg}
func learn(p:Dictionary,id:String)->Dictionary:
	if not fresh():return no("原菜谱或本机参数已变更。")
	var l=ledger(p);var r=current_recipe(p,id)
	if l.is_empty() or r.is_empty() or grade(p,l,int(r.cuisine))<r.req or l.learned.has(id) or p.gold<settings.learn_fee or not l.job.is_empty():return no("当前不能学习（厨师等级、银两或已有订单）。")
	l.learned[id]={"level":1,"xp":0}
	var out=_after(p,l,"学会 "+r.name+"；单机基本技巧课含在学费内。")
	out.profile.gold=int(p.gold)-settings.learn_fee;return out
func start(p:Dictionary,id:String,site:String,offices=null)->Dictionary:
	if site=="" or site.length()>160:return no("需要有效灶位。")
	if not fresh():return no("原菜谱或本机参数已变更。")
	var o=offer(p,id)
	if not o.ok:return o
	var l=ledger(p);var now=int(Time.get_unix_time_from_system());var r=o.recipe
	l.job={"id":id,"level":r.level,"product":r.product,"start":now,"end":now+o.duration,"source":signature,"site":site,"fresh_until":now+o.duration+settings.fresh_seconds}
	var snap=ChefOfficer.capture(p,offices) if settings.allow_office_chef else {}
	if not snap.is_empty():l.job.chef_office=snap
	var out=_after(p,l,"灶上开火，材料/补购费用已写档。"+ChefOfficer.benefit_text(snap))
	out.profile.gold=int(p.gold)-o.cost
	for k in o.held:
		if o.held[k]>0:
			var rem=int(p.inventory[k])-o.held[k]
			if rem==0:out.profile.inventory.erase(k)
			else:out.profile.inventory[k]=rem
	if not Pantry.draw(out.profile,o.pantry):return no("烹饪仓原料记录已变化；未开火或扣款。")
	return out
func finish(p:Dictionary,site:String,offices=null)->Dictionary:
	if not fresh():return no("菜谱表或参数变化，先换回已核资料。")
	var l=ledger(p)
	if l.is_empty() or l.job.size() not in [8,9] or (l.job.size()==9 and not l.job.get("chef_office") is Dictionary):return no("没有有效灶上订单。")
	var j=l.job;var now=int(Time.get_unix_time_from_system())
	if j.get("source")!=signature or j.get("site")!=site or not j.get("id") is String or not Role._exact_int(j.get("level"),1,10) or not Role._exact_int(j.get("start"),1,4102444800) or not Role._exact_int(j.get("end"),1,4102444800) or j.start>=j.end or j.end-j.start>3600 or not Role._exact_int(j.get("fresh_until"),int(j.end)+60,int(j.end)+172800) or now<j.end:return no("还未出锅，或原订单记录不匹配。")
	var r=current_recipe(p,j.id)
	if r.is_empty() or r.level!=int(j.level) or not l.learned.has(j.id) or r.product!=j.get("product") or not Role._exact_int(p.inventory.get(r.product,0),0,999998):return no("菜谱等级或成品记录与订单不符。")
	var snap=j.get("chef_office",{})
	var applied=snap if settings.allow_office_chef and ChefOfficer.verify(p,offices,snap) else {}
	var extra_prof=ChefOfficer.extra(int(r.profession),applied);var extra_skill=ChefOfficer.extra(int(r.skill),applied)
	var score_bonus=0
	if items[r.product].dish:
		if l.plates.size()>=64:return no("菜肴太多，先处理背包内的成菜。")
		score_bonus=Practice.cooking_score(p)
		if score_bonus<0:return no("真实特殊属性历练收据异常；原订单保留，不发伪评分。")
		var plate={"item":r.product,"expires":int(j.fresh_until)+int(applied.get("fresh_seconds",0))}
		# The actual 5670 wording gives +1 per allocated point among five
		# exact IDs. Total original dish score is not known: record only this
		# verified additive component, separate from XP/price/expiry.
		if score_bonus>0:plate.practice_score_bonus=score_bonus
		l.plates.append(plate)
	l.job={};var earned=mini(CAP-int(l.profession_xp),int(r.profession)+extra_prof);l.profession_xp+=earned;l.cuisine_xp[str(r.cuisine)]+=earned
	var skill=l.learned[j.id]
	skill.xp=mini(100000000,int(skill.xp)+r.skill+extra_skill)
	# Source's threshold is interpreted as progress at the current recipe level; never jump a missing level.
	if skill.level<10 and r.next_xp>0 and skill.xp>=r.next_xp and recipes[j.id].has(int(skill.level)+1):
		skill.xp-=r.next_xp;skill.level=int(skill.level)+1
	var out=_after(p,l,"「%s」出锅！ 菜谱经验+%d，%s厨师经验+%d。"%( [r.name,r.skill+extra_skill,CUISINES[r.cuisine],earned] )+ChefOfficer.benefit_text(applied)+( " 特殊属性评分增量+%d（未推断原总分）。"%score_bonus if score_bonus>0 else "")+(" 任命原源或同一宠不再有效，本次只发原基础经验。" if not snap.is_empty() and applied.is_empty() else ""))
	out.profile.inventory[r.product]=int(p.inventory.get(r.product,0))+1
	return out
func eat(p:Dictionary,index:int,level_xp:int,discard:bool=false)->Dictionary:
	if not fresh() or not Role._exact_int(level_xp,1,100000000):return no("原菜肴或本机经验表不可用。")
	var l=ledger(p)
	if l.is_empty() or index<0 or index>=l.plates.size():return no("请选已烹出的菜肴。")
	var row=l.plates[index];var id=row.item;var now=int(Time.get_unix_time_from_system())
	if not items.get(id,{}).get("dish",false):return no("该物品不是已核菜肴。")
	var recent=[]
	for t in l.meal_receipts:
		if t>now:return no("本机时间早于食用记录。")
		if t>now-86400:recent.append(t)
	if discard and now<row.expires:return no("新鲜成菜不必丢弃。")
	if not discard:
		if now>=row.expires:return no("此菜过期，建议丢弃；不发经验。")
		if recent.size()>=settings.meals_per_day:return no("最近24小时食用次数已满。")
		recent.append(now)
	l.meal_receipts=recent;l.plates.remove_at(index)
	var out=_after(p,l,"已丢弃过期菜肴。" if discard else "已食用 "+items[id].name+"，人物获得本机经验%d。"%settings.meal_xp)
	var after=out.profile;var n=int(after.inventory[id])-1
	if n==0:after.inventory.erase(id)
	else:after.inventory[id]=n
	if not discard:
		var acc=XPProgress.apply_hero(after,int(settings.meal_xp),level_xp)
		if not acc.ok or acc.accepted<=0:return no("人物经验未核或等级已满；未食用。")
		out.message="已食用 "+items[id].name+"，人物获得本机经验%d。"%acc.accepted
	return out
