extends SceneTree
const Reader=preload("res://world/source_reader.gd")
const Library=preload("res://world/map_library.gd")
const NewPlayer=preload("res://quests/newplayer/catalog.gd")
var checks=0;var errors=[]
func ck(ok:bool,label:String):checks+=1;if not ok:errors.append(label)
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();if a.size()<2:quit(2);return
	var dir=a[0];var extra=a[1]
	if not dir.get_file().begins_with("kx-ini-overlay-"):quit(2);return
	var r=Reader.new();r.open(dir,extra)
	var lib=Library.new();lib.build(dir,extra)
	ck(lib.rows.get("centercity03",{}).get("domains",[]).any(func(s):return str(s.id)=="1000"),"actual MapLibrary parsed original GameMap physical domain from clear file")
	var records=NewPlayer.new();records.source.reader.open(dir,extra);records.source.codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var found=records._wanted("Questinfo.dat")
	var real=a.has("--actual-guide")
	ck(found.get("3752",{}).get("name","")==("第一个任务" if real else "First Local Quest"),"actual new-player archive parsed clear raw Questinfo")
	if real:ck(found.size()>10 and lib.logical_count>250 and str(found["3752"].get("finishnpcid","")).contains("1744"),"original source map collection and guide NPC original relation survive clear override")
	ck(r.ini_origin("Ini/GameMap.dat").source=="primary/clear" and r.ini_origin("ini/Questinfo.dat").source=="primary/clear","absolute physical provenance for each overlay")
	ck(r.ini_origin("ini/Map.dat").source=="primary/ini" and r.locate("ini/map.dat")!="","a file NOT supplied in overlay falls back to original ini")
	ck(r.ini_origin("ini/onlysupp.ini").source=="supplement/clear" and r.extra_files.has("ini/onlysupp.ini"),"independent supplement precedence and stored path")
	ck(r.ini_origin("ini/nested/options.ini").source=="primary/clear","relative subdirectories retained")
	ck(r.locate("ini/../private.dat")=="" and r.locate("ini//private.dat")=="" and r.locate("ini/C:/x")=="" and r.locate("ini/linked.dat")=="" and r.locate("ini/ambig.dat")=="" and r.locate("ini/linksub/anything")=="" and r.locate("ini/baddir.dat")=="","unsafe/ambiguous overlay refuses unsafe or silent fallback")
	ck(r.ini_origin("ini/linked.dat").status=="ambiguous_or_link" and r.ini_origin("ini/baddir.dat").status=="wrong_kind","actionable refusal provenance")
	ck(r.locate("map/map/fixture.dmap")==dir.path_join("map/map/fixture.dmap"),"only ini paths affected")
	var held=r.locate("ini/more.ini");ck(held.ends_with("/ini/more.ini"),"initial absent optional override selected original")
	var path=dir.path_join("INI_明文/more.ini");var f=FileAccess.open(path,FileAccess.WRITE);f.store_string("[new]");f.close()
	r.open(dir,extra);ck(r.locate("ini/more.ini")==path and r.ini_origin("ini/more.ini").source=="primary/clear","fresh scan sees newly supplied per-file overlay")
	var bad=NewPlayer.new();bad.source.reader.open(dir);bad.source.codec._cp=records.source.codec._cp;ck(bad._wanted("badbook.dat").is_empty(),"bad clear bytes remain failed; no stale original data substitution")
	print("WORLD_CLEAR_OVERLAY ",JSON.stringify({"checks":checks,"errors":errors,"map":"1000/centercity03","quest":"3752"}));quit(0 if errors.is_empty() else 1)
