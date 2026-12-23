extends RefCounted
## Translates local rehearsal progress, never asserts online quest flags.
const Source=preload("res://game/source_quest.gd")
const Codec=preload("res://runtime/content_db.gd")
var logic
var profile:Dictionary
var root_path:String
var archives:Array=[]
var prepared:=false
var msg:=""
const FIELDS=["name","lv_min","lv_max","prequest","prize","intentiondesp","content","beginnpcid","finishnpcid"]
func setup(path:String,p:Dictionary,clue=null)->void:
	root_path=path;profile=p;archives.clear();prepared=false;msg="";logic=clue if clue!=null else Source.new()
	if clue==null:logic.load_local(path)
func phase()->int:return logic._phase(profile) if logic.rows.size()==2 and logic.error=="" else -1
func order_ids()->Array:return logic.cfg.get("quest_ids",[])
func state_for(id:String)->String:
	var f=phase();var i=order_ids().find(id)
	if f<0 or i<0:return "archive"
	var start=i*2
	if f>=start+2:return "done"
	if f==start+1:return "active"
	if f==start:return "available"
	return "locked"
func current_id()->String:
	var f=phase()
	return str(order_ids()[0 if f<2 else 1]) if f>=0 and f<4 else ""
func destination()->Dictionary:
	return logic._node_for(phase()) if current_id()!="" else {}
func rows_for(status:String)->Array:
	if status=="archive":
		prepare_archive()
		return archives
	var rows=[]
	for id in order_ids():
		if state_for(id)==status:
			var r=logic.rows[id].duplicate();r.id=id;r.book="Questinfo.dat";r.status=status;rows.append(r)
	return rows
func clean(s:String)->String:
	var re=RegEx.new();re.compile("</(?:D|#[0-9a-fA-F]{6})>")
	return re.sub(s,"",true).replace("\\n","\n")
func clean_goal(s:String)->String:
	# Only the display name of a fully identified NPC token is shown. Unknown tags are inert text.
	var re=RegEx.new();re.compile("\\[npc ([^ \\[\\]]{1,64}) [0-9]{1,9} [0-9]{1,9} [0-9]{1,5} [0-9]{1,5}\\]")
	return re.sub(clean(s),"$1",true)
func prepare_archive()->void:
	if prepared:return
	prepared=true
	var cd=Codec.new();cd.root_path=root_path
	cd._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var domain=str(logic.cfg.get("logical_map","10089"))
	for file in ["Questinfo.dat","QuestInfo2.dat"]:
		var path=cd._safe_file(["ini",file]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()>8388608:continue
		var b=f.get_buffer(f.get_length());f.close()
		if b.is_empty() or b.find(0)>=0:continue
		var utf=cd._utf8_probe(b);var i=0;var id="";var data_from=0;var match_zone=false;var seen:Dictionary={}
		# Only decode the dozen matching sections, not the entire Chinese table.
		while i<=b.size():
			var e=b.find(10,i) if i<b.size() else i
			if e<0:e=b.size()
			if i==b.size() or b[i]==91:
				if id!="" and (match_zone or id=="3752") and not seen.has(id) and i-data_from<=65536:
					var item={"id":id,"book":file,"status":"archive"}
					for line in cd._decode(b.slice(data_from,i),utf).split("\n",false):
						var eq=line.find("=")
						if eq<=0:continue
						var k=line.left(eq).strip_edges().to_lower()
						if k in FIELDS:item[k]=line.substr(eq+1).strip_edges().left(5500)
					if not str(item.get("name","")).is_empty() and archives.size()<500:archives.append(item)
					seen[id]=true
				id="";match_zone=false;data_from=e+1
				if i==b.size():break
				if e-i<=36:
					var h=b.slice(i,e).get_string_from_ascii().strip_edges().to_lower()
					if h.begins_with("[quest_id:") and h.ends_with("]"):
						var n=h.trim_prefix("[quest_id:").trim_suffix("]")
						if n.is_valid_int() and n.length()<=9:id=n
			elif id!="" and e-i<1024:
				var prefix=b.slice(i,mini(i+12,e)).get_string_from_ascii().to_lower()
				if prefix.begins_with("beginnpcid=") or prefix.begins_with("finishnpcid="):
					if b.slice(i,e).get_string_from_ascii().contains(" "+domain+" "):match_zone=true
			i=mini(b.size(),e+1)
	archives.sort_custom(func(a,b):return int(a.id)<int(b.id) if a.id!=b.id else str(a.book)<str(b.book))
	msg="取本机任务表中关联此场景的起止点，另收录入门任务；不代表已解锁。"
