extends RefCounted
## 本机辅助说明，不是原游戏的登录器。仅应玩家点击检查已选根，不写存档。
const Index=preload("res://runtime/local_catalog.gd")
const Field=preload("res://game/field_encounters.gd")
const World=preload("res://world/kx_world.gd")
const Arena=preload("res://app/arena.gd")

static func child_roots(path:String)->Array:
	var out:Array=[];var d=DirAccess.open(path)
	if not d or not path.is_absolute_path() or path.begins_with("//") or path.begins_with("\\\\"):return out
	# Look only one level inside the chosen directory. Don't follow links or inspect individual sibling files.
	if d.list_dir_begin()!=OK:return out
	var n=d.get_next();var inspected=0
	while n!="" and inspected<96 and out.size()<3:
		inspected+=1
		if d.current_is_dir() and not d.is_link(n) and not n.begins_with(".") and n.to_lower() not in Index.DOMAINS:
			var sub=DirAccess.open(path.path_join(n))
			if sub:
				var parts={}
				for name_ in sub.get_directories():
					var key=name_.to_lower()
					if key in Index.DOMAINS and not sub.is_link(name_):parts[key]=name_
				if parts.has("map") and (parts.has("ani") or parts.has("c3")):
					var m=DirAccess.open(path.path_join(n).path_join(parts.map))
					if m and not m.is_link("map") and m.dir_exists("map"):out.append(n)
		n=d.get_next()
	d.list_dir_end();out.sort();return out

static func overview(path:String,scan:Dictionary,world:Dictionary,scanning:bool)->Dictionary:
	var out={"text":"","action":"","nested":[],"map":"","detail":false,"ordinary":false}
	if path=="":out.text="第一次玩？选你自己的已展开资源目录，打开后应直接看到 map、ani、c3 等文件夹。手边没有素材也可用无存档练习场。";return out
	if scanning or scan.is_empty():out.text="正在读取所选目录；完成后会在这里给出下一步。";return out
	var maps=[]
	for rel in scan.get("paths",{}):
		if rel.begins_with("map/map/") and rel.count("/")==2 and rel.ends_with(".dmap") and not scan.get("collisions",{}).has(rel):maps.append(rel.get_file().get_basename())
	maps.sort()
	if maps.is_empty():
		out.nested=child_roots(path)
		if not out.nested.is_empty():out.text="可能多选了一层。本层没有原地图；下列子目录有地图目录结构，点名字再扫描，不会自动换根或建档。";return out
	if not scan.get("ok",false):
		if path.get_file().to_lower() in Index.DOMAINS:out.text="可能选得太深了：请在选择框返回上一层，选能同时看见 map、ani 等目录的那一层。"
		elif scan.get("status")=="missing_root":out.text="上次的目录已无法打开。换盘后请重新选择实际位置，不必重建人物。"
		elif not maps.is_empty():out.text="虽有地图文件，其余目录不足以开始正式旅程。可尝试只读原图游览；想建角色请换完整的明文根。"
		else:out.text="这里不是可读取的已展开资源目录。只有启动器或压缩文件不能开原图；请换到普通文件所在的一层。"
		return out
	if maps.is_empty():out.text="已识别部分本机资料，但没有 map/map/*.dmap。可查看图鉴；想玩原图，请换到含地图的同版目录。";return out
	var id=str(world.get("map",world.get("id","bamboo"))).to_lower()
	if id not in maps:
		if world.has("cell"):out.text="这份存档需要 map/map/%s.dmap。请换回包含它的资源根；也可以独立游览别的原图，不会改档。"%id;return out
		id=maps[0] # 同正式首次进图的字典序回落
	out.map=id;out.ordinary=id in Field.MAPS
	if not out.ordinary:
		out.text="已找到 %s 的地图文件。它没有接普通遭遇；请点「本机原图游览」核验图块再游览。补战场素材也不会在这张图刷怪。"%id
		out.action="tour";return out
	out.detail=true;out.text="本次入口：%s。若担心缺件，点下方检查地图、普通敌群和战场背景。"%str(Field.MAPS[id])
	var missing=first_background_issue(path,scan)
	if missing!="":out.text+="\n战场背景缺或不可读取："+missing+"。这不单独阻止战斗结算。"
	return out

static func first_background_issue(path:String,scan:Dictionary)->String:
	for i in [1,2]:
		for ext in [".c3",".dds"]:
			var p="c3/3dbattle/6000/"+str(i)+ext
			if Index.resolve_relative(path,p,scan)=="" or not FileAccess.file_exists(path.path_join(p)):return p
	return ""

static func audit(path:String,supp:String,id:String,scan:Dictionary)->String:
	if id not in Field.MAPS:return "此图未接普通遭遇；请改用本机原图游览。"
	var rel="map/map/"+id+".dmap"
	if Index.resolve_relative(path,rel,scan)=="":return "原图缺少、重名或已搬走："+rel+"。请换回同版资源根，再重新扫描。"
	var w=World.new();w.set_avatar_enabled(false)
	if supp!="":w.set_supplement_root(supp)
	var why=[];w.notice.connect(func(t):why.append(str(t)))
	var ok=w.setup(path,id);var s=w.state();var visible=ok and w.has_viewable_source_terrain()
	w.free()
	if not ok or not s.external or s.map!=id or int(s.reachable)<2 or not visible:
		var reason="没有可走且能显示的地面" if why.is_empty() else str(why[-1])
		return "原图未通过："+reason+"。请在「本机原图游览」逐张核验 "+rel+" 与关联图块；不会改档。"
	var lines=["原图：%s 有 %d 格连通，已实际解码至少一块地面。"%[Field.MAPS[id],s.reachable]]
	if int(s.tile_present)<int(s.tile_references):lines.append("地面图块仅找到 %d/%d 处引用；缺页可另选地图补充目录，不必重建角色。"%[s.tile_present,s.tile_references])
	var bad_table=""
	for tab in ["ini/EudemonType.ini","ini/monstertype.ini"]:
		if Index.resolve_relative(path,tab,scan)=="":bad_table=tab;break
	if bad_table!="":lines.append("普通遭遇：缺或不能唯一读取 "+bad_table+"。先游览；同版原表补齐后重查。")
	else:
		var field=Field.new();var opened=field.load_local(path);var row=field.inspect(id) if opened.ok else opened
		lines.append(("普通遭遇：原表和必需动作通过（"+"、".join(row.names)+"）。可进图到试炼点；这里没有提前打一场。") if row.ok else ("普通遭遇暂不可用："+str(row.message)+" 请换完整同版资源；仍可游览。"))
	var bg=first_background_issue(path,scan)
	if bg!="":lines.append("战场背景：缺或不能唯一读取 "+bg+"；不影响战斗数值。")
	else:
		var a=Arena.new();var loaded=a._make_geo(path);a.free()
		lines.append("战场背景：6000 两组模型与贴图已读取；不是显卡画面验收。" if loaded else "战场背景：c3/3dbattle/6000/ 两组原件已找到，但模型或贴图未能解码。请核对同版本的 1、2.c3 与 .dds；不必重建存档。")
	return "\n".join(lines)
