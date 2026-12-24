extends RefCounted
## Read only the player's local 5670 character-equipment screen. Camera/inspect 258 is not the wearable screen.
const Db=preload("res://runtime/content_db.gd")
const Quick=preload("res://game/forge_source_sections.gd")
const Parser=preload("res://game/equipment_refine_source.gd")
const Fields=preload("res://game/equipment_downgrade_source.gd")
const KEYS={"ear":["453-3241","耳环1","110089"],"ear_2":["453-3242","耳环2","110090"],"ring":["453-3245","指环1","110091"],"ring_2":["453-3246","指环2","110092"]}
const EQUIP={"weapon":["453-3231","453-3265","武器"],"robe":["453-3232","453-3266","服饰"],"belt":["453-3233","453-3267","腰带"],"boots":["453-3234","453-3268","鞋子"]}
var slots:Dictionary={}
var problem=""
func stop(why:String)->bool:slots.clear();problem=why;return false
static func rect(d:Dictionary)->Rect2i:
	for k in ["x","y","w","h"]:
		if not d.has(k) or not str(d[k]).is_valid_int() or str(int(d[k]))!=str(d[k]):return Rect2i()
	return Rect2i(int(d.x),int(d.y),int(d.w),int(d.h))
func read(source:String)->bool:
	stop("");var db=Db.new();db.root_path=source
	if not source.is_absolute_path():return stop("没有本机原目录")
	var path=db._safe_file(["ini","skin","default","GUI.ini"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if f==null or (f.get_length()<1 or f.get_length()>8388608):return stop("没有可读原人物控件")
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not db._cp is String:return stop("GBK字段映射不可用")
	var keys=["0-453"]
	for a in KEYS.values():keys.append(a[0])
	for a in EQUIP.values():keys.append_array([a[0],a[1]])
	var raw=f.get_buffer(f.get_length());var text=Quick.subset(raw,keys,true,db);var parse=Parser.new()
	if raw.has(0) or text.is_empty():return stop("原人物控件重号或不可读")
	var parent=Fields.fields(parse.section(text,"0-453"));var whole=rect(parent)
	if whole!=Rect2i(0,0,395,499) or parent.get("AniSection")!="Equip_BG":return stop("不是已核的本版人物装备窗口")
	for k in KEYS:
		var facts=KEYS[k];var d=Fields.fields(parse.section(text,facts[0]));var box=rect(d)
		if d.get("Title")!=facts[1] or d.get("TipID")!=facts[2] or box.size!=Vector2i(41,41) or not whole.encloses(box):return stop("耳环、指环的原槽或提示不匹配")
		slots[k]=box
	for k in EQUIP:
		var facts=EQUIP[k];var box=rect(Fields.fields(parse.section(text,facts[0])));var marker=Fields.fields(parse.section(text,facts[1]))
		if box.size!=Vector2i(41,41) or not whole.encloses(box) or marker.get("Title")!=facts[2] or marker.get("AniSection")!="Equip_LevShortageIco" or not box.has_point(rect(marker).position):return stop("装备格与其原等级提示标不对应")
		slots[k]=box
	for k in slots:
		for other in slots:
			if k!=other and slots[k].intersects(slots[other]):return stop("原人物界面槽重叠，不猜位置")
	return true
