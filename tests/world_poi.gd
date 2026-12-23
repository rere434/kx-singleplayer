extends SceneTree
const World=preload("res://world/kx_world.gd")
const Index=preload("res://world/poi_index.gd")
var failures:Array=[]
var interactions:Array=[]
func check(b:bool,n:String):
	if not b:failures.append(n);printerr("FAIL ",n)
class MockWorld:
	var physical="sample"
	func state():return {"external":true,"map":physical}
	func is_reachable_cell(c:Vector2i)->bool:return c==Vector2i(2,2)

func write(path:String,b:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(b);f.close()

func _initialize():call_deferred("run")
func run():
	var base="user://poi-synthetic-%s"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(base+"/ini")
	var fixtures={
	 "GameMap.dat":"[11]\nFile=map/map/sample.dmap\n[12]\nFile=map/map/sample.dmap\n[13]\nFile=map/map/other.dmap",
	 "map.dat":"11 合成甲 [测试] 0\n12 合成乙 [测试] 0",
	 "NpcID.dat":"[90]\nNickname=测试员",
	 "MapFlagNPC.ini":"[90]\nmapid=11\npos=2,2\nani=MockIcon\nTips=假图标",
	 "Questinfo.dat":"[quest_id:42]\nName=合成委托\nBeginNpcID=[测试员 90 11 2 2]\nFinishNpcID=[相同名不同域 90 12 2 2]\n[quest_id:43]\nName=误配检查\nBeginNpcID=[鉴别 90 11 1 2]\n",
	 "QuestInfo2.dat":"",
	 "MapDestination.ini":"[重复标签]\nmapid=12\npos=1,1\nnpcid=0\nmark=假一\n[重复标签]\nmapid=12\npos=2,2\nnpcid=0\nmark=假二",
	 "MapRelationInfo.ini":"[11-0]\nCellx=2\nCelly=2\nRouteAmount=1\nMapID0=13\nRouteIndex0=5\n[13-5]\nCellx=9\nCelly=8\nRouteAmount=0"}
	for k in fixtures:write(base+"/ini/"+k,fixtures[k])
	var d=Index.new();d.load_local(base)
	check(d.domains("sample").size()==2,"aliases retained separately")
	var mock=MockWorld.new()
	var card=d.cards(mock,"11")
	check(card.size()==2 and card[0].label=="测试员" and card[0].ani=="MockIcon" and not card[0].model_bound,"numeric FK and no model inferred from icon")
	check(card[0].get("quests",[]).size()==1 and card[0].quests[0].quest_id=="42","quest exact numeric ID/map/cell link only")
	check(card.size()==2 and card[1].links[0].map_id=="13" and card[1].links[0].cell==[9,8],"explicit remote route key")
	var duplicate=d.cards(mock,"12")
	check(duplicate.size()==2 and not duplicate[0].reachable and duplicate[1].reachable,"repeat labels distinct and passability")
	check(d.cards(mock,"13").is_empty(),"foreign map not mounted")
	for k in fixtures:DirAccess.remove_absolute(base+"/ini/"+k)
	DirAccess.remove_absolute(base+"/ini");DirAccess.remove_absolute(base)
	d.load_local(base)
	check(d.domains("sample").is_empty() and not d.warnings.is_empty(),"missing source clears previous")
	var opt=OS.get_cmdline_user_args()
	if opt.size():
		d.load_local(opt[0])
		print("WORLD_POI_INDEX ",JSON.stringify(d.counts))
		var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);root.add_child(w)
		check(w.setup(opt[0]),"real map")
		var total=0;var reachable=0;var marks=0;var interacted=0
		w.source_quest_requested.connect(func(id,npc,cell):interactions.append([id,npc,cell]))
		for m in w.list_maps():
			check(w.switch_map(m.id),"switch local map")
			for dom in d.domains(m.id):
				var rows=d.cards(w,dom)
				for r in rows:
					total+=1
					if r.reachable:reachable+=1
					print("WORLD_POI_ROW ",JSON.stringify({"map":m.id,"domain":dom,"kind":r.kind,"id":r.record,"quest_refs":r.get("quests",[]).size(),"cell":r.cell,"reachable":r.reachable,"links":r.get("links",[])}))
				if not rows.size():continue
				var key=InputEventKey.new();key.keycode=KEY_O;key.pressed=true
				w._unhandled_key_input(key)
				var v=w._poi_dialog
				var timeout=Time.get_ticks_msec()+20000
				while not v._loaded and Time.get_ticks_msec()<timeout:await process_frame
				check(v._loaded,"lazy local index finished")
				for i in range(1,v._domain.item_count):
					if v._domain.get_item_metadata(i)==dom:
						v._domain.select(i);v._select_domain(i);break
				check(v._list.item_count==rows.size(),"row UI binding")
				for i in rows.size():
					v._list.select(i);v._show_card(i)
					var c=rows[i]
					var before=w.state().cell.duplicate()
					check(v.mark_selection()==c.reachable,"UI prevents unreachable marks")
					if c.reachable:
						check(w.state().poi_cell==c.cell and w.state().poi_domain==dom and w.state().cell==before and not w.state().engaged,"blue mark in own domain, no movement")
						marks+=1
						if not c.get("quests",[]).is_empty() and c.kind=="原NPC图标":
							var start_count=interactions.size()
							if Vector2i(before[0],before[1]).distance_to(Vector2i(c.cell[0],c.cell[1]))>1.42:
								check(not w.request_source_quest() and interactions.size()==start_count,"remote talk forbidden")
							var target=Vector2i(c.cell[0],c.cell[1]);check(w.move_to_cell(target),"can reach NPC")
							if w.state().steps_left>0:check(not w.request_source_quest(),"moving cannot talk before arrival")
							for j in 900:
								w._process(0.1)
								if w.state().steps_left==0:break
							check(interactions.size()==start_count,"no automatic talk")
							var f=InputEventKey.new();f.keycode=KEY_F;f.pressed=true
							w._unhandled_key_input(f)
							check(interactions.size()==start_count+1 and interactions[-1]==[dom,c.npc_id,target],"confirmed actual binding via F")
							interacted+=1
						else:check(not w.request_source_quest(),"navigation point cannot impersonate quest giver")
				v.hide()
		print("WORLD_POI_RUN ",JSON.stringify({"rows":total,"reachable":reachable,"UI_marked":marks,"F_local_only":interacted}))
		root.remove_child(w);w.free()
	if failures.is_empty():print("WORLD_POI_PASS")
	quit(0 if failures.is_empty() else 1)
