extends "res://tests/adventure_first_pet.gd"
const L=preload("res://world/daylight_catalog.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("NATIVE_DAYNIGHT_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func opts(v:Dictionary):
	var f=FileAccess.open(L.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func phase_config(name_:String,progress:float=.5):
	opts({"clock_mode":"fixed","fixed_phase":name_,"fixed_progress":progress})
func refresh_light():
	ui.world_view._daylight.configure(ui.source)
	for i in 8:await process_frame
	await create_timer(.16).timeout
func record(stem:String,domain:String="")->Dictionary:return {"external":true,"tour":false,"map":stem,"known_travel_domain":domain}
func near(a:Color,b:Color)->bool:return absf(a.r-b.r)<0.005 and absf(a.g-b.g)<0.005 and absf(a.b-b.b)<0.005 and a.a==1.
func write(path:String,value:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(value);f.close()
func fixture(root_:String):
	DirAccess.make_dir_recursive_absolute(root_.path_join("ini"));DirAccess.make_dir_recursive_absolute(root_.path_join("sound"))
	var data=""
	for j in 2:
		data+="[%d]\nFile=map/map/abc.DMap\nswitch=%d\nday=00FFFFFF\nnightfall=FFFFAAAA\nnight=FF9999FF\ndawn=FFAAAAFF\ndaysound=fixtureday\nnightsound=badref\n"%[j+1,j]
	write(root_.path_join("ini/GameMap.dat"),data)
	write(root_.path_join("ini/SoundRes.ini"),"[fixtureday]\nSound=sound/test.wav\n[badref]\nSound=../test.wav\n")
	var audio=AudioStreamWAV.new();audio.mix_rate=8000;audio.format=AudioStreamWAV.FORMAT_8_BITS;audio.stereo=false
	var bytes=PackedByteArray();bytes.resize(1600)
	for i in bytes.size():bytes[i]=int(128.+36.*sin(TAU*i/32.))
	audio.data=bytes;audio.save_to_wav(root_.path_join("sound/test.wav"))
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-daynight-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated real new profile"):finish();return
	var original=L.config()
	if not ck(original.clock_mode=="wall" and original.day_seconds+original.nightfall_seconds+original.night_seconds+original.dawn_seconds==7200,"default original two-hour full cycle; wall mode"):finish();return
	phase_config("night")
	if not ck(await new_adventure(),"new named adventure in actual bamboo"):finish();return
	var world=ui.world_view;var light=world._daylight;var m=light.model;var bk=world.daylight_status()
	print("DAYLIGHT_ACTUAL ",JSON.stringify(bk))
	if not ck(light.initialized and m.rows_count==2629 and m.source_sections==2630 and m.invalid_count==0,"original 2630 sections include 1 File=NULL; 2629 physical domains verified"):finish();return
	var on=0;var off=0
	for id in m.domains:
		if m.domains[id].switch==1:on+=1
		else:off+=1
	if not ck(on==2452 and off==177,"actual original 2452 physical enabled, 177 no day/night"):finish();return
	if not ck(bk.enabled and bk.phase=="night" and bk.ids==["202"] and bk.color=="9999ff" and near(world._plane.modulate,Color("#9999ff")) and near(world._daylight_tint,Color("#9999ff")),"original bamboo night multiplies real terrain + character/depth plane"):finish();return
	ck(world.get_node("ExplorationHUD").modulate==Color.WHITE and not bk.audio_present and bk.audio_expected=="sound/event-night.wav" and light.sound.stream==null,"HUD not tinted and unavailable original sound left silent")
	var base=FileAccess.get_file_as_bytes(SLOT);var cell=world.state().cell
	for ph in ["day","nightfall","night","dawn"]:
		phase_config(ph);await refresh_light()
		var d=world.daylight_status();var expected={"day":"ffffff","nightfall":"ffaaaa","night":"9999ff","dawn":"aaaaff"}[ph]
		if not ck(d.phase==ph and d.color==expected and world._plane.modulate.to_html(false)==expected and FileAccess.get_file_as_bytes(SLOT)==base and world.state().cell==cell,"actual "+ph+" source color, no move/save"):finish();return
	if not ck(m.bound(record("southgate")).ok and m.bound(record("southgate")).ids.size()==3 and m.bound(record("hou-pk01")).ids.size()==7 and not m.bound(record("southgate","202")).ok and m.bound(record("southgate","100")).domain=="100","strict physical group unanimity, actual logical arrival override, no domain guess"):finish();return
	phase_config("night");await refresh_light()
	if not ck(choose_map("5topure05-01"),"actual original cave entered"):finish();return
	await create_timer(.2).timeout
	var cave=ui.world_view.daylight_status()
	if not ck(not cave.enabled and cave.ids==["10089"] and ui.world_view._plane.modulate==Color.WHITE and ui.world_view._daylight_tint==Color.WHITE and ui.world_view._daylight.sound.stream==null,"source switch0 cave remains neutral"):finish();return
	if not ck(choose_map("southgate") and ui.world_view.daylight_status().color=="9999ff","actual separate original multi-domain scene uses consensus"):finish();return
	# ordinary battle never inherits field terrain/phase colors or changes its mechanics.
	var old_map=ui.world_view.state().map
	if not ck(click("进入斗法") and ui.screen=="battle" and ui.stage.modulate==Color.WHITE,"ordinary real arena not phase tinted"):finish();return
	if not ck(click("返回地图") and ui.world_view.state().map==old_map and ui.world_view.daylight_status().color=="9999ff","return real map night without battle award"):finish();return
	# Real accelerated session clock runs, not movement or manual mutation.
	opts({"clock_mode":"session","day_seconds":3,"nightfall_seconds":2,"night_seconds":3,"dawn_seconds":2})
	await refresh_light();world=ui.world_view;light=world._daylight
	var first=world.daylight_status().phase;var clock_start=Time.get_ticks_msec();var seen={}
	while Time.get_ticks_msec()-clock_start<12000:
		seen[world.daylight_status().phase]=true
		if seen.size()==4:break
		await process_frame
	if not ck(seen.size()==4 and world.daylight_status().cycle==10 and world._daylight.model.settings.clock_mode=="session","real accelerated session traverses all four phases without manual jumps"):finish();return
	# Bad adjustment closes visuals to neutral, never silently default.
	opts({"clock_mode":"fixed","fixed_phase":"unknown"})
	await refresh_light()
	if not ck(not world.daylight_status().enabled and world._plane.modulate==Color.WHITE,"invalid local policy safely disables effect"):finish();return
	opts({})
	await refresh_light()
	if not ck(world.daylight_status().enabled and world.daylight_status().cycle==7200,"restore normal wall cycle"):finish();return
	# Verify an isolated synthetic source conflict + exact WAV mapping; NOT evidence this missing original clip exists.
	var froot=ProjectSettings.globalize_path("user://daylight_fixture");fixture(froot)
	var f=L.new()
	if not ck(f.open(froot) and f.rows_count==2 and not f.bound(record("abc")).ok and f.bound(record("abc","1")).record.switch==0 and f.bound(record("abc","2")).record.switch==1,"fixture rejects conflicting shared map without exact arrival domain"):finish();return
	var bb=f.bound(record("abc","2"));var day=f.audio_asset(bb,{"band":"day"});var night=f.audio_asset(bb,{"band":"night"})
	if not ck(day.present and day.rel=="sound/test.wav" and AudioStreamWAV.load_from_file(day.path)!=null and not night.present and night.rel=="","synthetic exact WAV decodes; unsafe path rejected; no fabricated source audio"):finish();return
	var region=world.get_node_or_null("OriginalRegionMusic")
	if region!=null:
		region.set_daylight_override(true);ck(region.daylight_override and region.current=="","phase BGM arbitration silences existing regional channel")
		region.set_daylight_override(false);ck(not region.daylight_override and region.last_location.is_empty(),"release phase music returns to regional selection")
	measures={"domains":m.rows_count,"enabled":on,"neutral":off,"actual_fixed":["ffffff","ffaaaa","9999ff","aaaaff"],"real_session_phases":seen.keys(),"actual_original_day_night_audio":false}
	finish()
