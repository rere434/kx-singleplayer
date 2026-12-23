extends SceneTree
const Q=preload("res://quests/hunt3557/quest.gd")
const S=preload("res://quests/hunt3557/source.gd")
const Reader=preload("res://world/source_reader.gd")
const Policy=preload("res://quests/hunt3557/policy.gd")
var good:=0;var failed:Array=[];var facts={}
func ck(ok:bool,label:String)->bool:
	if ok:good+=1
	else:failed.append(label);printerr("COMB_FAIL ",label)
	return ok
func finish():
	print("COMB_SOURCE_ADMISSION ",JSON.stringify({"passed":good,"failed":failed,"facts":facts}));quit(0 if failed.is_empty() else 1)
func _initialize():call_deferred("run")
func write(path:String,b:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(b);f.close()
func find_bytes(hay:PackedByteArray,needle:PackedByteArray,start:int=0)->int:
	var at=hay.find(needle[0],start)
	while at>=0:
		if at+needle.size()<=hay.size() and hay.slice(at,at+needle.size())==needle:return at
		at=hay.find(needle[0],at+1)
	return -1
func site(path:String)->Dictionary:
	return {"map":"5topure05-01","source":path,"external":true,"tour":false,"known_travel_domain":"10089","engaged":false,"poi_domain":"10089","poi_npc_id":"4180","poi_cell":[54,73],"cell":[54,73],"steps_left":0}
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var real=args[0];var home=OS.get_environment("HOME");var temp=args[1];var original=temp.path_join("source")
	if not ck(temp.get_file().begins_with("kx-comb-source-") and home==temp.path_join("home") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and FileAccess.get_file_as_string(original.path_join("fixture-note.txt")).begins_with("DISPOSABLE TEST COPY"),"safe isolated fixtures"):finish();return
	var q=Q.new("3560")
	if not ck(q.load_local(real),"real original 3560 source loads: "+q.src.error):finish();return
	var d=q.src.data
	ck(d.quest_id=="3560" and d.template=="23846" and d.monster_ids==["23846"] and d.type=="221600" and q.src.contract.species=="五毒女" and d.look=="481" and d.item=="2011207" and d.needed==5,"exact source task/instance/species/look/item chain")
	ck(d.npc.id=="4180" and d.npc.cell==[54,73] and d.target==Vector2i(51,61) and d.physical=="5topure05-01" and d.hero_xp==18133 and d.yuan_xp==21760 and d.row.prequest=="3546" and d.row.lv_min=="93","source original coordinates, reward, precondition and level")
	var r=Reader.new();r.open(real)
	var exact=r.decode_image(r.locate("data/eudemonface/10481.dds"));var wrong=r.decode_image(r.locate("data/eudemonface/00481.dds"))
	ck(exact!=null and wrong!=null and exact.get_data()!=wrong.get_data() and q.src.face!=null and q.src.face.get_image().get_data()==exact.get_data(),"actual declared 10481 portrait pixels, not same-number 00481")
	ck(d.presentation=="portrait" and q.src.item_icon==null and d.item_icon_ref=="data/itemminicon/2019087.dds","actual missing body and item icon are not substituted")
	ck(q.src.is_current() and q.current() and q.rules.scales_per_victory==1 and q.rules.hero_xp_divisor==100,"source proof and defaults")
	facts.real={"portrait":d.face_ref,"presentation":d.presentation,"template":d.template,"item_icon_missing":q.src.item_icon==null,"local_reward":int(d.hero_xp)/100}
	var p={"level":13,"xp":0,"gold":0,"inventory":{}}
	var st=q.status(p)
	ck(st.ok and st.mode=="offer" and st.award==181 and st.blocked=="","explicit local entry, original reward value separate")
	var conf="user://comb-test-strict.json"
	write(conf,JSON.stringify({"entry_policy":"require_original_level"}).to_utf8_buffer())
	var strict=Q.new("3560")
	ck(strict.load_local(real,100,conf) and not strict.status(p).blocked.is_empty(),"strict original 93-level gate")
	write(conf,JSON.stringify({"entry_policy":"require_original_level_and_3546"}).to_utf8_buffer())
	ck(strict.load_local(real,100,conf) and not strict.status({"level":93,"xp":0}).blocked.is_empty(),"missing original precondition cannot be declared cleared")
	write(conf,JSON.stringify({"combs_per_victory":2,"enemy_stats":{"hp":500}}).to_utf8_buffer())
	ck(strict.load_local(real,100,conf) and strict.rules.scales_per_victory==2 and strict.rules.fish_stats.hp==500 and strict.status(p).award==181,"independent configurable local drop/difficulty, no source override")
	write(conf,JSON.stringify({"combs_per_victory":6}).to_utf8_buffer())
	ck(Policy.load_policy(conf,"3560").is_empty(),"no more than required count per local win")
	DirAccess.remove_absolute(conf)
	for key in ["wrongface","duplicatemob","duplicatequest"]:
		var no=Q.new("3560")
		ck(not no.load_local(temp.path_join(key)) and no.src.data.is_empty(),key+" refuses false identity: "+no.src.error)
	var copy=Q.new("3560")
	if not ck(copy.load_local(original),"disposable exact-source copy"):finish();return
	var mark=original.path_join("ini/MapFlagNPC.ini");var before=FileAccess.get_file_as_bytes(mark);var bytes=before.duplicate();bytes.append_array("\r\n;isolated changed map file\n".to_utf8_buffer())
	var old=p.duplicate(true);write(mark,bytes)
	ck(not copy.current() and not copy.talk(p,site(original),"offer",func(_n):return {"ok":true}).ok and p==old,"source changed after load, actual action denied before any candidate")
	write(mark,before)
	ck(copy.current() and copy.talk(p,site(original),"offer",func(_n):return {"ok":true}).ok and p.native_hunt_3560.combs==0 and p.native_hunt_3560.accepted,"restored exact same source permits actual local acceptance on test site fixture")
	var old_state=p.duplicate(true)
	ck(not p.has("native_hunt_3556") and not p.has("native_hunt_3557") and p.gold==0 and p.inventory.is_empty(),"separate new collection record, no item or silver injection")
	var qfile=original.path_join("ini/Questinfo.dat");var qraw=FileAccess.get_file_as_bytes(qfile)
	# New source fingerprint cannot silently adopt another reward for an ongoing record.
	var start=find_bytes(qraw,"[quest_id:3560]".to_utf8_buffer())
	var at=find_bytes(qraw,"18133".to_utf8_buffer(),start)
	if not ck(start>=0 and at>start,"exact source reward within original task, no GBK byte conversion"):finish();return
	var changed=qraw.duplicate();changed[at+4]=52
	write(qfile,changed)
	# Exact GBK bytes are restored after this explicitly isolated negative test.
	var stale=Q.new("3560");var admitted=stale.load_local(original)
	ck(admitted and stale.src.data.hero_xp==18134 and not stale.status(p).ok,"changed original reward cannot silently adopt old ongoing receipt")
	write(qfile,qraw);ck(copy.current() and p==old_state,"restored quest bytes and preserved receipt")
	var synthetic=Q.new("3560");var nat=temp.path_join("native")
	if not ck(synthetic.load_local(nat) and synthetic.src.data.presentation=="model" and synthetic.current(),"synthetic look400-as-481 TEST geometry with essential clips admits native path"):finish();return
	facts.synthetic={"purpose":"model-admission fixture; not original look481","mode":synthetic.src.data.presentation}
	# Hot addition is tested only in our disposable copy, not the real client.
	var target=original.path_join("c3/monster/481");DirAccess.make_dir_recursive_absolute(target)
	for file in ["1.c3","1.dds","100.c3","110.c3","120.c3","401.c3","320.c3","330.c3","520.c3"]:
		DirAccess.copy_absolute(nat.path_join("c3/monster/481/"+file),target.path_join(file))
	ck(not copy.current(),"new source files invalidate old cached portrait proof")
	var hot=Q.new("3560")
	ck(hot.load_local(original) and hot.src.data.presentation=="model" and hot.status(p).ok and p==old_state,"explicit recheck of complete synthetic source chooses model and preserves accepted legitimate identity")
	var action=nat.path_join("c3/monster/481/401.c3");DirAccess.remove_absolute(action)
	ck(not synthetic.current(),"changed required model animation invalidates previous proof")
	var fallback=Q.new("3560")
	ck(fallback.load_local(nat) and fallback.src.data.presentation=="portrait" and fallback.src.face.get_image().get_data()==exact.get_data(),"missing essential clip uses exact original portrait only")
	DirAccess.remove_absolute(nat.path_join("data/eudemonface/10481.dds"))
	var unavailable=Q.new("3560")
	ck(not unavailable.load_local(nat),"no body and no declared portrait cannot invent substitute")
	finish()
