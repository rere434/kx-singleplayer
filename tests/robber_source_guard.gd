extends SceneTree
const Logic=preload("res://quests/dialogue/robber.gd")
const Registry=preload("res://quests/hunt3557/registry.gd")
const Hunt=preload("res://quests/hunt3557/quest.gd")
var checks=0
var failed=[]
func ck(ok:bool,label:String)->bool:
	if ok:checks+=1
	else:failed.append(label)
	return ok
func done():
	print("ROBBER_AND_REGISTRY_GUARD ",JSON.stringify({"passed":checks,"failed":failed}));quit(0 if failed.is_empty() else 1)
func put(path:String,bytes:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(bytes);f.close()
func conf(path:String,value):put(path,JSON.stringify(value).to_utf8_buffer())
func at(root_:String)->Dictionary:return {"external":true,"source":root_,"map":"5topure05-01","known_travel_domain":"10089","tour":false,"engaged":false,"steps_left":0,"poi_domain":"10089","poi_npc_id":"4176","poi_cell":[52,46],"cell":[52,46]}
func succeed(_p):return {"ok":true}
func fail(_p):return {"ok":false}
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not a[1].get_file().begins_with("kx-robber-guard-") or not OS.get_environment("HOME")==a[1]+"/home":quit(2);return
	var actual=a[0];var temp=a[1];var source=temp+"/source";var q=Logic.new()
	if not ck(q.load_local(actual),"actual source 3603: "+q.why):done();return
	var r=q.rows["3603"]
	ck(r.start.id=="4176" and r.start.cell==[52,46] and r.orig_xp==13235 and r.orig_yuan==15882 and r.actual_xp==132 and r.prequest=="3546" and r.lv_min=="90","exact original dialogue facts")
	var p={"level":13,"xp":0,"gold":0};var cfg=temp+"/local.json"
	conf(cfg,{"entry_policy":"require_original_level"})
	ck(q.load_local(actual,100,cfg) and q.status(p).has("blocked") and not q.status({"level":90,"xp":0}).has("blocked"),"original level policy, not presumed open")
	conf(cfg,{"entry_policy":"require_original_level_and_3546"})
	ck(q.load_local(actual,100,cfg) and q.status({"level":99,"xp":0}).has("blocked"),"no proof of original flag and prerequisite")
	conf(cfg,{"id":"3604"});ck(not q.load_local(actual,100,cfg),"cannot alter source identity by local policy")
	conf(cfg,{"hero_xp_divisor":200});ck(q.load_local(actual,100,cfg) and q.status(p).row.actual_xp==66,"explicit local divisor")
	if not ck(q.load_local(source,100,""),"disposable original source copy"):done();return
	var w=at(source);var before=p.duplicate(true)
	for case in ["other_map","moving","tour","wrong_npc","remote"]:
		var site=w.duplicate(true)
		match case:
			"other_map":site.known_travel_domain="10305"
			"moving":site.steps_left=1
			"tour":site.tour=true
			"wrong_npc":site.poi_npc_id="4180"
			"remote":site.cell=[50,46]
		ck(not q.advance(p,site,"10089","4176",Vector2i(52,46),0,succeed).ok and p==before,"guard "+case)
	ck(not q.advance(p,w,"10089","4176",Vector2i(52,46),0,fail).ok and p==before,"failed write unchanged")
	ck(q.advance(p,w,"10089","4176",Vector2i(52,46),0,succeed).ok and p[Logic.KEY].phase==1,"isolated model acceptance (not live UI)")
	var accepted=p.duplicate(true);var path=source+"/ini/Questinfo.dat";var raw=FileAccess.get_file_as_bytes(path)
	put(path,FileAccess.get_file_as_bytes(temp+"/changed.txt"))
	ck(not q.current() and not q.advance(p,w,"10089","4176",Vector2i(52,46),1,succeed).ok and p==accepted,"in-flight source changed, no reward")
	var stale=Logic.new()
	ck(stale.load_local(source,100,"") and stale.rows["3603"].orig_xp==13236 and not stale.status(p).ok,"changed original reward can't adopt saved phase")
	put(path,FileAccess.get_file_as_bytes(temp+"/opaque.txt"));ck(not stale.load_local(source,100,""),"altered server flag not interpreted")
	put(path,raw)
	ck(q.current() and q.advance(p,w,"10089","4176",Vector2i(52,46),1,succeed).ok and p.level==14 and p.xp==32 and p[Logic.KEY].phase==2,"actual source original restored; one isolated reward")
	var paid=p.duplicate(true)
	ck(not q.advance(p,w,"10089","4176",Vector2i(52,46),1,succeed).ok and p==paid,"second completion rejected")
	var dup=source+"/ini/QuestInfo2.dat";var d=FileAccess.get_file_as_bytes(dup);d.append_array("\r\n[quest_id:3603]\r\n".to_utf8_buffer());put(dup,d)
	ck(not Logic.new().load_local(source,100,""),"cross-book duplicate refused")
	var entries=Registry.load_rows()
	ck(entries.map(func(e):return e.id)==["3557","3556","3560"] and entries.map(func(e):return e.stash)==["scales","crystals","combs"],"single registry preserves order and separate save fields")
	# Signature compatibility explicitly compares the old (pre-registry) formula.
	for id in ["3557","3556","3560"]:
		var h=Hunt.new(id)
		if not ck(h.load_local(actual,100,""),"actual existing source "+id):continue
		var v=h.src.data
		var evidence=[id,v.row.intention0,v.row.prequest,v.row.lv_min,v.row.lv_max,v.npc.id,v.npc.map,v.npc.cell,v.type,v.look,v.item,v.needed,v.hero_xp,v.yuan_xp]
		if id=="3560":evidence.append_array([v.template,v.face_ref,v.row.name,v.row.intentiondesp])
		ck(h._source_stamp()==JSON.stringify(evidence).sha256_text() and h._stash()==Registry.find(id).stash,"old saved source signatures byte-equivalent "+id)
	var reg=temp+"/registry.json"
	var payload={"schema":"kx.hunt-identity-registry/1","collections":entries.duplicate(true)}
	payload.collections.append(entries[0].duplicate(true));conf(reg,payload);ck(Registry.load_rows(reg).is_empty(),"duplicate identity quarantines registry")
	payload.collections=entries.duplicate(true);payload.collections[0].policy="../unsafe";conf(reg,payload);ck(Registry.load_rows(reg).is_empty(),"path names cannot escape packaged rule folder")
	payload.collections=entries.duplicate(true);payload.collections[2].legacy=true;conf(reg,payload);ck(Registry.load_rows(reg).is_empty(),"new entry cannot opt out of source verification")
	payload.collections=entries.duplicate(true);payload.collections[2].id="3603";conf(reg,payload);ck(Registry.load_rows(reg).is_empty(),"dialogue/patrol/other task identity cannot collide")
	done()
