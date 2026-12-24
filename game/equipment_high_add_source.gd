extends RefCounted
## True 5670 advanced-addition limits and raw set/assist rows.
const DB=preload("res://runtime/content_db.gd")
const Parser=preload("res://game/equipment_refine_source.gd")
const PATHS=[["version.dat"],["ini","EquipCollect.ini"],["ini","ItemAdditionLimit.ini"],["ini","StrRes.ini"],["ini","skin","default","GUI.ini"],["ani","Control.Ani"]]
const LIMIT=14
const SET_NAMES={13:"御风",14:"镇海",15:"凌云",16:"傲世",17:"曜星",18:"追月"}
const STAT_NAMES=["hp","mp","atk","def","spd"]
const LAYOUT={"0-1875":[135,107,490,385],"1875-5420":[215,60,101,102],"1875-5421":[365,60,101,102],"1875-5422":[290,175,101,102],"1875-5423":[111,455,121,27],"1875-5424":[200,347,80,27],"1875-5426":[89,408,168,21],"1875-5431":[79,153,66,59],"1875-5432":[50,290,120,21],"1875-5433":[60,265,100,21],"1875-5434":[350,310,124,25]}
var root=""
var files=[]
var limits={}
var sets={}
var bonds={}
var layout={}
var error=""
func fail(s:String)->bool:error=s;files=[];limits={};sets={};bonds={};layout={};return false
func current(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];limits={};sets={};bonds={};layout={};error=""
	if not root.is_absolute_path():return fail("缺本机实际原根。")
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=[]
	for i in PATHS.size():
		var p=db._safe_file(PATHS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,2097152,16777216,8388608,8388608][i]:return fail("高级追加原文件缺失："+"/".join(PATHS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
		data.append(db._decode(f.get_buffer(f.get_length()),false))
	if data[0].strip_edges()!="5670":return fail("原版本未核。")
	var parser=Parser.new()
	for l in data[2].split("\n",false):
		var f=l.strip_edges().replace("\t"," ").split(" ",false)
		if f.is_empty():continue
		if f.size()!=2 or not Parser.num(f[0],8003020) or (f[0].length()!=6 and f[0]!="8003020") or f[1]!="14" or limits.has(f[0]):return fail("当前真实高阶限制表不同，不默认开放更高级。")
		limits[f[0]]=14
	if limits.size()!=791:return fail("真实当前高阶限制表不齐。")
	for clue in ["258746=","副品不损耗，主品需要一定时间净化","258753=对不起，绑定的装备不可进行合成","258754=副合成位装备与主合成位装备的追加等级不匹配","258759=合成失败，受到","下次合成成功率增加","258760=清除净化时间需要消耗","281646=镶嵌龙魂的装备不允许作为追加的副材料"]:
		if not data[3].contains(clue):return fail("高追加原合成/净化提示缺失。")
	for l in parser.section(data[1],"Effect").split("\n",false):
		var ln=l.strip_edges()
		if ln.is_empty() or ln.begins_with(";"):continue
		var f=ln.replace("\t"," ").split(" ",false)
		if f.size()!=11:return fail("原套装字段数不吻合。")
		for a in f:
			if not Parser.num(a,1000000):return fail("原套装数值异常。")
		var rank=int(f[0]);var n=int(f[1]);var key=str(rank)+"/"+str(n)
		if rank not in SET_NAMES or n<1 or n>10 or sets.has(key) or f[6]!="0" or f[7]!="0" or f[8]!="0":return fail("原套装阶/人数或未知属性列异常。")
		sets[key]={"rank":rank,"count":n,"stats":[int(f[2]),int(f[3]),int(f[4]),int(f[5]),int(f[9])],"battle_power":int(f[10])}
	if sets.size()!=60 or sets["13/1"].stats!=[150,20,100,60,50] or sets["14/1"].stats!=[200,20,130,80,60]:return fail("原60套装数据缺失。")
	var names={}
	for l in parser.section(data[1],"AddLevel").split("\n",false):
		var ln=l.strip_edges()
		if ln.is_empty() or ln.begins_with(";"):continue
		var f=ln.replace("\t"," ").split(" ",false)
		if f.size()<2 or not Parser.num(f[0],20):return fail("原套装名登记异常。")
		var rank=int(f[0])
		if rank in SET_NAMES:
			if f[1]!=SET_NAMES[rank] or names.has(rank):return fail("原套装名称不吻合。")
			names[rank]=true
	if names.size()!=6:return fail("原高套装名不齐。")
	for l in parser.section(data[1],"Bond").split("\n",false):
		var ln=l.strip_edges()
		if ln.is_empty() or ln.begins_with(";"):continue
		var f=ln.replace("\t"," ").split(" ",false)
		if f.size()!=7:return fail("原失败祈祷字段异常。")
		for i in 6:
			if not f[i].is_valid_int() or int(f[i])<0:return fail("原祈祷值异常。")
		var rank=int(f[0]);var count=int(f[1])
		if rank==0:continue
		if rank<12 or rank>17 or count>100 or int(f[2])>100 or int(f[3])<1:return fail("原祈祷行不同。")
		if not bonds.has(rank):bonds[rank]={}
		if bonds[rank].has(count):return fail("原祈祷重号。")
		bonds[rank][count]={"rank":rank,"failures":count,"bonus_percent":int(f[2]),"original_spirit_fee":int(f[3]),"model":int(f[4]),"script":int(f[5]),"name":f[6],"sha":" ".join(f).sha256_text()}
	var counts={12:12,13:12,14:15,15:16,16:16,17:16}
	for rank in counts:
		if not bonds.has(rank) or bonds[rank].size()!=counts[rank]:return fail("原各阶祈祷记录不齐。")
		for n in counts[rank]:
			if not bonds[rank].has(n):return fail("原失败次数缺阶。")
	if bonds[12][0].bonus_percent!=0 or bonds[12][0].original_spirit_fee!=168 or bonds[12][1].bonus_percent!=2 or bonds[13][0].original_spirit_fee!=198:return fail("原关键祈祷值不符。")
	for k in LAYOUT:
		var f={}
		for l in parser.section(data[4],k).split("\n",false):
			var ln=l.strip_edges()
			if ln.contains("="):f[ln.get_slice("=",0)]=ln.substr(ln.find("=")+1)
		var g=[]
		for k_ in ["x","y","w","h"]:
			if not Parser.num(str(f.get(k_,"")),4096):return fail("高级追加原界面坐标缺证。")
			g.append(int(f[k_]))
		if g!=LAYOUT[k]:return fail("高级追加窗原坐标不同。")
		layout[k]=g
	for k in ["ExAdd_MainBG","ExAdd_CombiningBtn","ExAdd_EmoneyIco","ExAdd_NpcBG"]:
		if not parser.section(data[5],k).contains("Frame0=data/interface/ExAdd/"):return fail("原高追加皮肤/币种登记缺失。")
	return current(true) or fail("读取期间原资料变化。")
func limit(id:String)->int:
	return int(limits.get(id.left(5)+"0",0)) if id.length()==6 and Parser.num(id,999999) and id.right(1) in ["0","1","2","3","4"] else 0
func bond(rank:int,failures:int)->Dictionary:
	var r=bonds.get(rank,{})
	return r.get(mini(failures,r.size()-1),{}) if not r.is_empty() else {}
func piece_ok(id:String,piece:Dictionary)->bool:
	var rank=int(piece.get("rank",0));var x=piece.get("advanced_add",{})
	if rank<12 or rank>limit(id) or x.is_empty() or int(x.get("stage",0))!=rank:return false
	if rank>=13:
		var q=x.get("promotion",{});var f=bond(rank-1,int(q.get("prior_failures",-1)));var donor=str(q.get("donor_id",""))
		if f.is_empty() or q.get("bond_sha")!=f.sha or q.get("from_rank")!=rank-1 or donor.left(3)!=id.left(3) or limit(donor)<rank-1 or q.get("donor_uid")==piece.get("uid"):return false
	elif not x.get("promotion",{}).is_empty():return false
	if int(x.failures)>0 and bond(rank,int(x.failures)).is_empty():return false
	return true
