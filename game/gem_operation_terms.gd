extends RefCounted
## Only original statements needed on the selected host. Never execute imported content.
const DB=preload("res://runtime/content_db.gd")
const Subset=preload("res://game/forge_source_sections.gd")
const FILES=[["version.dat"],["ini","StrRes.ini"],["ani","Control.Ani"]]
const FEE=10000
const LINES={"10380":"确定取出宝石","10381":"宝石将损坏","200890":"金币不足，您需要支付%d万的金币作为宝石镶嵌的费用。武器/装备每镶嵌一颗宝石需要支付1万枚金币的手续费。","200891":"%s并未镶嵌宝石。","200892":"宝石被拆除之后，将会消失。确定要将该宝石拆除吗？","200893":"%s拆除宝石工序完成。","200894":"请选择您所要拆除的宝石。","200895":"可以镶嵌两个宝石","200896":"镶嵌宝石1  %s","200897":"镶嵌宝石2  %s"}
var source:=""
var good:=false
var marks:Array=[]
func current(deep:=false)->bool:
	if not good or marks.size()!=FILES.size():return false
	var db=DB.new();db.root_path=source
	for i in FILES.size():
		var path=db._safe_file(FILES[i]);var a=marks[i];if path=="" or path!=a[0] or FileAccess.get_modified_time(path)!=a[2]:return false
		var f=FileAccess.open(path,FileAccess.READ);if f==null or f.get_length()!=a[1] or (deep and FileAccess.get_sha256(path)!=a[3]):return false
	return true
func load_local(src:String)->bool:
	source=src;marks=[];good=false
	var db=DB.new();db.root_path=src;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	for i in FILES.size():
		var path=db._safe_file(FILES[i]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,16777216,8388608][i]:return false
		var raw=f.get_buffer(f.get_length());if raw.has(0):return false
		if i==0 and raw.get_string_from_ascii().strip_edges()!="5670":return false
		if i==1:
			var lines=Subset.subset(raw,LINES.keys(),false,db).replace("\r","").split("\n",false)
			if lines.size()!=LINES.size():return false
			for key in LINES:
				if not lines.has(key+"="+LINES[key]):return false
		if i==2:
			var t=Subset.subset(raw,["Gem_BackoutBtn"],true,db).replace("\r","").split("\n",false)
			if not t.has("FrameAmount=4"):return false
			var skins=["Normal","Click","UnClick","Emboss"]
			for j in skins.size():
				if not t.has("Frame%d=data/interface/gem/BackoutBtn%s.dds"%[j,skins[j]]):return false
		marks.append([path,raw.size(),FileAccess.get_modified_time(path),FileAccess.get_sha256(path)])
	good=true;return true
