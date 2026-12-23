extends RefCounted
## Explicit external item.look overrides. An absent row does NOT prove a default.
static func six(s:String)->bool:
	if s.length()!=6:return false
	for c in s.to_utf8_buffer():
		if c<48 or c>57:return false
	return true
static func index(text:String)->Dictionary:
	var rows:Dictionary={}
	for raw in text.replace("\r","").split("\n",false):
		var s=raw.strip_edges().trim_prefix("\uFEFF")
		if s.begins_with(";") or s.begins_with("#") or s.count("=")<1:continue
		var split=s.find("=");var key=s.left(split).strip_edges();var v=s.substr(split+1).strip_edges()
		if key.count(".")!=1 or not six(key.get_slice(".",0)) or not key.get_slice(".",1) in ["1","2","3","4","5"]:continue
		rows[key]="" if rows.has(key) or not six(v) else v
	return rows
static func look_up(rows:Dictionary,item:String,look:int)->Dictionary:
	var k="%s.%d"%[item,look]
	if not rows.has(k):return {"ok":false,"code":"no_override","message":"本机缺 "+k+" 的明确外观映射；原客户端是否用默认外观未知。"}
	if rows[k]=="":return {"ok":false,"code":"ambiguous","message":"此体形外观行重复或编号格式无效。"}
	return {"ok":true,"code":"explicit","id":rows[k]}
static func file_map(db)->Dictionary:
	var p:String=db._safe_file(["ini","weaponadjustbylook.ini"])
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	return index(f.get_as_text()) if f and f.get_length()>0 and f.get_length()<=1048576 else {}
static func section_value(text:String,required_section:String,key:String,want:String)->bool:
	var active=false;var sections=0;var hits=0;var matched=false
	for raw in text.replace("\r","").split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):
			active=s==required_section
			if active:sections+=1
		elif active and s.count("=")==1 and s.get_slice("=",0).strip_edges()==key:
			hits+=1;matched=s.get_slice("=",1).strip_edges()==want
	return sections==1 and hits==1 and matched
