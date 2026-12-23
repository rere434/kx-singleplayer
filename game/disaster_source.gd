extends RefCounted
## 5670 source/preflight only. A path present is not a successful render, nor
## proof of the server's monster wave IDs or a complete quest/ascension contract.
const Yuan=preload("res://game/yuan_ying.gd")
const Safe=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const MAPS={"1000":"centercity03","2050":"","2070":"","2080":"","10096":"taken03","10097":"dxt"}
# Known candidate type/look chains. Only a matching original row can authorize
# this preview; multiple same-name enemy rows are not an original wave ID.
const ENEMIES=[
	["24173","天兵","860400","541"],["24174","多闻天王","807400","573"],
	["24175","广目天王","807500","575"],["24176","持国天王","807600","576"],
	["24177","增广天王","807700","577"],["24178","托塔天王李靖","807800","574"],
	["24147","天兵破斩","806100","309"],["24148","天将金刚","805700","314"],
	["24149","天兵猛士","860200","303"],["24150","天将神威","226400","458"]]
const ICON="data/interface/main/acrossbtnnormal.dds"
const BUTTONS={"main_acrossbtn":"data/interface/main/acrossbtn","main_gotofly01btn":"data/interface/main/gotofly01btn","disaster_calmnessbtn":"data/interface/disaster/calmnessbtn","disaster_challengebtn":"data/interface/disaster/challengebtn","disaster_gotoflybtn":"data/interface/disaster/gotoflybtn","disaster_preparebtn":"data/interface/disaster/preparebtn"}
const BACKGROUNDS={"disaster_disasterbg":"data/interface/disaster/disasterbg.dds","disaster_behavebg":"data/interface/disaster/behavebg.dds"}
const SUFFIX=["normal","click","unclick","emboss"]
const MODEL_FILES=["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]
const LIGHTNING=[10,15,20,25,30,35,40,50,65]
const SOLDIERS=[1,2,3,4,5,5,5,5,5]
const KINGS=[0,0,0,0,1,2,3,4,4]
const KING_STARS=[0,0,0,0,10,25,40,55,60]
var root_path:=""
var _codec=Codec.new()

func _rows(file:String,wanted:Array,fields:Array,cap:int=8*1024*1024)->Dictionary:
	var b=Yuan.read(root_path,file,cap)
	if b.is_empty() or b.find(0)>=0:return {}
	var pos=0;var rows={};var current="";var utf=_codec._utf8_probe(b)
	while pos<b.size():
		var stop=b.find(10,pos)
		if stop<0:stop=b.size()
		if pos==0 and stop>3 and b[0]==239 and b[1]==187 and b[2]==191:pos+=3
		if stop>pos and b[pos]==91:
			current=""
			if stop-pos<=96:
				var key=b.slice(pos,stop).get_string_from_ascii().strip_edges().to_lower()
				if key.begins_with("[") and key.ends_with("]"):
					key=key.substr(1,key.length()-2)
					if key in wanted:
						if rows.has(key):return {}
						rows[key]={};current=key
		elif current!="" and stop>pos:
			if stop-pos>16384:return {}
			var line=_codec._decode(b.slice(pos,stop),utf).strip_edges();var k=line.get_slice("=",0).to_lower()
			if k in fields and line.contains("="):
				if rows[current].has(k):return {}
				rows[current][k]=line.substr(line.find("=")+1)
		pos=stop+1
	return rows

func _records(file:String,ids:Array,separator:String,cap:int)->Dictionary:
	var b=Yuan.read(root_path,file,cap)
	if b.is_empty() or b.find(0)>=0:return {}
	var pos=0;var found={};var utf=_codec._utf8_probe(b)
	while pos<b.size():
		var stop=b.find(10,pos)
		if stop<0:stop=b.size()
		var delim=b.find(separator.to_ascii_buffer()[0],pos)
		if delim>=pos and delim<stop and delim-pos<=12:
			var id=b.slice(pos,delim).get_string_from_ascii().strip_edges()
			if id in ids:
				if found.has(id) or stop-pos>32768:return {}
				var row=_codec._decode(b.slice(pos,stop),utf).strip_edges()
				found[id]=Array(row.replace("\t"," ").split(" ",false)) if separator==" " else Array(row.split("\t",true))
		pos=stop+1
	return found

func _path_state(rel:String)->String:
	var f=Safe.file(root_path,rel)
	if f.is_empty():return "缺失或路径不唯一"
	var h=FileAccess.open(f,FileAccess.READ)
	return "文件已定位" if h and h.get_length()>0 else "空文件或无法读取"

func _maps(rows:Dictionary)->Array:
	var out=[]
	for id in MAPS:
		var row=rows.get(id,{})
		var rel=str(row.get("file","")).replace("\\","/").to_lower()
		var expected=MAPS[id]
		var evidence={"id":id,"path":rel,"state":"映射不符","pul":"","grid":[]}
		if not rel.begins_with("map/map/") or not rel.ends_with(".dmap") or rel.count("/")!=2 or not rel.get_file().get_basename().is_valid_filename() or (expected!="" and rel.get_file().get_basename()!=expected):
			out.append(evidence);continue
		evidence.state=_path_state(rel)
		if evidence.state=="文件已定位":
			# Bound the actual DMAP header instead of claiming the PUL path from
			# a screenshot/manifest. No huge terrain scan in a UI callback.
			var f=FileAccess.open(Safe.file(root_path,rel),FileAccess.READ)
			if not f or f.get_length()<276:evidence.state="原图头异常";out.append(evidence);continue
			var b=f.get_buffer(276)
			var w=b.decode_u32(268);var h=b.decode_u32(272)
			if b.decode_u32(0)!=1005 or w<1 or h<1 or w>8192 or h>8192 or w*h>4000000 or 276+(6*w+4)*h+8>f.get_length():
				evidence.state="原图格式或格网异常";out.append(evidence);continue
			var off=8
			while off<268 and b[off]>0:off+=1
			var pul=b.slice(8,off).get_string_from_ascii().replace("\\","/")
			evidence.pul=pul;evidence.grid=[w,h]
			evidence.state="DMAP头已核，主图块 "+_path_state(pul)+"；未解像素"
		out.append(evidence)
	return out

func inspect(base:String)->Dictionary:
	root_path=base
	if Yuan.read(base,"version.dat").get_string_from_ascii().strip_edges()!="5670":return {"ok":false,"message":"只核验已知5670明文源；不跨版本猜测。"}
	_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var qids=[]
	for i in range(7742,7761):qids.append("quest_id:"+str(i))
	var quests=_rows("ini/Questinfo.dat",qids,["name","type","lv_min","prequest","beginnpcid","finishnpcid","intentamount"])
	var valid=[]
	for i in range(7742,7761):
		var q=quests.get("quest_id:"+str(i),{});var predecessor=1 if i==7742 else (7749 if i in [7751,7752,7753,7754] else (7750 if i==7755 else i-1))
		if q.get("prequest")!=str(predecessor) or q.get("type")!="88" or q.get("lv_min")!=("130" if i==7742 else "70") or str(q.get("name","")).is_empty() or str(q.get("beginnpcid","")).is_empty() or str(q.get("finishnpcid","")).is_empty():continue
		valid.append({"id":i,"title":q.name,"predecessor":predecessor,"level":int(q.lv_min),"from":q.beginnpcid,"to":q.finishnpcid})
	var map_rows=_rows("ini/GameMap.dat",MAPS.keys(),["file"])
	var monsters=[];var types=[]
	for m in ENEMIES:monsters.append(m[0]);types.append(m[2])
	var mon=_records("ini/monstertype.ini",monsters," ",4*1024*1024)
	var pets=_records("ini/EudemonType.ini",types,"\t",4*1024*1024)
	var enemies=[]
	for m in ENEMIES:
		var row=mon.get(m[0],[]);var t=pets.get(m[2],[]);var matched=row.size()>=3 and row[1]==m[1] and row[2]==m[2] and t.size()>=81 and t[79]==m[3]
		var e={"id":m[0],"name":m[1],"type":m[2],"look":m[3],"matched":matched,"present":0,"need":MODEL_FILES.size(),"missing":[]}
		if matched:
			for leaf in MODEL_FILES:
				var rel="c3/monster/"+m[3]+"/"+leaf
				if _path_state(rel)=="文件已定位":e.present+=1
				else:e.missing.append(rel)
		enemies.append(e)
	var keys=BUTTONS.keys()+BACKGROUNDS.keys()
	var ar=_rows("ani/Control.Ani",keys,["frameamount","frame0","frame1","frame2","frame3"],32*1024*1024)
	var ui=[]
	for k in keys:
		var wanted=[]
		if BUTTONS.has(k):
			for s in SUFFIX:wanted.append(BUTTONS[k]+s+".dds")
		else:wanted.append(BACKGROUNDS[k])
		var a=ar.get(k,{})
		for i in wanted.size():
			var path=wanted[i]
			var match_=a.get("frameamount")==str(wanted.size()) and str(a.get("frame"+str(i),"")).replace("\\","/").to_lower()==path
			ui.append({"key":k,"path":path,"state":_path_state(path) if match_ else "原ANI映射不符","matched":match_})
	return {"ok":true,"quest_rows":valid,"quest_expected":19,"maps":_maps(map_rows),"enemies":enemies,"ui":ui,
		"official_attempt_cap":1,"original_waves":[1,2,3,4,6,7,8,9,10],"startable":false,
		"reason":"全部修真及九战结算未接入；这只是原件预检，不能消耗天劫次数、授予待飞升或飞升。"}
