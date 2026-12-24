extends RefCounted
## Two different text prompts in the local 5670 client corroborate the ore threshold.
## Load lazily for an actually broken item. Missing/changing terms are not a zero-cost quote.
const DB=preload("res://runtime/content_db.gd")
const Quick=preload("res://game/forge_source_sections.gd")
const TERMS={"200563":["良品以上","还需要矿石"],"200567":["品质5以上","品质10的金矿"],"200573":["工钱%s金"],"200574":["工钱%s金币","以此矿石为材料"],"200578":["凡品"],"200579":["良品"],"200580":["上品"],"200581":["精品"],"200582":["仙品"]}
var base=""
var file=""
var snapshot={}
func checked(root:String,deep:bool)->bool:
	var db=DB.new();db.root_path=root
	var path=db._safe_file(["ini","StrRes.ini"]) if root.is_absolute_path() else ""
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()<1 or f.get_length()>4194304:return false
	var size=f.get_length();var stamp=FileAccess.get_modified_time(path)
	if base==root and not snapshot.is_empty():
		return file==path and snapshot.size_bytes==size and snapshot.time==stamp and (not deep or FileAccess.get_sha256(path)==snapshot.sha)
	base=root;file=path;snapshot={}
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not db._cp is String:return false
	var bytes=f.get_buffer(size)
	if bytes.size()!=size or bytes.has(0):return false
	var text=Quick.subset(bytes,TERMS.keys(),false,db)
	var values={}
	for line in text.split("\n",false):
		var k=line.get_slice("=",0)
		if not TERMS.has(k) or values.has(k):return false
		var v=line.substr(str(k).length()+1).strip_edges()
		for needle in TERMS[k]:
			if (k.to_int()>=200578 and v!=needle) or not v.contains(needle):return false
		values[k]=v
	if values.size()!=TERMS.size():return false
	var hash=HashingContext.new()
	if hash.start(HashingContext.HASH_SHA256)!=OK or hash.update(bytes)!=OK:return false
	var digest=hash.finish().hex_encode()
	if digest=="" or FileAccess.get_sha256(path)!=digest:return false
	snapshot={"size_bytes":size,"time":stamp,"sha":digest};return true
