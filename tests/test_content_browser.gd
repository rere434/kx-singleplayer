extends SceneTree
const UI=preload("res://app/content_browser.gd")
var seen={}
func _initialize():call_deferred("run")
func check(k:String,ok:bool):seen[k]=ok
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<1:printerr("expected local asset root");quit(2);return
	var base=OS.get_static_memory_usage()
	var ui=UI.new();root.add_child(ui);ui.setup(args[0])
	var watch=Time.get_ticks_msec()
	while not ui.db.complete and Time.get_ticks_msec()-watch<120000:await process_frame
	var mm=OS.get_static_memory_usage()-base
	var db=ui.db
	check("complete",db.complete)
	await process_frame
	check("rows",db.ids.item.size()==25223 and db.ids.skill.size()==1334 and db.counts.skill.rows==3668 and db.ids.status.size()==2236)
	check("equipment excludes other items",db.ids.equip.size()==2789 and db.ids.equip.has("110010") and db.ids.equip.size()<db.ids.item.size())
	var i=db.detail("item","110010");check("item source fields",i.name=="水纹佩符" and i["class"]=="法力型玉佩类" and i.row.uPrice=="146" and i.row.usRequiredLevel=="13")
	check("skill levels and description",db.levels("760023")==[1,2,3,4,5,6] and db.title("skill","760023")=="未提供名称")
	var a=db.detail("skill","100003",1);var b=db.detail("skill","100003",2)
	check("level-specific cost and GBK names",a.name=="御剑术" and a.row.dwCostMp=="48" and b.row.dwCostMp=="65" and a.explain.Explain2.contains("65"))
	check("status independent ID system",db.detail("status","6199260").name=="内衣技能状态")
	check("duplicates/invalid tracked",db.counts.skill.duplicates==0 and db.counts.item.invalid==0)
	ui.page_to(0);var first=ui.row_list.get_item_metadata(0);ui.next.pressed.emit()
	check("paged no duplicate first",ui.index_page==1 and first!=ui.row_list.get_item_metadata(0) and ui.row_list.item_count==db.PAGE_SIZE)
	ui.category.select(2);ui.category.item_selected.emit(2);ui.query.text="御剑术";ui.start_search()
	while db.searching:await process_frame
	check("search Chinese and flip UI skill level",db.matches.has("100003") and ui.desc.text.contains("御剑术"))
	ui.show_entry("100003");ui.levels_box.select(1);ui.levels_box.item_selected.emit(1)
	check("GUI second level",ui.desc.text.contains("法力消耗字段：65") and ui.desc.text.contains("消耗65点法力"))
	ui.more.button_pressed=true;check("preserve unknown raw fields",ui.desc.text.contains("uBatTypeLimit = "))
	var search_us=db.lookup_us
	var item_icon=db.icon("item","110010");var skill_icon=db.icon("skill","100003")
	check("source ANI drives physical thumbnails",item_icon.get("texture")!=null and item_icon.rel.to_lower()=="data/itemminicon/111090.dds" and skill_icon.get("texture")!=null and skill_icon.rel=="data/magic/100003.dds")
	check("unmapped sample has no fake icon",not db.icon("skill","760023").has("texture"))
	var links=0
	for id in db.ids.skill:
		if db.explain_names.has(id):links+=1
	check("IDs with names and explanation-only sections",links==1178 and db.ids.text.size()==76)
	var reuse=UI.new();root.add_child(reuse);var t2=Time.get_ticks_usec();reuse.setup(args[0])
	await process_frame
	check("fresh browser tab reuses verified same-root index",reuse.reused and reuse.db==db)
	var reuse_us=Time.get_ticks_usec()-t2
	reuse.free()
	ui.category.select(0);ui.category.item_selected.emit(0);ui.query.text="不存在xqw";ui.start_search()
	while db.searching:await process_frame
	check("empty search",db.matches.is_empty() and ui.row_list.item_count==0)
	print("CONTENT_BROWSER ",JSON.stringify({"ok":not false in seen.values(),"checks":seen,"counts":db.counts,"equipment":db.ids.equip.size(),"skills":db.ids.skill.size(),"status":db.ids.status.size(),"explain_only":db.ids.text.size(),"explain_names":db.explain_names.size(),"profile_delta_bytes":mm,"elapsed_ms":Time.get_ticks_msec()-watch,"index_cpu_us":db.scan_us,"index_frames":db.elapsed_frames,"largest_observed_slice_us":db.longest_slice_us,"second_open_plus_frame_us":reuse_us,"named_skills":links,"sample_search_us":search_us}))
	ui.free();quit(1 if false in seen.values() else 0)
