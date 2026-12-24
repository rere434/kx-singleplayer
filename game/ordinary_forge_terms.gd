extends RefCounted
## Native client help section 11. Its typesetter inserts full-width whitespace in the
## middle of words; do not search a whole file for disconnected probabilities or items.
const DB=preload("res://runtime/content_db.gd")
const Section=preload("res://game/forge_source_sections.gd")
var base=""
var snapshot={}
func checked(root:String,deep:=false)->bool:
	var db=DB.new();db.root_path=root
	var path=db._safe_file(["ini","Helptxt.ini"]) if root.is_absolute_path() else ""
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()<1 or f.get_length()>2097152:return false
	var size=f.get_length();var stamp=FileAccess.get_modified_time(path)
	if root==base and not snapshot.is_empty():
		return path==snapshot.path and size==snapshot.size_bytes and stamp==snapshot.time and (not deep or FileAccess.get_sha256(path)==snapshot.sha)
	base=root;snapshot={};db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var data=f.get_buffer(size)
	if not db._cp is String or data.size()!=size or data.has(0):return false
	var text=Section.subset(data,["11"],true,db)
	for ch in ["　"," ","\t","\r","\n",'"',"“","”"]:text=text.replace(ch,"")
	if not text.begins_with("[11]") or not text.contains("必须为满耐久") or not text.contains("失败了装备不会消失，装备耐久降低为原先的一半") or not text.contains("五个斑斓石可以合成一个强化斑斓石") or not text.contains("40%") or not text.contains("45%"):return false
	var hash=HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256)!=OK or hash.update(data)!=OK:return false
	var digest=hash.finish().hex_encode()
	if FileAccess.get_sha256(path)!=digest:return false
	snapshot={"path":path,"time":stamp,"size_bytes":size,"sha":digest};return true
