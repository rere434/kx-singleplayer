extends SceneTree
## Fully authored 2x2 DDS/ANI parser fixture, not game art.
const M=preload("res://runtime/native_item_frame0.gd")
var checks=0;var errors=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg);printerr("NATIVE_ITEM_FRAME0_FAIL ",msg)
func _initialize():
	var source=ProjectSettings.globalize_path("user://fixture_native_item_frame0")
	DirAccess.make_dir_recursive_absolute(source.path_join("ani"))
	DirAccess.make_dir_recursive_absolute(source.path_join("data/ItemMinIcon"))
	var file=FileAccess.open(source.path_join("ani/ItemMinIcon.Ani"),FileAccess.WRITE)
	file.store_string("[Item101]\nFrameAmount=2\nFrame0=data/ItemMinIcon/100.dds\nFrame1=data/ItemMinIcon/999.dds\n[Item102]\nFrame0=data/ItemMinIcon/100.dds\n[Item103]\nFrame0=data/ItemMinIcon/101.dds\n[Item104]\nFrame0=data/ItemMinIcon/100.dds\n[item104]\nFrame0=data/ItemMinIcon/100.dds\n[Item105]\nFRAME0=data/ItemMinIcon/100.dds\nFrame0 = data/ItemMinIcon/100.dds\n[Item106]\nFrame0=../elsewhere.dds\n[Item107]\nFrame0=data/ItemMinIcon/102.dds\n[Item108]\nFrame1=data/ItemMinIcon/100.dds\n[Item109]\nFrame0=data/ItemMinIcon/103.dds\n")
	file.close()
	var raw=PackedByteArray();raw.resize(128+16)
	# DDS legacy RGBA8 (not an image from any source)
	for v in [[0,0x20534444],[4,124],[8,0x100f],[12,2],[16,2],[20,8],[76,32],[80,0x41],[88,32],[92,0x00ff0000],[96,0x0000ff00],[100,0x000000ff],[104,0xff000000],[108,0x1000]]:
		raw.encode_u32(v[0],v[1])
	for i in range(128,144,4):raw.encode_u32(i,0xff43bd71)
	file=FileAccess.open(source.path_join("data/ItemMinIcon/100.dds"),FileAccess.WRITE);file.store_buffer(raw);file.close()
	file=FileAccess.open(source.path_join("data/ItemMinIcon/102.dds"),FileAccess.WRITE);file.store_string("not a DDS");file.close()
	raw.encode_u32(12,12000)
	file=FileAccess.open(source.path_join("data/ItemMinIcon/103.dds"),FileAccess.WRITE);file.store_buffer(raw);file.close()
	var report=M.read_exact(source,["101","102","103","104","105","106","107","108","109","110"])
	ck(report["101"].get("status")=="ready" and report["101"].texture.get_width()==2 and report["101"].texture.get_height()==2,"actual correct Frame0 DDS decoded, not Frame1")
	ck(report["102"].get("status")=="ready" and report["102"].texture==report["101"].texture,"shared actual source texture, no duplicate decode")
	ck(report["101"].sha256==FileAccess.get_sha256(source.path_join("data/ItemMinIcon/100.dds")),"exact bytes SHA")
	ck(report["103"].status=="dds_missing_or_unsafe","missing exact DDS, no alternate numeric file")
	ck(report["104"].status=="ambiguous_section_or_frame0","duplicate section folded")
	ck(report["105"].status=="ambiguous_section_or_frame0","duplicate Frame0 rejected")
	ck(report["106"].status=="unsafe_frame0","path escape rejected")
	ck(report["107"].status=="dds_invalid_or_too_large","invalid DDS rejected")
	ck(report["108"].status=="frame0_missing","no Frame1 fallback")
	ck(report["109"].status=="dds_invalid_or_too_large","oversize decoded extent rejected")
	ck(report["110"].status=="section_missing","missing original index entry")
	ck(not report.values().any(func(r):return r.status!="ready" and r.has("texture")),"all missing, unsafe and invalid entries lack art")
	print("NATIVE_ITEM_FRAME0_FIXTURE ",JSON.stringify({"checks":checks,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
