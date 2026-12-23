extends SceneTree
## Native, profile-free player route. Run only via playcheck.py with local loose data.
const World=preload("res://world/kx_world.gd")
const Arena=preload("res://app/arena.gd")
const Files=preload("res://world/source_reader.gd")
const C3=preload("res://units/c3_reader.gd")
const Rules=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
const Field=preload("res://game/field_encounters.gd")
const IDS={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_101","pet2":"monster_146","enemy1":"monster_469","enemy2":"monster_470"}
var root_path:=""
var cache:=""
var supp:=""
var map_id:=""
var count:=0
var outcome:={}
var rows:Array=[]
var files=Files.new()
func _initialize():call_deferred("run")
func row(name_,state,why,ref="",next_=""):rows.append({"feature":name_,"state":state,"why":why,"first":ref,"next":next_})
func finish()->void:
	print("KX_PLAYCHECK ",JSON.stringify({"map":map_id,"rows":rows,"encounter_signals":count,"facts":outcome}));quit()
func failure(name_,ref:String,why:String,fix:String):
	var exists:bool=not files.locate(ref).is_empty()
	row(name_,"cannot_use" if exists else "absent",why,ref,fix)
func notify_encounter():count+=1
func arena_problem()->Array:
	for i in [1,2]:
		var ref="c3/3dbattle/6000/"+str(i)
		var raw=C3.layout(root_path.path_join(ref+".c3"))
		if raw.is_empty() or raw.body.is_empty() or C3.block_for(raw,"v_body",raw.names.find("v_body"),1).is_empty():return [ref+".c3","真实读取器未得到可用的模型和姿态"]
		var f=FileAccess.open(root_path.path_join(ref+".dds"),FileAccess.READ)
		if not f or f.get_length()<128 or f.get_length()>20000000:return [ref+".dds","战场贴图为空、超限或无法按游戏路径打开"]
		var blob=f.get_buffer(f.get_length());var img=Image.new()
		if blob.slice(0,4).get_string_from_ascii()!="DDS " or blob.decode_u32(12)>4096 or blob.decode_u32(16)>4096 or img.load_dds_from_buffer(blob)!=OK or (img.is_compressed() and img.decompress()!=OK):return [ref+".dds","游戏实际 DDS 解码或解压未通过"]
	return ["c3/3dbattle/6000","未创建两件原战场网格"]
func source_foe_error(field,why:String)->void:
	# Resolve the first actual missing/malformed enemy dependency, never a generic six-unit guess.
	for rel in ["ini/EudemonType.ini","ini/monstertype.ini"]:
		var path=files.locate(rel);var opened=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not opened or opened.get_length()==0:
			failure("该图敌群",rel,why,"选含双方原物种表的同一明文根；不能用练习队替代普通战。");return
	var reg=field.registry
	if not reg or not field.rows.has(map_id):
		row("该图敌群","cannot_use",why,"rules/field_encounters.json","恢复同版本工程里的正式敌群设置。");return
	var text=reg._read("ini/EudemonType.ini",3*1024*1024)
	for id in field.rows[map_id].types:
		if reg.rows.has(id):continue
		var look="";var reason=str(reg.skipped.get(id,why))
		for line in text.split("\n",false):
			var a=line.strip_edges().split("\t",true)
			if a.size()>=81 and a[0]==id and a[79].is_valid_int() and a[79].length()==3:look=a[79];break
		if look=="" or "怪物连接" in reason:row("该图敌群","cannot_use","物种 %s：%s"%[id,reason],"ini/EudemonType.ini、ini/monstertype.ini → "+id,"同版本的两个表需能交叉指向本物种；不临时换怪。");return
		var prefix="c3/monster/"+look+"/";var f=""
		for item in ["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]:
			if files.locate(prefix+item).is_empty():f=item;break
		if f=="":
			f="1.dds" if ("DDS" in reason or "贴图" in reason) else "1.c3"
			for a in reg.ESSENTIAL:
				if reason.ends_with("："+a):f=str(reg.CODES[a])+".c3"
		failure("该图敌群",prefix+f,"物种 %s：%s；本普通战未开。"%[id,reason],"恢复此敌人同版本的原件；地图可走不等于敌人已经加载。");return
	row("该图敌群","cannot_use",why,"ini/EudemonType.ini、ini/monstertype.ini","核对当前游戏版本及其正式敌群设置；未开战。")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root_path=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--map="):map_id=arg.trim_prefix("--map=")
		elif arg.begins_with("--fx-cache="):cache=arg.trim_prefix("--fx-cache=")
		elif arg.begins_with("--supplement-root="):supp=arg.trim_prefix("--supplement-root=")
	files.open(root_path,supp)
	var dref="map/map/"+map_id+".dmap"
	if files.locate(dref).is_empty():
		failure("原图进入",dref,"没有在指定的明文主根/补图根找到此地图。","确认资源版本和目录层级；也可重选实际拥有的地图。");finish();return
	var raw:Dictionary=files.read_map(map_id)
	if raw.has("error"):
		var why=str(raw.error);var ref=dref
		if why.begins_with("缺少或不能解析地图主图块表 "):
			var p=why.trim_prefix("缺少或不能解析地图主图块表 ")
			if p.begins_with("map/puzzle/") and files._safe(p):ref=p
		failure("原图进入",ref,why,"选择含同版本完整普通文件的原图根；不使用练习场顶替。");finish();return
	var w=World.new();w.set_avatar_enabled(false);root.add_child(w);w.size=Vector2(900,570);w.set_supplement_root(supp)
	w.encounter_requested.connect(notify_encounter)
	var ok=w.setup(root_path,map_id);var s:Dictionary=w.state()
	if not ok or not s.external or s.map!=map_id or s.reachable<2:
		row("原图进入","cannot_use","原地图已读取，但不是所选原图或没有至少两格能连通；不能走图。",dref,"核对该版本的碰撞/地图文件。若是其他地图，可尝试原图游览。");w.free();finish();return
	if not w.has_viewable_source_terrain():
		var ref=dref;var found=false
		for lay in raw.layers:
			if files.locate(lay.ani).is_empty():ref=lay.ani;found=true;break
			for n in lay.names.values():
				if n!="" and files._safe(n):ref=n;found=true;break
			if found:break
		failure("原图进入",ref,"可走格已读，但实际地砖解码检查未通过。","补同版地砖及 ANI/PUL，不能用文件头齐作替代。");w.free();finish();return
	outcome.terrain={"walkable_component":s.reachable,"found":s.tile_present,"references":s.tile_references}
	row("原图进入","tested","至少一块原地砖解码，且有 %d 个连通可走格；已找到的地砖引用 %d/%d，不等于全图美术完整。"%[s.reachable,s.tile_present,s.tile_references],dref)
	if int(s.tile_present)<int(s.tile_references):
		var first="";var missing_ref=""
		for layer in raw.layers:
			for key in layer.files:
				if str(layer.files[key]).is_empty():
					first=str(layer.names.get(key,""));missing_ref=first if first!="" else str(layer.ani)+" → Puzzle"+str(key);break
			if missing_ref!="":break
		row("探索画面缺页","absent","地图可以走，但有 %d 处非空图块引用没有本机文件或映射。"%[int(s.tile_references)-int(s.tile_present)],missing_ref,"按这一条相对引用核对同版地图包；可明确传 --supplement-root。不要为补贴图重建人物。")
	if not w.has_local_encounter():
		row("该图普通遭遇","not_connected","此地形确已被原图读取器采用，但工程未给它配置普通战；不是少战斗文件。",dref,"原图游览可看地形；要打斗法，换到竹林等已有正式遭遇的地图。");w.free();finish();return
	var path_ok=w.approach_encounter()
	for _i in 1600:
		if count>0 or not path_ok:break
		w._process(0.1)
	if count!=1:
		row("该图普通遭遇","cannot_use","原图和地砖已读；从当前出生格未触发一次普通遭遇。",dref,"检查可达区及入口；此报告不把直开战斗模块算作走图成功。");w.free();finish();return
	row("该图普通遭遇","tested","从出生格沿生产寻路抵达试炼点，真实遭遇信号触发一次。")
	w.free()
	var book=Rules.new()
	if not book.setup().ok:row("普通战斗","cannot_use","工程内置规则不可用。","rules/","用完整源码重试。");finish();return
	if FileAccess.file_exists(Field.PATCH):
		row("该图敌群","unchecked","检测到当前运行时并非空白配置，已拒绝读取玩家的个人敌群覆盖。","","用独立测试配置重试。");finish();return
	var field=Field.new();var ready=field.load_local(root_path)
	if not ready.ok:source_foe_error(field,str(ready.message));finish();return
	var made=field.make_battle(book,Progress.new().setup(book).new_profile(),map_id,7109,false)
	if not made.ok:source_foe_error(field,str(made.message));finish();return
	row("该图敌群","tested","普通战生产入口确已接入两种通过源表与必要动作检查的敌人："+", ".join(made.names)+"。","rules/field_encounters.json → "+map_id)
	outcome.opponents=made.types
	var sim=made.sim;var snap=sim.snapshot()
	var stage=Arena.new();stage.set_meta("prepared_fx_cache",cache);root.add_child(stage);stage.size=Vector2(960,620);stage.setup(root_path,made.avatars,snap)
	var stat=stage.diagnostics();var skill="760023"
	for i in 8:
		if sim.actor=="hero1":break
		var hold=sim.act("defend",sim.actor)
		if not hold.ok:break
		stage.play_events(hold.events);stage.update_state(sim.snapshot())
	var hp0=int(sim.units.enemy1.hp);var result=sim.act(skill,"enemy1") if sim.actor=="hero1" else {"ok":false}
	if result.ok:
		stage.play_events(result.events);stage.update_state(sim.snapshot())
	await create_timer(.55).timeout
	stat=stage.diagnostics()
	var turns=0
	while sim.result.is_empty() and turns<300:
		var step=sim.auto_step()
		if not step.ok:break
		turns+=1
	outcome.battle={"skill":skill,"hit":result.ok and int(stage.source_state.units.filter(func(v):return v.id=="enemy1")[0].hp)<hp0,"end":sim.result,"auto_steps":turns}
	row("普通战斗","tested" if result.ok and outcome.battle.hit and sim.result in ["win","lose"] else "cannot_use","无存档的示范队伍走生产结算，技能 %s 实扣血=%s，另跑 %d 次自动行动，结果 %s；不发银、不代表所有角色关卡。"%[skill,outcome.battle.hit,turns,sim.result])
	if stat.original_stage and stat.geometry.size()==2:row("原战场6000","tested","两件原网格和贴图已实际解码创建；未验GPU像素。","c3/3dbattle/6000")
	else:
		var p=arena_problem();failure("原战场6000",p[0],p[1]+"；仍能算战斗，显示会退化。","核对该相对路径及文件名大小写；用自己的同版本完整明文源，不用重新建角色。")
	var bad=[];var issue=""
	for id in IDS:
		if not stat.avatars.get(id,false):
			bad.append(id);var av=stage.actors[id]
			if issue=="":issue=av.last_error
	if bad.is_empty():row("六个示范外观","tested","六个正式模型均已建立待机姿态；不等于各套全动作验收。")
	else:
		var rel="";var pos=issue.find("c3/")
		if pos>=0:
			rel=issue.substr(pos)
			if rel.get_extension()=="":rel+=".dds" if "DDS" in issue else ".c3"
		if rel!="":failure("六个示范外观",rel,"未显示："+", ".join(bad)+"；"+issue,"按首缺组件补自己的明文模型、贴图或动作。")
		else:row("六个示范外观","cannot_use","原外观未能建立："+", ".join(bad)+"；"+issue)
	var music="music/BGM-Battle-grassland.ogg"
	if stat.bgm:row("战场音乐","tested","真实 AudioStream 已取得并开始播放到无声驱动；未验扬声器。",music)
	else:failure("战场音乐",music,"未能以真实音频读入此曲目；其他曲目齐也不能代表这首可用。","检查 music 下确切文件及是否为兼容 Ogg Vorbis。")
	var route:Dictionary=stage.sk_fx.describe(skill)
	if route.is_empty():
		row("样例技能特效与音效","unchecked" if cache=="" else ("absent" if not FileAccess.file_exists(cache.path_join("effects.json")) else "cannot_use"),"未得到 %s 的当前等级映射；不凭战场能打声称原特效能播。"%skill,"effects.json → routes/760023:1","传含 effects.json 和 atlases 的缓存；没有可运行 Prepare-Local.cmd 按原技能生成。")
	else:
		if stat.fx_shown>0:row("样例技能画面","tested","场景实际派发 %d 层；认证的是素材/场景事件，不是人眼验收。"%stat.fx_shown,"effects.json → routes/760023:1")
		else:
			var rel="effects.json → routes/760023:1";var kind="cannot_use";var why="映射已读但实际没有成功显示图集层。"
			for group in route.get("groups",[]):
				var g=stage.sk_fx.groups.get(str(group.name),{})
				if not g.has("src"):rel="effects.json → groups/"+str(group.name);why+=" 该组未提供图集。";break
				if not FileAccess.file_exists(cache.path_join(str(g.src))):rel=str(g.src);kind="absent";break
				rel=str(g.src)
			row("样例技能画面",kind,why,rel,"按同一版本及技能760023重新准备缓存；保留原素材。")
		var missing=stage.sk_fx.missing_audio_refs(skill)
		var ref=str(route.get("sounds",{}).get("intone","sound/Skill-ltzr.wav"))
		if stat.sounds>0:row("样例技能音效","tested","场景派发了 %d 次真实音效；不代表实机听感。"%stat.sounds,ref)
		else:failure("样例技能音效",str(missing[0]) if not missing.is_empty() else ref,"技能已运行，但播放计数为0。","检查技能所指定声音，不是任意一个 sound 文件。")
	stage.free();finish()
