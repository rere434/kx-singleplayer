extends SceneTree
const A=preload("res://game/alchemy.gd")
const P=preload("res://game/permanent_draughts.gd")
const F=preload("res://game/attribute_draught_facts.gd")
const H=preload("res://game/hero_growth.gd")
const Y=preload("res://game/yuan_ying.gd")
const D=preload("res://game/yuanying_growth.gd")
var checks=0;var failures=[]
func ck(v:bool,s:String):
	checks+=1
	if not v:failures.append(s);printerr("PERMANENT_GUARD_FAIL ",s)
func _initialize():call_deferred("run")
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func paid(p:Dictionary,m,body:String,id:String)->bool:
	var q=m.quote(p,body,id)
	return q.ok and m.commit(p,q.token,func(_c):return {"ok":true}).ok
func run():
	var source=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	var a=A.new();var h=H.new();var model=P.new()
	if not a.load_local(source,"","").ok or not h.prepare(source,13).ok or not model.load_source(source,h):printerr(a.reason," ",model.why);quit(1);return
	ck(a.recipes.size()==69 and a.verified_herbs.size()==177 and model.items.size()==9 and F.PAUSED_PET.size()==9,"all69 source recipes,177 distinct herbs, nine active human and nine paused pet")
	for id in F.FACTS:
		var x=F.FACTS[id]
		var recipes=a.recipes.values().filter(func(r):return r.product==id)
		ck(recipes.size()==1 and recipes[0].grade+1==x[1] and recipes[0].stat=="permanent_point" and recipes[0].amount==1 and model.items[id].scope==x[2],"one exact source recipe and point scope "+id)
	for id in F.PAUSED_PET:ck(not model.items.has(id) and not F.allowed(id,"hero") and not F.allowed(id,"yuan") and a.recipes.values().all(func(r):return r.product!=id),"actual paused pet not exposed "+id)
	var p={"created_role":{"version":1,"name":"配点夹具","leader":0,"avatar":"player_0001","school_id":1,"school_name":"蜀山","starter_type":"402700","opening_mode":"adventure"},"level":13,"xp":0,"inventory":{"1100102":2,"1100087":2},"gold":1000,"wins":7,"claimed":["a","b","c","d","e","f","g"]}
	h.at_birth(p);var baseline=h.bonus(p);var no_yuan=Y.status(p)
	ck(no_yuan.ok and not no_yuan.exists and not model.check(p,"yuan","1100087").ok,"no ghost yuan")
	var c=model.quote(p,"hero","1100102");var old=p.duplicate(true);model.cancel()
	ck(c.ok and not model.commit(p,c.token,func(_c):return {"ok":true}).ok and p==old,"cancel no inventory or points")
	c=model.quote(p,"hero","1100102");ck(c.ok and not model.commit(p,c.token,func(_c):return {"ok":false}).ok and p==old,"failed actual writer no side effects")
	ck(paid(p,model,"hero","1100102") and h.status(p).reserve==1 and h.status(p).draught_points==1 and h.bonus(p)==baseline and int(p.inventory["1100102"])==1,"exact +1 free but no direct stat mutation")
	ck(not model.check(p,"hero","1100102").ok,"one-time same-body dose")
	ck(paid(p,model,"hero","1100087") and h.status(p).reserve==2 and int(p.inventory["1100087"])==1,"ordinary and dual-use types add same separate free pool")
	var q=h.preview(p,"mode",{"mode":"manual"});p=q.next_profile
	q=h.preview(p,"assign",{"points":[2,0,0,0,0]});p=q.next_profile
	ck(q.ok and h.status(p).reserve==0 and int(h.bonus(p)[0])>int(baseline[0]),"actual normal manual allocation uses those real points")
	q=h.preview(p,"reset",{});p=q.next_profile
	ck(q.ok and h.status(p).reserve==2 and not model.check(p,"hero","1100087").ok,"reallocation never clears dose lifetime receipt")
	var broken=p.duplicate(true);broken[H.KEY][F.KEY].used.append("1100087")
	ck(not h.status(broken).ok,"duplicate receipt corrupt cannot grant points")
	broken=p.duplicate(true);broken[H.KEY][F.KEY].owner.name="另一个人"
	ck(not h.status(broken).ok,"other body receipt not accepted")
	put(Y.OVERRIDE,'{"unlock_level":13}')
	var y=Y.quote(p,source)
	ck(y.ok and Y.commit(p,source,y,func(_x):return {"ok":true}).ok,"explicit isolated lower unlock, actual separate owner Yuan")
	ck(not model.check(p,"yuan","1100102").ok,"four low medicines explicitly cannot target yuan")
	var hb=h.status(p);var yr=Y.status(p).data;var ybase=Y.stats(yr,Y.policy())
	ck(paid(p,model,"yuan","1100087") and D.view(Y.status(p).data).remaining==1 and h.status(p)==hb and not p.inventory.has("1100087"),"same high pill on each distinct body, distinct shared inventory spend")
	var rec=Y.status(p).data;var yp=D.allocate_preview(rec,{"hp":0,"mp":0,"atk":1,"def":0,"spd":0})
	ck(yp.ok and Y.development_commit(p,source,yp,func(_c):return {"ok":true}).ok and D.view(Y.status(p).data).remaining==0 and Y.stats(Y.status(p).data,Y.policy()).atk==int(ybase.atk)+int(rec[D.KEY].coeff.atk),"yuan independent real allocation and actual combat stats, hero unchanged")
	var z=p.duplicate(true);z[Y.KEY][D.KEY][F.KEY].body="hero"
	ck(not Y.status(z).ok,"wrong-body record rejected")
	put(P.LOCAL,'{"enabled":false}')
	ck(not model.check(p,"hero","1100102").ok and h.status(p).draught_points==2 and D.view(Y.status(p).data).remaining==0 and Y.stats(Y.status(p).data,Y.policy()).atk>ybase.atk,"disable future use does not remove earned permanent points")
	ck(a.load_local(source,"","").ok and a.recipes.size()==60,"disable only newly added family")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.LOCAL))
	ck(a.load_local(source,"","").ok and a.current_grade(p)==9 and a.needed_wins("11805")==7 and a.fee("11805")==40,"true new cap grade9 through seven actual receipt-shaped guard fixture, fee40")
	var less=p.duplicate(true);less.wins=6;less.claimed.pop_back()
	ck(a.current_grade(less)==8 and not a.grade_gate(less,"11805").ok,"no grade9 before seventh receipt")
	var inv={"1100087":1,"4133606":1,"4138606":1,"4140206":1};var sample=p.duplicate(true);sample.inventory=inv
	ck(a.recipes["11802"].ingredients.count("4133606")==2 and not a.check(sample,"11802","craft",true).ok,"raw duplicated herb requires exactly two")
	var cap=sample.duplicate(true);cap.inventory["4133606"]=999998
	ck(not a.check(cap,"11802","collect",true).ok,"two herbs cannot exceed CAP from CAP-1")
	var q2=a.quote(sample,"11802","collect",true)
	ck(q2.ok and a.commit(sample,q2.token,true,func(_c):return {"ok":true}).ok and sample.inventory["4133606"]==3,"one commission adds exact original two same-ID herbs")
	q2=a.quote(sample,"11802","craft",true)
	ck(q2.ok and a.commit(sample,q2.token,true,func(_c):return {"ok":true}).ok and sample.inventory["4133606"]==1 and sample.inventory["1100088"]==1 and not sample.inventory.has("1100087"),"real aggregated craft removes exactly two and one precursor")
	# All exact native IDs have a lifetime ceiling, not a mutable counter.
	var owner=F.owner(p);var all_hero={};var all_yuan={};var valid_all=true
	for id in F.FACTS:
		var collect_hero=F.grant(all_hero,owner,"hero",id)
		if not collect_hero.ok:valid_all=false;break
		all_hero=collect_hero.record
		if F.allowed(id,"yuan"):
			var collect_yuan=F.grant(all_yuan,owner,"yuan",id)
			if not collect_yuan.ok:valid_all=false;break
			all_yuan=collect_yuan.record
	ck(valid_all and F.read(all_hero,owner,"hero").used.size()==9 and F.read(all_yuan,owner,"yuan").used.size()==5 and not F.grant(all_hero,owner,"hero","1100105").ok and not F.grant(all_yuan,owner,"yuan","1100091").ok,"lifetime native ceilings nine hero/five Yuan")
	# Explicit source-only fixture. Never change user's true original table.
	var dir_=DirAccess.create_temp("kx-point-draught-source-");dir_.make_dir_recursive("ini/sdb_tsv");var tmp=dir_.get_current_dir()
	DirAccess.copy_absolute(source.path_join("version.dat"),tmp.path_join("version.dat"));DirAccess.copy_absolute(source.path_join("ini/PrescriptionType.ini"),tmp.path_join("ini/PrescriptionType.ini"))
	var orig=FileAccess.get_file_as_string(source.path_join("ini/sdb_tsv/ItemType.tsv"));var changed=[]
	for line in orig.split("\n"):changed.append(line.replace("增加1点属性点","增加2点属性点") if line.begins_with("1100102\t") else line)
	put(tmp.path_join("ini/sdb_tsv/ItemType.tsv"),"\n".join(changed))
	ck(a.load_local(tmp,"","").ok and a.recipes.size()==65 and not a.recipes.has("12104") and a.recipes.has("11805"),"native modified foundation blocks its exact four dependent rows only")
	put(tmp.path_join("version.dat"),"5671")
	ck(a.load_local(tmp,"","").ok and a.recipes.size()==60,"unreviewed client version cannot grant permanent points; previous recipes unaffected")
	print("PERMANENT_DRAUGHTS_GUARD ",JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)
