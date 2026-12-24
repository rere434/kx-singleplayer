extends RefCounted
## Original material, two distinct vendors/currencies, real client conditions,
## layout registrations. A source read never opens the original item's action.
const Quick=preload("res://game/forge_source_sections.gd")
const ID="8003060"
const GIFT="2015614"
const Db=preload("res://runtime/content_db.gd")
const Parser=preload("res://game/equipment_refine_source.gd")
const FILES=["version.dat","ini/shop.dat","ini/sdb_tsv/ItemType.tsv","ini/StrRes.ini","ini/skin/default/GUI.ini","ani/Control.Ani","ani/ItemMinIcon.Ani"]
const GUI={"0-1844":[396,90,295,326],"1844-5371":[88,11,66,25],"1844-5372":[12,10,29,25],"1844-5373":[255,10,29,25],"1844-5374":[34,58,98,99],"1844-5375":[156,89,98,98],"1844-5376":[57,216,45,46],"1844-5377":[112,199,156,64],"1844-5378":[48,288,66,27],"1844-5379":[175,288,65,27],"0-1845":[236,132,164,139],"1845-5373":[16,94,137,31],"1845-5374":[82,44,56,23],"1845-5375":[17,44,44,44],"1845-5376":[93,68,34,21]}
var root="";var files=[];var price=0;var layout={};var gift_facts={};var error=""
func copy_known(other)->void:
	root=other.root;files=other.files.duplicate(true);price=other.price;layout=other.layout.duplicate(true);gift_facts=other.gift_facts.duplicate(true);error=""
func try_copy(other,path:String)->bool:
	if other==null or other.root!=path or other.price<1 or other.layout.size()!=GUI.size() or not other.fresh(true):return false
	copy_known(other);return true
func stop(why:String)->bool:files=[];price=0;layout={};gift_facts={};error=why;return false
func fresh(deep:=false)->bool:
	if files.size()!=FILES.size():return false
	var db=Db.new();db.root_path=root
	for i in files.size():
		var s=files[i];var p=db._safe_file(Array(FILES[i].split("/")));var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=s.path or f.get_length()!=s.size or FileAccess.get_modified_time(p)!=s.time or (deep and FileAccess.get_sha256(p)!=s.sha):return false
	return true
static func fields(s:String)->Dictionary:
	var out={}
	for line in s.split("\n",false):
		var t=line.strip_edges()
		if t=="" or not t.contains("="):continue
		var k=t.get_slice("=",0)
		if out.has(k):return {}
		out[k]=t.substr(k.length()+1)
	return out
func load_local(path:String)->bool:
	root=path;stop("");var db=Db.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not path.is_absolute_path() or not db._cp is String:return stop("原文件根或编码映射不可用。")
	var data=[]
	for i in FILES.size():
		var p=db._safe_file(Array(FILES[i].split("/")));var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432,16777216,8388608,8388608,16777216][i]:return stop("缺可读原表："+FILES[i])
		var r=f.get_buffer(f.get_length())
		if r.has(0):return stop("原文件包含无效字节。")
		files.append({"path":p,"size":f.get_length(),"time":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		match i:
			0:data.append(r.get_string_from_ascii())
			1:data.append(Quick.subset(r,["Shop37","Shop371"],true,db))
			2:data.append(r.get_string_from_utf8())
			3:data.append(Quick.subset(r,["258540","258541","258542","258543","258546","258547"],false,db))
			4:data.append(Quick.subset(r,GUI.keys(),true,db))
			5:data.append(Quick.subset(r,["Equip_degradeBtn","Equip_Equipdegrade1BG","Equip_Equipdegrade2BG","Vip_PavoninePic"],true,db))
			6:data.append(Quick.subset(r,["Item"+ID],true,db))
	if data[0].strip_edges()!="5670":return stop("只核实5670。")
	var parser=Parser.new();var sale=fields(parser.section(data[1],"Shop37"));var arena=fields(parser.section(data[1],"Shop371"))
	if sale.get("ID")!="6999" or sale.get("Name")!="VIP商城掌柜" or sale.get("Type")!="29" or sale.get("Item2")!="8003060,5,15":return stop("五彩石原VIP货位不同；未把原资格等同单机。")
	var rows={};var ls=data[2].split("\n",false);var head=ls[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t",true)
	var keys=["uID","szName","strDesc","uPrice","uEmoneyPrice","unArenaTLPrice","uIDAction","uAmountLimit","ucUseRule","ucRequiredProfession","ucRequiredSex","usRequiredLevel"]
	for k in keys:
		if head.count(k)!=1:return stop("原物品字段缺损。")
	for i in range(1,ls.size()):
		var l=ls[i].trim_suffix("\r");var id=l.get_slice("\t",head.find("uID"))
		if id not in [ID,GIFT]:continue
		var a=l.split("\t",true);var row={}
		if a.size()!=head.size() or rows.has(id):return stop("五彩石原行重复或缺列。")
		for k in keys:row[k]=a[head.find(k)]
		rows[id]=row
	var bare=rows.get(ID,{})
	if bare.get("szName")!="五彩石" or bare.get("uEmoneyPrice")!="380" or bare.get("uPrice")!="0" or bare.get("unArenaTLPrice")!="0" or bare.get("uAmountLimit")!="1" or not str(bare.get("strDesc","")).contains("降低其1个装备等级") or not str(bare.get("strDesc","")).contains("童小灵"):return stop("原裸石的币种、单价、用途不同。")
	for k in ["uIDAction","ucUseRule","ucRequiredProfession","ucRequiredSex","usRequiredLevel"]:
		if bare.get(k)!="0":return stop("裸石有未验证的额外限制。")
	var gift=rows.get(GIFT,{})
	if arena.get("ID")=="1511" and arena.get("Name")=="竞技积分商店" and arena.get("Item11")=="2015614,0,5" and gift.get("szName")=="五彩石礼包" and gift.get("uEmoneyPrice")=="0" and gift.get("unArenaTLPrice")=="380" and gift.get("uIDAction")=="9200000":gift_facts={"id":GIFT,"arena":380,"enabled":false}
	for clue in ["258540=该物品不能用于降级。","258541=该物品耐久度未满，请修理。","258542=%s已经是最低等级的装备，无法进行降级。","258543=请放入想要降级的装备和五彩石","258546=装备等级降低成功，%s降低为%s，%d级装备。","258547=100%几率使装备降级。"]:
		if not data[3].contains(clue):return stop("缺原降级条件或成功提示。")
	for k in GUI:
		var form=fields(parser.section(data[4],k));var coord=[]
		for c in ["x","y","w","h"]:
			if not Parser.num(str(form.get(c,"")),4096):return stop("原降级坐标缺损。")
			coord.append(int(form[c]))
		if coord!=GUI[k]:return stop("原降级界面版式不同。")
		if (k=="0-1844" and form.get("AniSection")!="Equip_Equipdegrade1BG") or (k=="1844-5371" and form.get("Title")!="装备降级") or (k=="0-1845" and form.get("AniSection")!="Equip_Equipdegrade2BG") or (k=="1844-5378" and form.get("AniSection")!="Equip_degradeBtn"):return stop("原降级窗口身份不同。")
		layout[k]=coord
	for parts in [["Equip_degradeBtn","data/interface/degrade/degradeBtnNormal.dds"],["Equip_Equipdegrade1BG","data/interface/degrade/Equipdegrade1BG.dds"],["Equip_Equipdegrade2BG","data/interface/degrade/Equipdegrade2BG.dds"],["Vip_PavoninePic","data/interface/Vip/PavoninePic.dds"]]:
		if fields(parser.section(data[5],parts[0])).get("Frame0")!=parts[1]:return stop("降级原皮肤链接缺损。")
	if fields(parser.section(data[6],"Item"+ID)).get("Frame0")!="data/ItemMinIcon/8003060.dds":return stop("原裸石图标路径缺证。")
	price=int(bare.uEmoneyPrice);return fresh(true) or stop("读取中原源改变。")
