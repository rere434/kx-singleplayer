extends RefCounted
## Shared original-style dark translucent hover card. Derived solely from the
## caller's already resolved, display-only payload; no model or save access.
## Official ordinary-shop and bag screenshots show icon/title/quantity/price
## in the upper row and a wrapped full-width description beneath it.
const INK=Color("#f6eee1")
const COLORS={
	"normal":INK,"muted":Color("#d1c4b2"),
	"good":Color("#b8e39a"),"warn":Color("#ffcf96"),"rare":Color("#f5df87")}

## Keep the user-facing reason and source short name, never dump an absolute
## path (or an internal asset lookup diagnostic) into an ordinary hover card.
static func safe_text(v,cap:int=1000)->String:
	if not (v is String or v is StringName or v is int or v is float):return ""
	var out=PackedStringArray()
	for line in str(v).left(cap).split("\n",true):
		var low=line.to_lower();var cut=-1
		for marker in ["file://","res://","user://","https://","http://","\\\\","/workspace/","/home/","/tmp/","/mnt/","/var/","/users/","/volumes/"]:
			var k=low.find(marker)
			if k>=0 and (cut<0 or k<cut):cut=k
		for marker in ["c3/","data/","ini/","ini_明文/","sound/","music/","../"]:
			var k=low.find(marker)
			if k>=0 and (k==0 or line.unicode_at(k-1) in [32,9,58,34,39,40,91,0xff1a,0xff08,0x3010]) and (cut<0 or k<cut):cut=k
		for i in range(maxi(0,line.length()-2)):
			var ch=line.unicode_at(i);var second=line.unicode_at(i+1);var third=line.unicode_at(i+2)
			if ((ch>=65 and ch<=90) or (ch>=97 and ch<=122)) and second==58 and third in [47,92] and (cut<0 or i<cut):cut=i
			if ch==47 and (i==0 or line.unicode_at(i-1) in [32,9,58,34,39,40,91,0xff1a,0xff08,0x3010]):
				var slash=line.find("/",i+1)
				if slash>i+1 and (cut<0 or i<cut):cut=i
		out.append(line if cut<0 else line.left(cut).strip_edges()+"（本机文件路径已省略）")
	return "\n".join(out)
static func _text(v,cap:int=1000)->String:return safe_text(v,cap)

static func _ink(tone:String)->Color:
	return COLORS.get(tone,INK)

static func _label(parent:Control,txt:String,font:Font= null,sz:int=14,ink:Color=INK)->Label:
	var l=Label.new()
	l.text=txt;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",ink)
	if font!=null:l.add_theme_font_override("font",font)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

## Payload from the owning UI only:
## {title, icon?, subtitle?, rows:[{label,value,tone?}], description?,
##  reason?, right_hint?, title_tone?}. Strings are plain text, not BBCode.
## Fallback preserves old tooltip_text in pages not migrated yet.
static func make(payload:Dictionary,fallback:String="",font:Font=null,width:float=286.)->Control:
	var data=payload.duplicate(true)
	var title=_text(data.get("title",""),120)
	var description=_text(data.get("description",""))
	if title=="" and fallback!="":
		var parts=fallback.split("\n",true,1)
		title=_text(parts[0],120)
		if description=="" and parts.size()>1:description=_text(parts[1])
	var box=PanelContainer.new();box.name="SourceSlotDetailCard"
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size.x=clampf(width,218.,340.)
	var shell=StyleBoxFlat.new()
	shell.bg_color=Color(.18,.14,.12,.86);shell.border_color=Color("#917356")
	shell.set_border_width_all(1);shell.set_corner_radius_all(4)
	shell.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel",shell)
	var body=VBoxContainer.new();body.name="SourceSlotDetailBody"
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE;body.add_theme_constant_override("separation",5)
	box.add_child(body)
	var head=HBoxContainer.new();head.mouse_filter=Control.MOUSE_FILTER_IGNORE;head.add_theme_constant_override("separation",9)
	body.add_child(head)
	var icon=data.get("icon")
	if icon is Texture2D:
		var pic=TextureRect.new();pic.name="SourceSlotDetailIcon";pic.texture=icon
		pic.mouse_filter=Control.MOUSE_FILTER_IGNORE;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size=Vector2(50,50);head.add_child(pic)
	var facts=VBoxContainer.new();facts.mouse_filter=Control.MOUSE_FILTER_IGNORE;facts.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation",2);head.add_child(facts)
	if title!="":
		var t=_label(facts,title,font,17,_ink(_text(data.get("title_tone","normal"),20)));t.name="SourceSlotDetailTitle"
	var subtitle=_text(data.get("subtitle",""),200)
	if subtitle!="":_label(facts,subtitle,font,13,_ink("muted"))
	var fields=data.get("rows",[])
	if fields is Array:
		for i in mini(fields.size(),32):
			if not fields[i] is Dictionary:continue
			var a=_text(fields[i].get("label",""),100);var b=_text(fields[i].get("value",""),300)
			if a=="" and b=="":continue
			var row=_label(facts,a+("："+b if a!="" and b!="" else b),font,14,_ink(_text(fields[i].get("tone","normal"),20)))
			row.name="SourceSlotDetailFact"+str(i)
	if description!="":
		var desc=_label(body,description,font,14,INK);desc.name="SourceSlotDetailDescription"
	var reason=_text(data.get("reason",""),500)
	if reason!="":
		var why=_label(body,reason,font,13,_ink("warn"));why.name="SourceSlotDetailReason"
	var right_hint=_text(data.get("right_hint",""),200)
	if right_hint!="":
		var hint=_label(body,right_hint,font,13,_ink("rare"));hint.name="SourceSlotDetailRightHint"
	return box
