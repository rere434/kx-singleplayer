extends RefCounted
## Only a pinned, independently reviewed section of the user's own local 5670 help.
## Its typesetting inserts hard newlines and fullwidth spaces in the middle of words.
const DB=preload("res://runtime/content_db.gd")
const Quick=preload("res://game/forge_source_sections.gd")
const SIG="36fe422274a4d3e6b5e2949cb09dd0429bac1a084b1b786ad2096a96d3659351"
const QUALITY=[0,3,5,8,15]
var snapshot={}
func checked(root:String,deep:=false)->bool:
	if not root.is_absolute_path():return false
	var db=DB.new();db.root_path=root
	var path=db._safe_file(["ini","Helptxt.ini"]);var version=db._safe_file(["version.dat"])
	if path=="" or version=="" or FileAccess.get_size(version)>128 or FileAccess.get_file_as_string(version).strip_edges()!="5670":return false
	var size=FileAccess.get_size(path);var time=FileAccess.get_modified_time(path)
	if size<1 or size>2097152:return false
	if snapshot.get("path")==path:
		return snapshot.size_bytes==size and snapshot.time==time and (not deep or FileAccess.get_sha256(path)==snapshot.sha)
	snapshot={}
	var bytes=FileAccess.get_file_as_bytes(path)
	if bytes.size()!=size or bytes.has(0):return false
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not db._cp is String:return false
	var section=Quick.subset(bytes,["34"],true,db)
	for ch in ["　"," ","\t","\r","\n"]:section=section.replace(ch,"")
	if section.sha256_text()!=SIG:return false
	var h=HashingContext.new()
	if h.start(HashingContext.HASH_SHA256)!=OK or h.update(bytes)!=OK:return false
	var digest=h.finish().hex_encode()
	if digest!=FileAccess.get_sha256(path):return false
	snapshot={"path":path,"size_bytes":size,"time":time,"sha":digest};return true
