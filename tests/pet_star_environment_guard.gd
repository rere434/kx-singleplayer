extends SceneTree
const H=preload("res://game/native_pet_traits.gd")
const R=preload("res://game/pet_star_environment.gd")
const S=preload("res://game/pet_star_melee.gd")
const D=preload("res://world/daylight_catalog.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const V=preload("res://game/vital_draughts.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,name_:String)->bool:
	if ok:passed+=1
	else:errors.append(name_)
	return ok
func make(h,sid:String,stars:int)->Dictionary:
	var body=S.SPEC[sid][1]
	var u={"id":"pet1","side":"ally","source_type":sid,"source_appearance":body,"source_pet_id":"test","birth_source_uid":"test-uid","auto_template":"hatched_catalog" if sid==R.CHIEF else "ascension_monkey","atk":200,"def":100,"spd":300,"hp":1000,"max_hp":1000,"mp":1000,"max_mp":1000,"skills":[]}
	var s=h.star_melee.at_star(sid,stars)
	s.merge({"schema":S.V,"source_type":sid,"source_body":body,"source_uid":"test-uid","source_key":"test","source_seat":"pet1","stars":stars,"original_star":stars,"policy":h.star_melee.config.duplicate(true)})
	u[S.KEY]=s
	return u
func context(phase:String)->Dictionary:
	# Explicit controlled context, NOT an original current world snapshot.
	return {"schema":R.BAND_SCHEMA,"map":"bamboo","phase":phase,"band":"day" if phase in ["day","nightfall"] else "night","clock":"fixed","ids":["1000"],"domain":""}
func done():
	print("PET_STAR_ENVIRONMENT_GUARD ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
func run():
	var args=OS.get_cmdline_user_args()
	if not ck(args.size()==1,"explicit original source"):done();return
	var h=H.new()
	var src=h.load_local(args[0]);var m=h.star_environment
	if not ck(src.ok and m.facts.size()==6 and m.nodes.get(R.CHIEF,{}).size()==12 and m.nodes.get(R.MONKEY,{}).size()==12,"exact six original passive roots and 24 body-specific star nodes; actual facts "+str(m.facts)+" node counts "+str(m.nodes.keys())):done();return
	for k in R.FACT:
		ck(m.facts[k].pct==R.FACT[k][2] and not m.facts[k].motion_enabled and m.facts[k].event==("eud_skill_62101301_start" if k in [R.NIGHTS[0],R.DAY] else "NULL"),"original passive no active, zero-duration raw evidence "+k)
	for sid in [R.CHIEF,R.MONKEY]:
		for star in [0,5,10,20,40,92]:
			for phase in ["day","nightfall","night","dawn"]:
				var a=make(h,sid,star);var prev=a.duplicate(true);var c=context(phase);var f=R.gate_facts(sid,star)
				var night=f[c.band];var speed=f.speed;var before=a.duplicate(true)
				m.apply_entry(a,c)
				if not ck(a.has(R.KEY) and a.atk==200+2*night and a.def==100+night and a.spd==300+3*(night+speed) and a.hp==prev.hp and a.mp==prev.mp and a.skills==prev.skills and a[S.KEY]==prev[S.KEY],"controlled original source map + speed tier "+sid+"/"+str(star)+"/"+phase):done();return
				var q=a[R.KEY]
				ck(q.source_uid=="test-uid" and q.environment==c and q.night_pct==night and q.speed_pct==speed and q.skill_ids.size()==int(night!=0)+int(speed!=0),"unique exact passive modifiers, no extra hit/passive cast")
				var immutable=a.duplicate(true);m.apply_entry(a,context("day"));ck(a==immutable,"same battle cannot re-enter phase or repeatedly compound")
	var a=make(h,R.CHIEF,18);m.apply_entry(a,{})
	ck(a.atk==200 and a.def==100 and a.spd==303 and a[R.KEY].environment.is_empty(),"missing actual world day/night remains neutral, independent original speed works")
	a=make(h,R.CHIEF,18);m.apply_entry(a,context("night"))
	ck(a.atk==204 and a.def==102 and a.spd==309 and a[R.KEY].night_pct==2 and a[R.KEY].speed_pct==1,"18★ combined actual +2% and +1% speed additive from one base")
	a=make(h,R.CHIEF,18);a.birth_source_uid="wrong";m.apply_entry(a,context("night"))
	ck(not a.has(R.KEY) and a.spd==300,"wrong owned identity cannot get bonuses")
	a=make(h,R.CHIEF,18);a.source_type="225600";m.apply_entry(a,context("night"))
	ck(not a.has(R.KEY),"same look or same name is not same original species")
	var c=context("night");c.band="day";ck(not R.band_ok(c),"wrong phase mapping refused")
	ck(R.band_for_map(context("night"),"southgate").is_empty(),"different map entry cannot reuse proof")
	ck(not R.band_ok({}),"missing entry not guessed from OS clock")
	var original=m.policy.duplicate(true);m.policy.nightwalk_enabled=false;a=make(h,R.CHIEF,18);m.apply_entry(a,context("night"))
	ck(a.atk==200 and a.def==100 and a.spd==303,"independent local switch hides night contribution, keeps exact speed")
	m.policy=original.duplicate(true);m.policy.speed_enabled=false;a=make(h,R.CHIEF,18);m.apply_entry(a,context("night"))
	ck(a.atk==204 and a.def==102 and a.spd==306,"independently switched speed without hidden duplicate")
	m.policy=original.duplicate(true)
	var d=D.new()
	if not ck(d.open(args[0]),"real original map daylight source available"):done();return
	# Test real daylight bound source. We do not mutate the source clock.
	var found=[]
	for map in ["bamboo","southgate","hou-pk01","5topure05-01"]:
		var bound=d.bound({"map":map,"external":true,"tour":false,"known_travel_domain":""})
		if bound.get("ok",false):found.append([map,bound.record.switch,bound.ids])
	print("PET_STAR_ENVIRONMENT_ORIGINAL_MAPS ",JSON.stringify(found))
	ck(not found.is_empty(),"at least one actual original day/night source domain was bound")
	done()
