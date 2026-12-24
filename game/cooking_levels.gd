extends RefCounted
## Native 5670 profession IDs and level curves. Distinguishes the eight recipes' actual
## cuisines from a ninth dessert definition with no original recipe/UI coverage in this source.
const DB=preload("res://runtime/content_db.gd")
const TYPES={1:"鲁菜",2:"粤菜",3:"川菜",4:"湘菜",5:"闽菜",6:"浙菜",7:"苏菜",8:"徽菜"}
const FILES=["ViceProfessionType.ini","ViceProfessionLevel.ini","ViceProfChefGui.ini","ViceProfChef.ini"]
var db=DB.new()
var levels={}
var titles={}
var files=[]
var why=""
var sig=""
func prepare(root:String)->bool:
	db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	levels={};titles={};files=[];sig=""
	var decoded={}
	for name in FILES:
		var p=db._safe_file(["ini",name])
		var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>1048576:why="缺原菜系职业等级、类型或GUI映射。";return false
		var b=f.get_buffer(f.get_length())
		if b.has(0):return false
		decoded[name]=db._decode(b,db._utf8_probe(b))
		files.append({"path":p,"size":b.size(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	var types={}
	for line in decoded[FILES[0]].split("\n"):
		var a=line.strip_edges().split(" ",false)
		if a.is_empty():continue
		if not a[0].is_valid_int():return false
		var c=int(a[0])-2000
		if not TYPES.has(c):continue
		if a.size()!=13 or types.has(c) or a[1]!=TYPES[c]+"厨师" or a[12]!=a[1]:return false
		types[c]=a[1]
	var raw={}
	for line in decoded[FILES[1]].split("\n"):
		var a=line.strip_edges().split(" ",false)
		if a.is_empty():continue
		if a.size()<6 or not a[1].is_valid_int():return false
		var c=int(a[1])-2000
		if not TYPES.has(c):continue
		if a.size()!=27:return false
		for pos in [0,1,2,3,4,5]:
			if not a[pos].is_valid_int() or str(int(a[pos]))!=a[pos]:return false
		var grade=int(a[2]);var min_hero=int(a[3]);var next_xp=int(a[5])
		if grade<1 or grade>10 or min_hero<1 or min_hero>250 or (grade<10 and (next_xp<1 or next_xp>1000000000)) or (grade==10 and next_xp!=0):return false
		if not raw.has(c):raw[c]={}
		if raw[c].has(grade):return false
		raw[c][grade]={"hero":min_hero,"next":next_xp}
	if types.size()!=8 or raw.size()!=8:return false
	var gui={}
	var group=""
	for ln in decoded[FILES[2]].split("\n"):
		var s=ln.strip_edges()
		if s.begins_with("["):group=s;continue
		if group!="[Cuisine]" or not s.contains("="):continue
		var a=s.split("=",true,1)
		if not a[0].is_valid_int() or gui.has(int(a[0])):return false
		gui[int(a[0])]=a[1]
	if gui.size()!=8:return false
	for c in TYPES:
		if gui.get(c,"")!=TYPES[c].left(1) or raw[c].size()!=10:return false
		levels[c]=[];var prev=0;var xp=0
		for g in range(1,11):
			var r=raw[c].get(g,{})
			if r.is_empty() or int(r.hero)<=prev or (g>1 and g<10 and int(r.next)<=xp):return false
			levels[c].append({"hero":int(r.hero),"xp":xp});prev=r.hero;xp=r.next
	for ln in decoded[FILES[3]].split("\n"):
		var s=ln.strip_edges()
		if not s.begins_with("Level") or not s.contains("=") or s.begins_with("LevelAmt"):continue
		var a=s.split("=",true,1);var id=a[0].trim_prefix("Level")
		if not id.is_valid_int() or int(id)<1 or int(id)>10 or titles.has(int(id)) or a[1]=="" or a[1].length()>40:return false
		titles[int(id)]=a[1]
	if titles.size()!=10:return false
	sig=JSON.stringify([types,levels,titles,gui]).sha256_text();why="原八菜系各十级、人物等级和经验门槛已核。";return true
func fresh(deep:bool=false)->bool:
	if sig=="" or files.size()!=FILES.size():return false
	for f in files:
		if FileAccess.get_size(f.path)!=f.size or FileAccess.get_modified_time(f.path)!=f.mtime or (deep and FileAccess.get_sha256(f.path)!=f.sha):return false
	return true
