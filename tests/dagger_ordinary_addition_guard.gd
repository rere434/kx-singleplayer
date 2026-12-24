extends SceneTree
## Every admitted 570 original grade/rank checked against raw fields and one
## prior real paid UID's already opened +1 stone. Explicit author-only +8
## ledger/cap inputs never write the old history or purchase anything.
const Book=preload("res://rules/rule_book.gd")
const Add=preload("res://game/addition_smith.gd")
const A=preload("res://game/addition_state.gd")
const Review=preload("res://game/dagger_ordinary_addition_review.gd")
const High=preload("res://game/equipment_high_add_smith.gd")
const Titles=preload("res://game/premium_weapon_title.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Disk=preload("res://app/persistence.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
var checks=0;var bad=[];var writes=0;var declines=0;var evidence={}
func _initialize():run.call_deferred()
func ck(v:bool,label:String)->bool:
	checks+=1
	if not v:bad.append(label);printerr("DAGGER_ORDINARY_FAIL ",label)
	return v
func accept(_p:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func deny(_p:Dictionary)->Dictionary:declines+=1;return {"ok":false}
func same(a,b)->bool:return Same.same_data(a,b)
func done():print("DAGGER_ORDINARY_GUARD ",JSON.stringify({"checks":checks,"errors":bad,"memory_accepts":writes,"memory_denials":declines,"source_slot_writes":0,"evidence":evidence}));quit(0 if bad.is_empty() else 1)
func read_raw(path:String)->Dictionary:
	var found={};var f=FileAccess.open(path,FileAccess.READ)
	var h=f.get_line().trim_prefix("\uFEFF").split("\t");var pos=h.find("uID")
	if pos<0:return {}
	while not f.eof_reached():
		var a=f.get_line().split("\t",true)
		if a.size()!=h.size() or not a[pos].begins_with("570"):continue
		if found.has(a[pos]):return {}
		var r={}
		for i in h.size():r[h[i]]=a[i]
		found[a[pos]]=r
	return found
func run():
	var args=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if args.size()!=2 or not home.get_file().begins_with("kx-dagger-ordinary-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or FileAccess.file_exists(Review.LOCAL) or FileAccess.file_exists(Add.LOCAL):quit(3);return
	var root_=args[0];var seed=args[1];var hash0=FileAccess.get_sha256(seed);var p=Disk.unpack_slot(Disk.read_json(seed).value).profile
	var id="570004";var original=p.duplicate(true);var mark=A.record(p,id)
	if not ck(p.gold==162 and p.wins==3 and p.level==193 and Iron.hand(p)==id and Titles.issued(p,id) and mark.uid==1 and mark.rank==0 and mark.wear==0 and A.material_quantity(A.inspect(p),"stones",1)==1 and p.inventory[A.STONE]==1 and A.valid_material(p,A.inspect(p)),"actual earlier 98-paid UID/current title; one real opened +1 stone; 3 wins and 162 silver"):done();return
	var b=Book.new();b.setup()
	if not ck(b.load_accessories(root_).ok and b.load_quality(root_).ok and b.load_additions(root_) and b.load_sockets(root_) and b.load_durability(root_),"actual sources loaded into existing book"):done();return
	b.armor.load_local(root_,b.quality_source.armor_grade)
	var s=Add.new();var f=b.addition_source
	if not ck(s.setup(root_,f) and f.dagger_review_enabled and f.review_current() and f.reviewed_dagger_bases.size()==26 and f.weapon_rows.size()==1040 and f.all_accessory_rows().size()==474 and f.armor_rows.size()==800 and s.policy.max_rank==12 and s.stone_points(1)==20 and s.stone_points(8)==9000 and f.material_tiers["8"].pack=="2010037","all 2314 ordinary equipment source forms; exactly 130 new dagger forms; existing +1/+8 not altered"):done();return
	var hs=High.new()
	if not ck(hs.setup(root_,b) and hs.source.limits.size()==791,"independent unmodified original high-addition limit table"):done();return
	var raw=read_raw(root_.path_join("ini/sdb_tsv/ItemType.tsv"));var vec={}
	for line in FileAccess.get_file_as_string(root_.path_join("ini/ItemAdd.ini")).split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=15 or not a[0].begins_with("570"):continue
		var key=a[0]+"/"+a[1]
		if vec.has(key):vec[key]=[]
		else:vec[key]=a
	if not ck(raw.size()==130 and vec.size()==468,"actual unique 26×5 original item rows and 26×18 full raw rank rows; high rows are evidence, not permission"):done();return
	var variants=f.weapons.rows.duplicate();variants.merge(f.weapons.grade_rows);variants.merge(f.weapons.advanced_rows)
	var raw_rank_checks=0
	for number in range(0,251,10):
		var base="570%03d"%number
		if not ck(f.reviewed_dagger_bases.get(base)==12 and Review.all_grades(base,variants,raw) and not hs.source.limits.has(base) and hs.source.limit(base)==0,"verified local-only base "+base):done();return
		for grade in 5:
			var q=str(int(base)+grade);var row=f.row(q)
			var valid=f.has(q) and row.quality_rank==grade and row.kind=="weapon" and row.stat=="atk" and row.bonus.size()==12 and not row.bonus.has("13") and not row.bonus.has("14") and raw[q].ucAddLevelLimit=="12" and not f.supports_piece(q,{"rank":13,"points":0})
			var prev=[0,0]
			for rank in range(1,13):
				var original_row=vec.get(base+"/"+str(rank),[])
				if original_row.size()!=15:valid=false;break
				for j in range(2,15):
					if j not in [4,9] and original_row[j]!="0":valid=false
				var actual=[int(original_row[4]),int(original_row[9])]
				if (actual[0]<prev[0] or actual[1]<prev[1] or actual==prev or actual!=row.bonus.get(str(rank))):valid=false;break
				prev=actual;raw_rank_checks+=1
			if not ck(valid,"actual row/grade/rank vector and capped source "+q):done();return
	ck(raw_rank_checks==1560 and f.row("570004").bonus["1"]==[4,4] and f.row("570004").bonus["8"]==[33,29] and f.row("570254").bonus["12"]==[42,753] and not f.has("570264") and not f.has("564003"),"all 1560 mapped ordinary grade/rank vectors; no extrapolated IDs or rank13")
	var changed=raw.duplicate(true);changed["570004"].ucAddLevelLimit="14"
	ck(not Review.all_grades("570000",variants,changed),"one mismatched raw grade cap disables the entire reviewed five-grade family")
	changed=raw.duplicate(true);changed.erase("570002")
	ck(not Review.all_grades("570000",variants,changed) and not Review.base_id("570260") and not Review.base_id("564000"),"missing raw middle grade and other classes/out-of-range refused")
	var svc=f.weapons.actual_service(p)
	if not ck(svc!=null and svc.equipped_state(p,true).ok and f.role_issue(p,id,true)=="" and Titles.issued(p,id),"actual owner, active hand, skill/UID/title verified by existing production service"):done();return
	var frame=svc.facts_for(id)
	var attack0=Iron.attack(100,p,frame,f);var q=s.quote(p,"add",id,1)
	if not ck(q.ok and q.piece.rank==1 and q.points_added==20 and q.fee==0 and q.piece.uid==1 and not s.commit(p,q.token,deny).ok and same(p,original),"declined write leaves actual stone, owner/title, UID, and money"):done();return
	q=s.quote(p,"add",id,1)
	if not ck(q.ok and s.commit(p,q.token,accept).ok and A.record(p,id).rank==1 and A.record(p,id).uid==1 and A.record(p,id).wear==0 and not p.inventory.has(A.STONE) and A.valid_material(p,A.inspect(p)) and p.gold==162 and p.wins==3 and Titles.issued(p,id) and same(p[Titles.KEY],original[Titles.KEY]) and same(p[Titles.ORIGIN],original[Titles.ORIGIN]),"one actual previous +1 stone is consumed once on same paid UID; no new payment or win"):done();return
	var attack1=Iron.attack(100,p,frame,f)
	ck(f.extra(p,id,"atk")==[4,4] and attack1==Iron.Policy.attack(100,int(frame.pct)+4,int(frame.flat)+4,frame.local_rules) and attack1>attack0,"actual existing attack formula uses original percent+flat exactly once")
	var cold=JSON.parse_string(JSON.stringify(p))
	ck(same(A.record(cold,id),A.record(p,id)) and Titles.issued(cold,id) and Iron.attack(100,cold,frame,f)==attack1 and not cold.inventory.has(A.STONE),"cold UID/title and equipped +1 attack survive")
	# The following is explicitly an authored memory-only ledger, NOT earned
	# +8 material, purchase, or alteration of the actual previous slot.
	var h=p.duplicate(true);var a=A.inspect(h).duplicate(true);A.material_set(a,"stones",8,1);h[A.KEY]=a;h.inventory[A.STONE]=1
	var start=h.duplicate(true);q=s.quote(h,"add",id,8)
	if not ck(A.valid_material(h,A.inspect(h)) and q.ok and q.piece.uid==1 and q.points_added==9000 and q.pack_id=="2010037" and q.piece.rank==8 and q.piece.points==20 and s.commit(h,q.token,accept).ok,"author-only +8 source points follow unchanged production ordinary progress, no wallet purchase"):done();return
	var attack8=Iron.attack(100,h,frame,f)
	ck(h.gold==start.gold and h.wins==start.wins and A.record(h,id).uid==1 and A.record(h,id).rank==8 and A.record(h,id).points==20 and not h.inventory.has(A.STONE) and f.extra(h,id,"atk")==[33,29] and attack8==Iron.Policy.attack(100,int(frame.pct)+33,int(frame.flat)+29,frame.local_rules) and Titles.issued(h,id),"controlled +8 actual vector and no duplicate stone or paid UID")
	# A controlled terminal marker and a single authored +1. A real user cannot
	# make this marker without prior actual stones; this is only a cap assertion.
	var cap=h.duplicate(true);a=A.inspect(cap).duplicate(true);a.pieces[id].rank=12;a.pieces[id].points=0;A.material_set(a,"stones",1,1);cap[A.KEY]=a;cap.inventory[A.STONE]=1
	var cap_before=cap.duplicate(true)
	ck(f.supports_piece(id,A.record(cap,id)) and not f.supports_piece(id,{"rank":13,"points":0}) and not f.supports_piece(id,{"rank":12,"points":1}) and not s.quote(cap,"add",id,1).ok and not hs.preview(cap,"fuse",id,"570000").ok and same(cap,cap_before),"native missing high limit and ordinary cap reject further stone/fusion without discarding")
	ck(not s.preview(cap,"donor",id,1,"570000").ok and s.preview(cap,"donor",id,1,"570000").code=="review" and same(cap,cap_before),"no new dagger donor route or title retirement")
	var wrong=original.duplicate(true);wrong.erase(Titles.KEY);ck(not s.preview(wrong,"add",id,1).ok,"removing original premium title cannot obtain addition")
	wrong=original.duplicate(true);wrong[Iron.KEY]="";ck(not s.preview(wrong,"add",id,1).ok,"owned but not active hand is not eligible")
	# Toggling only this reviewed path invalidates a live quote and preserves
	# existing marks; unrelated original additional sources stay available.
	var live=original.duplicate(true);q=s.quote(live,"add",id,1)
	var file=FileAccess.open(Review.LOCAL,FileAccess.WRITE);file.store_string('{"enabled":false}');file.close()
	ck(q.ok and not s.commit(live,q.token,accept).ok and same(live,original) and not f.has(id) and not f.supports_piece(id,A.record(p,id)) and f.has("431000") and A.record(p,id).rank==1,"explicit opt-out denies staged quote and old marked combat admission; no erasure or unrelated weapon lock")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Review.LOCAL))
	ck(f.review_current() and f.has(id) and f.supports_piece(id,A.record(p,id)) and same(A.record(cold,id),A.record(p,id)),"restore reviewed material proof for same already obtained UID")
	ck(FileAccess.get_sha256(seed)==hash0,"actual earlier source slot bytes untouched")
	evidence={"original_rows":raw.size(),"base_families":f.reviewed_dagger_bases.size(),"ordinary_vectors":raw_rank_checks,"uid":int(mark.uid),"attack_fixed_base100":[attack0,attack1,attack8],"candidate_rank1":int(A.record(p,id).rank),"author_only_rank8":int(A.record(h,id).rank),"author_only_remainder":int(A.record(h,id).points),"gold":int(p.gold),"wins":int(p.wins),"high_limit":hs.source.limit(id)}
	done()
