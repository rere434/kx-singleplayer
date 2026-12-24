extends SceneTree
const Art=preload("res://game/pet_arts.gd")
const D=preload("res://game/native_divine_art.gd")
const B=preload("res://game/pet_birth_stats.gd")
const J=preload("res://game/pet_journal.gd")
const R=preload("res://game/role_creation.gd")
const H=preload("res://game/native_pet_traits.gd")
var checks=0;var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,n:String):
	checks+=1
	if not ok:errors.append(n)
func finish():
	print("NATIVE_DIVINE_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
# Synthetic fixtures solely exercise guard algebra, not paid play claims.
func fixture(sid:String,ledger)->Dictionary:
	var school=R.TYPE_BY_SCHOOL.find(sid);var name=D.TYPES[sid][0];var body="monster_"+D.TYPES[sid][1]
	var p={"created_role":{"version":1,"leader":0,"school_id":school,"name":"核验","avatar":"player_0001","starter_type":sid,"opening_mode":"adventure"},"pets":{"starter":{"type_id":sid,"name":name,"avatar":body,"origin":"local_native_starter","attrs":{"hp":117,"atk":31,"def":11,"spd":23},"birth_mana_gain":17}},"gold":2000,"wins":9}
	ledger.assign_new(p.pets.starter,"starter")
	J.released(p,"starter",ledger)
	var uid=p.pets.starter.birth6.uid
	p[J.KEY].individuals[uid].wins=8;p[J.KEY].individuals[uid].entered=true
	return p
func unit_data(p:Dictionary)->Dictionary:
	var pet=p.pets.starter
	return {"id":"pet1","side":"ally","auto_template":"local_starter","source_pet_id":"starter","source_type":pet.type_id,"source_appearance":pet.avatar,"birth_source_uid":pet.birth6.uid,"hp":117,"max_hp":117,"mp":78,"max_mp":78,"atk":31,"def":11,"spd":23,"skills":[]}
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var art=Art.new();art.load_local(source);var d=art.native;var ledger=B.new()
	ck(ledger.open(source,"").ok and d.species.size()==6 and d.grades.size()==9 and art.rows.size()==2,"actual source nine passive grades and six exact species, unchanged two active roots: "+str(d.species.keys())+" "+str(d.grades.keys()))
	if d.grades.size()!=9 or d.species.size()!=6:finish();return
	var h=H.new();h.c.root_path=source;h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var pet_bytes=h.blob("ini/EudemonType.ini");var desc=h.sections(h.blob("ini/MagicExplain.ini"),{D.ID:true})[D.ID]
	var mag=h.blob("ini/sdb_tsv/MagicType.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false);var sta=h.blob("ini/sdb_tsv/SkillStatus.tsv").get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	var clone=mag.duplicate()
	for row in mag:
		if row.begins_with(D.ID+"\t4\t"):clone.append(row);break
	d.index(source,h,pet_bytes,desc,clone,sta);ck(d.grades.size()==3,"duplicate IV locks later")
	var change=desc.duplicate();change.Explain3+="X"
	d.index(source,h,pet_bytes,change,mag,sta);ck(d.grades.size()==2,"official wording conflict locks grade III")
	var bad=sta.duplicate()
	for i in bad.size():
		if bad[i].begins_with(D.ID+"06\t"):bad[i]=bad[i].replace("Eud_Skill_62101901_persist_3","other");break
	d.index(source,h,pet_bytes,desc,mag,bad);ck(d.grades.size()==5,"different original persistent status locks VI")
	d.index(source,h,pet_bytes,desc,mag,sta)
	for sid in d.species:
		var p=fixture(sid,ledger);var q=d.offer(p,"starter",ledger,art.cfg);var before=p.duplicate(true)
		ck(q.ok and q.native_rank==1 and not q.has("rank") and q.fee==art.cfg.silver_fee,"start exact species "+sid)
		ck(not d.commit(p,q,func(_n):return {"ok":false}).ok and p==before,"failed writer unchanged "+sid)
		for n in range(1,10):
			q=d.offer(p,"starter",ledger,art.cfg)
			if not q.ok:ck(false,"quote %s %d %s"%[sid,n,q]);break
			var money=p.gold
			ck(d.commit(p,q,func(_n):return {"ok":true}).ok and p.gold==money-q.fee and d.rank_of(p.pets.starter)==n,"paid grade fixture %s %d"%[sid,n])
			var u=unit_data(p);var save=p.duplicate(true)
			var expected={}
			for k in D.STATS:expected[k]=roundi(float(u[k])*D.PCT[n-1]/100.)
			ck(d.apply_start(u,p,"starter",p.pets.starter,ledger) and u[D.KEY].delta==expected and u.max_hp==u.hp and u.max_mp==u.mp and u.skills.is_empty(),"single exact base bonus, no cast %s %d"%[sid,n])
			var once=u.duplicate(true)
			ck(not d.apply_start(u,p,"starter",p.pets.starter,ledger) and once==u and p==save and art.pet_row(p.pets.starter).is_empty() and D.label(u)!="","no duplicate bonus, active skill or persistence edit")
		ck(not d.offer(p,"starter",ledger,art.cfg).ok,"IX ceiling")
		var mismatched=unit_data(p);mismatched.source_appearance="monster_400"
		ck(not d.apply_start(mismatched,p,"starter",p.pets.starter,ledger),"cannot borrow other body")
		var spoof=p.duplicate(true);spoof.pets.other=spoof.pets.starter.duplicate(true)
		ck(not d.apply_start(unit_data(spoof),spoof,"starter",spoof.pets.starter,ledger),"duplicate UID denied")
		var no_role=p.duplicate(true);no_role.erase("created_role")
		ck(not d.apply_start(unit_data(no_role),no_role,"starter",no_role.pets.starter,ledger),"owner required")
	var p=fixture("402700",ledger);var q=d.offer(p,"starter",ledger,art.cfg)
	ck(d.commit(p,q,func(_n):return {"ok":true}).ok,"rounding fixture")
	d.policy.rounding="floor";d.policy.include_fusion_mana=false
	var u=unit_data(p)
	ck(d.apply_start(u,p,"starter",p.pets.starter,ledger) and u[D.KEY].base.mp==61 and u[D.KEY].delta.hp==2 and u[D.KEY].delta.atk==0 and u[D.KEY].delta.mp==1,"explicit local floor excludes permanent fusion mana from percentage only")
	finish()
