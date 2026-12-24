extends RefCounted
## External classic prescriptions + a clearly separate, finite offline source of ingredients.
const Db=preload("res://runtime/content_db.gd")
const Medicine=preload("res://game/battle_medicine.gd")
const KEY="singleplayer_alchemy"
const LOCAL="user://alchemy.local.json"
const Hygiene=preload("res://game/pet_hygiene.gd")
const Care=preload("res://game/pet_care.gd")
const Vital=preload("res://game/vital_draughts.gd")
const SleepDraught=preload("res://game/sleep_draughts.gd")
const Permanent=preload("res://game/permanent_draughts.gd")
const ExperienceDraught=preload("res://game/experience_draughts.gd")
const LEGACY_IDS=["10001","10002","10101","10102"]
const IDS=["10001","10002","10003","10004","10005","10006","10101","10102","10103","10104","10105","10201","10202","10203","10301","10302","10303","10601","10602","10603","10604","10605","10701","10702","10703","10704","10705","11001","11002","11003","11004","11005","10801","10802","10803","10804","10805","10901","10902","10903","10904","10905","11301","11302","11303","11304","11305","11101","11102","11103","11104","11105","11201","11202","11203","11204","11205","11401","11402","11403","11404","11405","11406","12101","12102","12103","12104","11801","11802","11803","11804","11805","11601","11602","11603","11604","11501","11502","11503","11504","11505","11506"]
# Product, native boiler grade, raw Time field, ordered native ingredients (each ×1).
const INDEX={
	"10001":["1100000",1,60,["4130001","4131301"]],
	"10002":["1100001",2,120,["4140202","1100000","4131702"]],
	"10003":["1100002",3,300,["4135103","1100001","4136303"]],
	"10004":["1100003",4,600,["4130004","1100002","4131304","4135704"]],
	"10005":["1100004",6,1800,["4140206","4133106","1100003","4135206","4135106"]],
	"10006":["1100005",8,4500,["4131708","4133908","1100004","4132108","4132208","4132708"]],
	"10101":["1100006",1,60,["4130001","4138601"]],
	"10102":["1100007",2,120,["4130302","1100006","4132702"]],
	"10103":["1100008",3,300,["4130303","1100007","4135103"]],
	"10104":["1100009",4,600,["4133104","4130004","1100008","4134404"]],
	"10105":["1100010",6,1800,["4132706","4130006","4139306","4140206","1100009"]],
	"10201":["1100011",1,30,["4138600","4137200"]],
	"10202":["1100012",2,120,["4130002","4138502","1100011"]],
	"10203":["1100013",4,600,["4135504","4134404","4140204","1100012"]],
	"10301":["1100014",1,30,["4136300","4133600"]],
	"10302":["1100015",2,120,["4131102","1100014","4134802"]],
	"10303":["1100016",4,600,["4136804","4133904","1100015","4137304"]],
	"10601":["1100025",2,120,["4136602","4131902","4139002"]],
	"10602":["1100026",3,300,["4131203","4130903","1100025"]],
	"10603":["1100027",4,600,["4137104","4135904","4135304","1100026"]],
	"10604":["1100028",6,1800,["4134206","4139406","1100027","4135606","4137906"]],
	"10605":["1100029",8,4500,["1100028","4131408","4131508","4132208","4130808","4136908"]],
	"10701":["1100030",2,120,["4133902","4135802","4132802"]],
	"10702":["1100031",3,300,["1100030","4138503","4138803"]],
	"10703":["1100032",4,600,["4136304","4139804","1100031","4131504"]],
	"10704":["1100033",6,1800,["4139306","4138406","4130806","4131606","1100032"]],
	"10705":["1100034",8,4500,["4132708","1100033","4135108","4139208","4137808","4140408"]],
	"11001":["1100045",2,120,["4136702","4137002","4137502"]],
	"11002":["1100046",3,300,["4132803","1100045","4131603"]],
	"11003":["1100047",4,600,["1100046","4139304","4133104","4138604"]],
	"11004":["1100048",6,1800,["4134506","4133806","4132006","1100047","4140206"]],
	"11005":["1100049",8,4500,["4134608","4132808","1100048","4133608","4134108","4140108"]],
	"10801":["1100035",2,120,["4138802","4134402","4132602"]],
	"10802":["1100036",3,300,["1100035","4133003","4138203"]],
	"10803":["1100037",4,600,["1100036","4130504","4133204","4130004"]],
	"10804":["1100038",6,1800,["1100037","4138606","4132806","4140206","4131606"]],
	"10805":["1100039",8,4500,["1100038","4130608","4132908","4139108","4138108","4137708"]],
	"10901":["1100040",2,120,["4133102","4131902","4130602"]],
	"10902":["1100041",3,300,["4136803","1100040","4138403"]],
	"10903":["1100042",4,600,["4134104","4140404","4132504","1100041"]],
	"10904":["1100043",6,1800,["4138906","4136306","4139806","1100042","4139906"]],
	"10905":["1100044",8,4500,["4131508","1100043","4133808","4138908","4138808","4133408"]],
	"11301":["1100060",2,120,["4138402","4140202","4133102"]],
	"11302":["1100061",3,300,["4132803","1100060","4134003"]],
	"11303":["1100062",4,600,["4131204","4132204","1100061","4130704"]],
	"11304":["1100063",5,1200,["4133305","4134905","1100062","4134305"]],
	"11305":["1100064",6,1800,["4130906","4131306","4137306","4135606","1100063"]],
	"11101":["1100050",2,120,["4133902","4132102","4137502"]],
	"11102":["1100051",3,300,["4131303","4131903","1100050"]],
	"11103":["1100052",4,600,["4130404","4133904","4132504","1100051"]],
	"11104":["1100053",5,1200,["4138705","1100052","4139905","4131105"]],
	"11105":["1100054",6,1800,["4133806","4132006","4131406","4133706","1100053"]],
	"11201":["1100055",2,120,["4130602","4133202","4132402"]],
	"11202":["1100056",3,300,["1100055","4135103","4130303"]],
	"11203":["1100057",4,600,["4138404","4131404","1100056","4131904"]],
	"11204":["1100058",5,1200,["1100057","4140205","4133105","4133605"]],
	"11205":["1100059",6,1800,["1100058","4132706","4132106","4134406","4135606"]],
	"11401":["1100065",2,120,["4138702","4131202","4134202"]],
	"11402":["1100066",3,300,["4131403","1100065","4133503"]],
	"11403":["1100067",4,600,["4136704","4139804","4137204","1100066"]],
	"11404":["1100068",5,1200,["4138805","1100067","4139205","4133905"]],
	"11405":["1100069",6,1800,["4130806","1100068","4131106","4139306","4134006"]],
	"11406":["1100070",7,2400,["4137007","4134307","4140407","1100069","4131307"]],
	"12101":["1100102",1,60,["4139401","4131301"]],
	"12102":["1100103",2,120,["4138802","4130102","1100102"]],
	"12103":["1100104",3,300,["4138903","1100103","4133503"]],
	"12104":["1100105",4,600,["4139304","4131004","1100104","4136204"]],
	"11801":["1100087",5,1200,["4139405","4135205","4139705","4132105"]],
	"11802":["1100088",6,1800,["4133606","4138606","4133606","4140206","1100087"]],
	"11803":["1100089",7,2400,["4139207","4135107","4135607","4139507","1100088"]],
	"11804":["1100090",8,4500,["4137608","4133208","4133408","1100089","4133708","4133908"]],
	"11805":["1100091",9,7200,["4134009","4134309","4134509","4134709","4134909","1100090"]],
	"11601":["1100077",1,30,["4133000","4132800"]],
	"11602":["1100078",2,120,["1100077","4140202","4138602"]],
	"11603":["1100079",4,600,["4136404","1100078","4133104","4133604"]],
	"11604":["1100080",6,1800,["1100079","4132706","4130806","4135206","4134406"]],
	"11501":["1100071",2,120,["4133902","4130002","4136802"]],
	"11502":["1100072",3,300,["1100071","4133303","4137103"]],
	"11503":["1100073",4,600,["4134704","4132204","4135604","1100072"]],
	"11504":["1100074",5,1200,["4130905","4134805","1100073","4132405"]],
	"11505":["1100075",6,1800,["4138306","1100074","4131906","4138206","4138506"]],
	"11506":["1100076",7,2400,["4130107","4140307","1100075","4138007","4132807"]]
}
# Preserve the existing practice field's first seven stable locations and IDs.
const LEGACY_HERBS=["4130001","4131301","4140202","4131702","4138601","4130302","4132702"]
const HERBS={"4130001":"蒙玛象齿","4131301":"麝香","4140202":"雄黄","4131702":"灵蛇胆","4138601":"硫磺","4130302":"天鹅蛋","4132702":"睡莲","4135103":"三桑","4136303":"空青","4130004":"蒙玛象齿","4131304":"麝香","4135704":"枣肉","4140206":"雄黄","4133106":"蟠桃核","4135206":"吉云草","4135106":"三桑","4131708":"灵蛇胆","4133908":"湘妃李","4132108":"燕窝","4132208":"玄蜂翼","4132708":"睡莲","4130303":"天鹅蛋","4133104":"蟠桃核","4134404":"风声木","4132706":"睡莲","4130006":"蒙玛象齿","4139306":"玉屑","4136300":"空青","4133600":"曾青","4131102":"凤髓","4134802":"紫梨","4136804":"甘露","4133904":"湘妃李","4137304":"空桑","4136602":"真丹","4131902":"蜂蜜","4139002":"硝石","4131203":"玄明龙膏","4130903":"伏龙肝","4137104":"苦酒","4135904":"萝卜丝","4135304":"朱草","4134206":"接骨木","4139406":"金浆","4135606":"玉红草","4137906":"石绿","4131408":"雀血","4131508":"龙须","4130808":"雪蛤","4136908":"醋","4133902":"湘妃李","4135802":"碧螺春","4132802":"地曰草","4138503":"锡","4138803":"观音土","4136304":"空青","4139804":"冰晶","4131504":"龙须","4138406":"朱砂","4130806":"雪蛤","4131606":"金睛兽骨","4135108":"三桑","4139208":"钟乳石","4137808":"陶土","4140408":"云母","4136702":"神泥","4137002":"太乙余粮","4137502":"陈米","4132803":"地曰草","4131603":"金睛兽骨","4139304":"玉屑","4138604":"硫磺","4134506":"金银花","4133806":"蟠桃汁","4132006":"鹤卵","4134608":"雪莲子","4132808":"地曰草","4133608":"曾青","4134108":"寿木","4140108":"慈石","4138802":"观音土","4134402":"风声木","4132602":"雪鹿茸","4133003":"乌参","4138203":"铅","4130504":"干贝","4133204":"萝卜汁","4138606":"硫磺","4132806":"地曰草","4130608":"鲲鱼子","4132908":"相思果","4139108":"盐","4138108":"黄唇胶","4137708":"陈皮干","4133102":"蟠桃核","4130602":"鲲鱼子","4136803":"甘露","4138403":"朱砂","4134104":"寿木","4140404":"云母","4132504":"青狮灵肉","4138906":"银粉","4136306":"空青","4139806":"冰晶","4139906":"金化石","4133808":"蟠桃汁","4138908":"银粉","4138808":"观音土","4133408":"何首乌","4138402":"朱砂","4134003":"月桂木","4131204":"玄明龙膏","4132204":"玄蜂翼","4130704":"龙鳞","4133305":"千年人参","4134905":"灵芝","4134305":"香华梅","4130906":"伏龙肝","4131306":"麝香","4137306":"空桑","4132102":"燕窝","4131303":"麝香","4131903":"蜂蜜","4130404":"彩雀卵","4138705":"金粉","4139905":"金化石","4131105":"凤髓","4131406":"雀血","4133706":"不死草","4133202":"萝卜汁","4132402":"玄龟甲","4138404":"朱砂","4131404":"雀血","4131904":"蜂蜜","4140205":"雄黄","4133105":"蟠桃核","4133605":"曾青","4132106":"燕窝","4134406":"风声木","4138702":"金粉","4131202":"玄明龙膏","4134202":"接骨木","4131403":"雀血","4133503":"羊乌","4136704":"神泥","4137204":"黑蛟精","4138805":"观音土","4139205":"钟乳石","4133905":"湘妃李","4131106":"凤髓","4134006":"月桂木","4137007":"太乙余粮","4134307":"香华梅","4140407":"云母","4131307":"麝香","4139401":"金浆","4130102":"五色神牛尾","4138903":"银粉","4131004":"海龙肠","4136204":"罗汉果","4139405":"金浆","4135205":"吉云草","4139705":"紫石英","4132105":"燕窝","4133606":"曾青","4139207":"钟乳石","4135107":"三桑","4135607":"玉红草","4139507":"玄石脂","4137608":"玄水液","4133208":"萝卜汁","4133708":"不死草","4134009":"月桂木","4134309":"香华梅","4134509":"金银花","4134709":"采华草","4134909":"灵芝","4133000":"乌参","4132800":"地曰草","4138602":"硫磺","4136404":"饭粒","4133604":"曾青","4130002":"蒙玛象齿","4130107":"五色神牛尾","4130905":"伏龙肝","4131906":"蜂蜜","4132405":"玄龟甲","4132807":"地曰草","4133303":"千年人参","4134704":"采华草","4134805":"紫梨","4135604":"玉红草","4136802":"甘露","4137103":"苦酒","4138007":"苦荞","4138206":"铅","4138306":"水晶","4138506":"锡","4140307":"盐花","4138600":"硫磺","4137200":"黑蛟精","4138502":"锡"}
const CAP=999999
var recipes={}
var cfg={}
var med=Medicine.new()
var care=Care.new()
var hygiene=Hygiene.new()
var vital=Vital.new()
var resist=SleepDraught.new()
var permanent=Permanent.new()
var experience=ExperienceDraught.new()
var verified_herbs={}
var office=preload("res://game/office_transaction_bonus.gd").new()
var unavailable={}
var hashes={}
var db=Db.new()
var base=""
var reason=""
var stamps={}
var pending={}
var serial=0
var loaded=false
func ckint(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
func res(ok:bool,msg:String)->Dictionary:return {"ok":ok,"message":msg}
func bad(msg:String)->Dictionary:
	loaded=false;reason=msg;recipes.clear();pending.clear();return res(false,msg)
func stamp(p:String)->Array:
	if p=="":return []
	var f=FileAccess.open(p,FileAccess.READ)
	if not f:return []
	return [p,FileAccess.get_modified_time(p),f.get_length()]
func load_local(root_dir:String,override_path:String=LOCAL,medicine_override:String=Medicine.LOCAL)->Dictionary:
	loaded=false;reason="";recipes={};cfg={};stamps={};hashes={};verified_herbs={};unavailable={};pending={};base=root_dir;db.root_path=base
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://rules/alchemy_policy.json"))
	if not data is Dictionary or data.get("schema")!="kx.offline.field_alchemy/1":return bad("单机炼丹配置不可用。")
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>8192:return bad("炼丹覆盖文件太大或不能读取。")
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return bad("炼丹覆盖必须是JSON对象。")
		for k in j.data:
			if not k in ["enabled","first_tier_fee","second_tier_fee","boiler_grade","wins_per_extra_grade","higher_tier_surcharge"]:return bad("未知炼丹规则："+str(k))
			data[k]=j.data[k]
	if not data.get("enabled") is bool or not data.enabled or not ckint(data.get("first_tier_fee"),1,1000000) or not ckint(data.get("second_tier_fee"),1,1000000) or not ckint(data.get("boiler_grade"),1,9) or not ckint(data.get("wins_per_extra_grade"),1,100) or not ckint(data.get("higher_tier_surcharge"),0,1000000):return bad("炼丹已关闭，或品级/费用参数非法。")
	cfg=data
	if not med.load_source(base,medicine_override):return bad("战斗丹药未校验："+med.why)
	# A disabled or incomplete loyalty source does not disable the established HP/MP chain.
	care.load_source(base)
	hygiene.load_source(base)
	vital.load_source(base)
	resist.load_source(base)
	permanent.load_source(base)
	experience.load_source(base)
	var pp=db._safe_file(["ini","PrescriptionType.ini"])
	var tab=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var fp=FileAccess.open(pp,FileAccess.READ) if pp!="" else null
	if not fp or fp.get_length()>2097152:return bad("缺少可读的原丹方 PrescriptionType.ini。")
	var bytes=fp.get_buffer(fp.get_length());db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=db._decode(bytes,db._utf8_probe(bytes));var sections={};var cur=""
	for s in text.split("\n"):
		s=s.strip_edges()
		if s.begins_with("["):
			cur=s.substr(1,s.length()-2) if s.ends_with("]") else ""
			if cur in IDS:
				if sections.has(cur):return bad("原丹方段重复："+cur)
				sections[cur]={}
		elif cur in IDS and s.contains("="):
			var pos=s.find("=");var key=s.left(pos);var value=s.substr(pos+1)
			if sections[cur].has(key):return bad("原丹方字段重复："+cur+"/"+key)
			sections[cur][key]=value
	for id in IDS:
		var x=INDEX[id];var prod:String=x[0];var d:Dictionary=sections.get(id,{})
		if id=="10203":unavailable[id]="5670原方第四材料1100012但Num4=0，配比未核，锁方";continue
		var fact=product_fact(prod)
		var expected_name=item_name(prod)
		var valid_recipe=d.get("Name")==expected_name and d.get("Newitem")==prod and d.get("Newnum")=="1" and d.get("Boiler_lev")==str(x[1]) and d.get("Time")==str(x[2]) and d.get("Baby_num")=="0" and d.get("Prescription_Lev")=="0"
		if Hygiene.FACTS.has(prod):valid_recipe=valid_recipe and d.get("Explain")==Hygiene.FACTS[prod][2]
		if Vital.FACTS.has(prod):
			var native=Vital.FACTS[prod];var explanation=str(d.get("Explain",""))
			var tail=Vital.source_tail(native,"持续30分钟。")
			valid_recipe=valid_recipe and explanation.contains("人、元婴和幻兽") and explanation.ends_with(tail)
		if SleepDraught.family(prod)!="":valid_recipe=valid_recipe and str(d.get("Explain","")).ends_with(SleepDraught.tail(prod))
		if Permanent.FACTS.has(prod):valid_recipe=valid_recipe and d.get("Explain")==Permanent.FACTS[prod][3]
		if ExperienceDraught.FACTS.has(prod):valid_recipe=valid_recipe and d.get("Explain")==ExperienceDraught.FACTS[prod][4]
		for i in 9:
			var material=str(x[3][i]) if i<x[3].size() else "0"
			valid_recipe=valid_recipe and d.get("Item"+str(i+1))==material and d.get("Num"+str(i+1))==("0" if material=="0" else "1")
		if not valid_recipe:
			# Legacy malformed rows still fail closed; optional missing source only disables its chain.
			if id in LEGACY_IDS:return bad("原丹方缺项或本版本未审核："+id)
			unavailable[id]="原方或成药未核："+id;continue
		if fact.is_empty():unavailable[id]="成药记录或可用配置未核："+prod;continue
		recipes[id]={"product":prod,"name":str(d.Name),"grade":int(d.Boiler_lev),"time_field":int(d.Time),"ingredients":x[3].duplicate(),"stat":fact.stat,"amount":fact.amount,"medicine_level":medicine_level(id)}
	var t=FileAccess.open(tab,FileAccess.READ)
	if not t or t.get_length()>64*1024*1024:return bad("物品表缺失或超限。")
	var h=t.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var keys=["uID","szName","strTypeDesc"];var cols=[]
	for k in keys:
		if h.count(k)!=1:return bad("药材表头不兼容："+k)
		cols.append(h.find(k))
	var found={};var invalid={}
	var input=t.get_buffer(t.get_length()-t.get_position())
	if input.has(0):return bad("物品表不是明文。")
	for line in input.get_string_from_utf8().split("\n"):
		line=line.trim_suffix("\r")
		if cols[0]==0 and not HERBS.has(line.get_slice("\t",0)):continue
		if line.length()>32000:return bad("物品表行超长。")
		var row=line.split("\t")
		if row.size()<=cols[0] or not HERBS.has(row[cols[0]]):continue
		var id=row[cols[0]]
		if found.has(id) or row.size()!=h.size() or row[cols[1]]!=HERBS[id] or row[cols[2]]!="草药":invalid[id]=true
		else:found[id]=true
	for id in invalid:found.erase(id)
	for id in LEGACY_HERBS:
		if not found.has(id):return bad("既有七种投料草药未全部匹配："+id)
	verified_herbs=found
	# Recipe order is already topological within each branch.
	var products={}
	for id in IDS:
		if not recipes.has(id):continue
		for mat in recipes[id].ingredients:
			if not found.has(mat) and not products.has(mat):
				unavailable[id]="缺已核原料或前置方："+mat;recipes.erase(id);break
		if recipes.has(id):products[recipes[id].product]=true
	if recipes.is_empty():return bad("当前资源没有可核原方。")
	stamps={"recipe":stamp(pp),"item":stamp(tab)}
	hashes={"recipe":FileAccess.get_sha256(pp),"item":FileAccess.get_sha256(tab)}
	loaded=true;return res(true,"可查看本机原丹方。")
func ready(full:bool=false)->bool:
	var pp=db._safe_file(["ini","PrescriptionType.ini"]);var it=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	return loaded and med.available(base,true) and stamp(pp)==stamps["recipe"] and stamp(it)==stamps["item"] and (not full or FileAccess.get_sha256(pp)==hashes.recipe and FileAccess.get_sha256(it)==hashes.item)
func product_fact(id:String)->Dictionary:
	if med.items.has(id):return med.items[id]
	if hygiene.items.has(id):return hygiene.items[id]
	if care.items.has(id):return {"name":care.items[id].name,"amount":care.items[id].amount,"stat":"loyalty"}
	if vital.items.has(id):return vital.items[id]
	if resist.items.has(id):return resist.items[id]
	if permanent.items.has(id):return permanent.items[id]
	if experience.items.has(id) and experience.available_item(id):return experience.items[id]
	return {}
func medicine_level(id:String)->int:
	return 1 if id in ["10201","10301","11601"] else int(INDEX[id][1])+1
static func herb_name(id:String)->String:
	# Show the exact original ID suffix; don't substitute same-name variants.
	return str(HERBS.get(id,""))+"（尾号 "+id.right(1)+"）" if HERBS.has(id) else ""
func item_name(id:String)->String:
	if HERBS.has(id):return herb_name(id)
	if Hygiene.FACTS.has(id):return str(Hygiene.FACTS[id][0])
	if Care.FACTS.has(id):return str(Care.FACTS[id][0])
	if Vital.FACTS.has(id):return str(Vital.FACTS[id][0])
	if SleepDraught.family(id)!="":return str(SleepDraught.fact(id)[0])
	if Permanent.FACTS.has(id):return str(Permanent.FACTS[id][0])
	if ExperienceDraught.FACTS.has(id):return str(ExperienceDraught.FACTS[id][0])
	return str(Medicine.FACTS.get(id,["未知"])[0])
func fee(id:String)->int:
	var grade=int(recipes[id].grade)
	return int(cfg.first_tier_fee if grade==1 else cfg.second_tier_fee+(grade-2)*cfg.higher_tier_surcharge)
func earned(p:Dictionary)->int:
	var u={}
	for r in p.get("claimed",[]):
		if r is String and not r.is_empty():u[r]=true
	return mini(int(p.get("wins",0)),u.size())
func current_grade(p:Dictionary)->int:
	if not valid(p):return 0
	return mini(int(cfg.boiler_grade),2+earned(p)/int(cfg.wins_per_extra_grade))
func needed_wins(id:String)->int:
	return maxi(0,int(INDEX[id][1])-2)*int(cfg.wins_per_extra_grade)
func grade_gate(p:Dictionary,id:String)->Dictionary:
	if SleepDraught.family(INDEX[id][0])!="" and not resist.available_item(INDEX[id][0],base,true):return res(false,"该抗性丹组配置已关闭或原表改变，请重新载入。")
	if Permanent.FACTS.has(INDEX[id][0]) and not permanent.available_item(INDEX[id][0]):return res(false,"永久属性丹来源或本机规则改变，请重新载入。")
	if ExperienceDraught.FACTS.has(INDEX[id][0]) and not experience.available_item(INDEX[id][0]):return res(false,"经验丹来源或本机规则改变，请重新载入。")
	var grade=int(INDEX[id][1])
	if grade>int(cfg.boiler_grade):return res(false,"此方需%d级鼎；本机借鼎上限设为%d级。"%[grade,cfg.boiler_grade])
	if grade>current_grade(p):return res(false,"此方需%d级鼎；本机已领奖普通胜场累计还需%d（单机借鼎条件）。"%[grade,maxi(0,needed_wins(id)-earned(p))])
	return res(true,"借鼎已就绪。")
func herb_gate(p:Dictionary,id:String,verify:bool=true)->Dictionary:
	if not loaded or (verify and not ready()) or not valid(p) or not verified_herbs.has(id):return res(false,"该药材原记录未核，或原表已变更。")
	var gate=res(false,"该药材没有当前可核的丹方。")
	for r in IDS:
		if recipes.has(r) and id in recipes[r].ingredients:
			gate=grade_gate(p,r)
			if gate.ok:return gate
	return gate
func valid(p:Dictionary)->bool:
	if not p.get("inventory") is Dictionary or not p.get("claimed") is Array or not ckint(p.get("gold"),0,1000000000) or not ckint(p.get("wins"),0,100000000):return false
	for id in HERBS.keys()+Medicine.FACTS.keys()+Care.FACTS.keys()+Hygiene.FACTS.keys()+Vital.FACTS.keys()+SleepDraught.ids()+Permanent.FACTS.keys()+ExperienceDraught.FACTS.keys():
		if p.inventory.has(id) and not ckint(p.inventory[id],0,CAP):return false
	if not p.has(KEY):return true
	var l=p[KEY]
	return l is Dictionary and l.size()==2 and ckint(l.get("version"),1,1) and ckint(l.get("commissions"),0,100000000)
func remaining(p:Dictionary)->int:
	if not valid(p):return 0
	return maxi(0,earned(p)-int(p.get(KEY,{}).get("commissions",0)))
func check(p:Dictionary,id:String,kind:String,ordinary:bool)->Dictionary:
	if not ordinary or not ready():return res(false,"练手档、资料不齐或已更换时，不可委托或炼丹。请重新载入原资料。")
	if not recipes.has(id) or kind not in ["collect","craft"] or not valid(p):return res(false,"丹方、操作或背包状态无效。")
	var rec:Dictionary=recipes[id];var inv:Dictionary=p.inventory
	if rec.stat=="cleanliness" and (Hygiene.config()!=hygiene.cfg or not Hygiene.grade_source(base)):return res(false,"清洁配置或原等级表已变，请重新载入原资料。")
	var gate=grade_gate(p,id)
	if not gate.ok:return gate
	if kind=="collect":
		if remaining(p)<1:return res(false,"还没有可用的采药委托次数：打一场普通斗法并领取奖励。")
		if p.gold<fee(id):return res(false,"本机采药委托运费%d两，余额不足。"%fee(id))
	var needs=[];var quantities=ingredient_counts(rec.ingredients)
	for mat in quantities:
		var required=int(quantities[mat])
		if kind=="collect":
			if HERBS.has(mat) and int(inv.get(mat,0))+required>CAP:return res(false,"药材容量不足："+item_name(mat))
		elif int(inv.get(mat,0))<required:needs.append("%s（需%d份）"%[item_name(mat),required])
	if kind=="craft" and not needs.is_empty():return res(false,"缺少："+("、".join(needs))+"。委托只送草药；进阶方须先炼基础丹。")
	if kind=="collect":return res(true,"采买这份草药，消耗1次已领奖胜场资格及%d两？不含已炼成的基础丹。"%fee(id))
	var quality=office.quality_recipe(base,p,id,self)
	if quality.is_empty() or int(inv.get(quality.product,0))>=CAP:return res(false,"成药数量已达上限。")
	var r=res(true,"按上列份数消耗实际材料，炼成「%s」×1？%s"%[recipes[quality.id].name,quality.get("note","")])
	r.quality=quality
	return r
static func ingredient_counts(materials:Array)->Dictionary:
	var need={}
	for mat in materials:need[mat]=int(need.get(mat,0))+1
	return need
func quote(p:Dictionary,id:String,kind:String,ordinary:bool)->Dictionary:
	pending={};var out=check(p,id,kind,ordinary)
	if not out.ok:return out
	serial+=1;var counts={}
	for key in recipes[id].ingredients+[recipes[id].product]:counts[key]=int(p.inventory.get(key,0))
	if kind=="craft":counts[out.quality.product]=int(p.inventory.get(out.quality.product,0))
	pending={"token":serial,"id":id,"kind":kind,"counts":counts,"remaining":remaining(p),"gold":p.gold,"price":fee(id),"quality":out.get("quality",{})}
	out.token=serial;return out
func cancel()->void:pending={}
func commit(p:Dictionary,token:int,ordinary:bool,write:Callable)->Dictionary:
	if pending.get("token",-1)!=token or pending.is_empty():return res(false,"确认已取消、过期或已交付。")
	var q=pending.duplicate(true);pending={}
	if not ready(true):return res(false,"原表内容已改变，未执行。")
	var out=check(p,q.id,q.kind,ordinary)
	if not out.ok:return out
	if remaining(p)!=q.remaining or q.gold!=p.gold or fee(q.id)!=q.price or out.get("quality",{})!=q.quality:return res(false,"余额、委托次数、费用或实际炼丹军师效果已改变，请重新查看。")
	for id in q.counts:
		if int(p.inventory.get(id,0))!=q.counts[id]:return res(false,"相关物资已改变，请重新查看。")
	var after=p.duplicate(true);var inv:Dictionary=after.inventory;var rec:Dictionary=recipes[q.id]
	if q.kind=="collect":
		after.gold=int(after.gold)-fee(q.id);after[KEY]={"version":1,"commissions":int(p.get(KEY,{}).get("commissions",0))+1}
		for mat in ingredient_counts(rec.ingredients):
			if HERBS.has(mat):inv[mat]=int(inv.get(mat,0))+rec.ingredients.count(mat)
	else:
		for mat in ingredient_counts(rec.ingredients):
			var count=int(inv[mat])-rec.ingredients.count(mat)
			if count==0:inv.erase(mat)
			else:inv[mat]=count
		inv[q.quality.product]=int(inv.get(q.quality.product,0))+1
		rec=recipes[q.quality.id]
	if not write.is_valid():return res(false,"没有接上真实存档，未进行操作。")
	var persisted=write.call(after)
	if not persisted is Dictionary or persisted.get("ok")!=true:return res(false,"存档失败：银两、次数、原料、成药均未改变。")
	p.inventory=inv;p.gold=after.gold
	if after.has(KEY):p[KEY]=after[KEY]
	return res(true,"已付%d两，收到所选草药相应份数。"%q.price if q.kind=="collect" else "「%s」×1 已放入随身背包；%s。"%[rec.name,"捕兽与出征→幻兽照料可用" if rec.stat in ["loyalty","cleanliness"] else ("背包→经验丹可用" if rec.stat=="experience_pct" else ("背包→永久属性丹可用" if rec.stat=="permanent_point" else ("背包→临时丹药可用" if rec.stat in Vital.STATS else "普通斗法→辅助→道具可用")))])
