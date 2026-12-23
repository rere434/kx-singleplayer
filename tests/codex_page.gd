extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():print("Provide an externally prepared catalog.json");quit(2);return
	var roll=preload("res://app/codex_page.gd").new()
	root.add_child(roll);roll.setup(args[0]);await process_frame
	var errors:Array=[]
	if roll.rows.size()!=124:errors.append("actual book count !=124")
	if roll.list==null or roll.list.item_count!=16:errors.append("pagination")
	var ids={}
	for q in roll.rows:ids[int(q.pid)]=true
	if ids.size()!=roll.rows.size():errors.append("non-unique PID")
	roll._move(1)
	if roll.page!=1:errors.append("page forward")
	roll.search.text="113";roll._filter()
	if roll.filtered.size()!=1 or int(roll.filtered[0].pid)!=113:errors.append("search PID")
	if not roll.detail.text.contains("初始属性区间") or not roll.detail.text.contains("未核实"):errors.append("attribute/model provenance")
	roll.search.text="不存在的幻兽名";roll._filter()
	if roll.filtered.size()!=0:errors.append("unknown query")
	print("CODEX_PAGE "+JSON.stringify({"ok":errors.is_empty(),"book":roll.rows.size(),"errors":errors}))
	quit(0 if errors.is_empty() else 1)
