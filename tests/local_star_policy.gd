extends SceneTree
## Intentional synthetic boundary cases using the real 5670 species-range loader.
## None of these fixture births, levels, quantities or maximum donors is a player-earned pet.
const Star=preload("res://game/local_star_assessment.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Role=preload("res://game/role_creation.gd")
var checks=0;var failed=[];var fact={}
func ck(v,n):
	checks+=1
	if not v:failed.append(n);printerr("STAR_POLICY_FAIL ",n)
func _initialize():call_deferred("run")
func pet(g,id:String,q:float,original:int=0,main:bool=false)->Dictionary:
	var p={"name":"火云老道","type_id":"200110","avatar":"monster_101","level":30 if main else 20,"loyalty":75,"total_stars":original,"deployed":main,"xp":0,"attrs":{"hp":1000,"atk":209,"def":86,"spd":139}}
	if main:p.field_slot="pet1"
	if not g.initials.assign_new(p,id):return {}
	for k in g.initials.Keys:
		var b=g.initials.rows["200110"].bounds[k];var v=int(b[0])+floori((int(b[1])-int(b[0]))*q)
		p.birth6.born[k]=v;p.birth6.current[k]=v
	return p
func fresh(g,q:float=.7,old:int=0)->Dictionary:
	var p=g.new_profile();p.pet_individual_schema=g.initials.SCHEMA;p.pets={"main":pet(g,"main",q,old,true),"aux":pet(g,"aux",1.),"aux2":pet(g,"aux2",1.)}
	return p
func run():
	var safe=OS.get_environment("HOME")
	if not safe.get_file().begins_with("kx-local-star-policy-"):quit(1);return
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var b=Book.new();var ok=b.setup();var g=Growth.new().setup(b);var src=g.load_birth_source(source,"")
	ck(ok.ok and src.ok and g.initials.rows.has("200110"),"current real external source loaded")
	if not src.ok:print(failed);quit(1);return
	var star=g.star_policy;var normal=star.cfg.duplicate(true)
	var ranges={};var middle={};var maxes={};var zero={};var lows={}
	for k in Star.KEYS:ranges[k]=[0,100000];middle[k]=50000;maxes[k]=100000;zero[k]=[100,100];lows[k]=100
	ck(Star.score(middle,ranges,normal).score==4375 and Star.score(maxes,ranges,normal).score==35000,"endpoints and overflow-safe exact cubic")
	ck(Star.score(lows,zero,normal).score==0,"constant range gives no free score")
	ck(Star.score({"hp":-1},ranges,normal).is_empty(),"malformed or out-of-range input rejected")
	ck(star.configure(normal,{"power":1,"weights":{"hp":1000}}).ok and star.cfg.power==1,"explicit bounded linear local adjustment")
	for change in [{"power":0},{"power":4},{"power":1.5},{"power":true},{"weights":{"luck":50}},{"weights":{"hp":30001}},{"weights":{"hp":-1}},{"extra":1}]:
		ck(not star.configure(normal,change).ok,"invalid config "+str(change))
	ck(star.configure(normal,{"weights":{"hp":1000,"mp":0,"atk":0,"def":0,"agi":0}}).ok,"sum boundary1000 matches parameter workbench")
	ck(not star.configure(normal,{"weights":{"hp":999,"mp":0,"atk":0,"def":0,"agi":0}}).ok,"sum999 rejected by runtime and workbench")
	ck(not star.configure(normal,{"weights":{"hp":0,"mp":0,"atk":0,"def":0,"agi":0}}).ok,"all-zero weights rejected by runtime and workbench")
	ck(star.configure(normal,{"weights":{"hp":30000,"mp":30000,"atk":30000,"def":30000,"agi":30000}}).ok,"sum150000 accepted at upper bound")
	star.configure(normal,{})
	var p=fresh(g);var copy=p.duplicate(true)
	var estimated=g.fusion_preview(p,"main","aux")
	ck(estimated.ok and not estimated.local_star.write and estimated.local_star.delta>0 and p==copy and not p.has(Star.MODE_KEY),"default disabled and offer preview read-only")
	var plain=p.duplicate(true);var ordinary=g.fuse(plain,"main","aux")
	ck(ordinary.ok and not plain.has(Star.MODE_KEY) and not plain.pets.main.has(Star.RECORD) and plain.pets.main.total_stars==0,"normal disabled fusion unchanged")
	var selected=g.fusion_preview(p,"main","aux","",true)
	ck(selected.ok and selected.slots==1 and selected.local_star.write and selected.local_star.after.stars>=15 and selected.local_star.next_effective==selected.local_star.after.stars and p==copy,"first explicit positive projected score/old one-slot gate")
	ck(not g.fuse(p,"main",["aux","aux2"],"",true).ok and p==copy,"projected unlock cannot add a second donor this very transaction")
	var actual=g.fuse(p,"main","aux","",true)
	var confirmed=Star.saved(p.pets.main);var first=confirmed.score;var first_stars=Star.effective(p.pets.main)
	ck(actual.ok and Star.mode_enabled(p) and first==selected.local_star.after.score and first_stars==selected.local_star.after.stars and p.pets.main.total_stars==0 and not p.pets.has("aux") and p.pets.has("aux2"),"first opt-in only attached to positive successful named fusion")
	ck(g.fusion_preview(p,"main",[]).slots==2 and g.fusion_preview(p,"main",[]).total_stars==first_stars,"only following qualification gets two slots")
	var repeat=p.duplicate(true);ck(not g.fuse(p,"main","aux","",true).ok and p==repeat,"consumed donor cannot repeat")
	var json=JSON.parse_string(JSON.stringify(p))
	ck(Star.saved(json.pets.main).score==first and Star.mode_enabled(json) and Star.effective(json.pets.main)==first_stars,"save JSON numeric reload stable")
	p=json
	# No effects from level, battle attributes, inner core, lucky or repeated practice.
	var irrelevant=p.pets.main.duplicate(true);irrelevant.level=99;irrelevant.attrs.hp=456789;irrelevant.birth6.current.luck=100;irrelevant.fusion_practice=100000;irrelevant.inner_core_score=5000;irrelevant.bloodline=9999
	ck(Star.effective(irrelevant)==first_stars,"battle stats, level, lucky, blood, core, count not score inputs")
	var off=g.fuse(p,"main","aux2","",false)
	ck(off.ok and not Star.mode_enabled(p) and Star.saved(p.pets.main).score==first and Star.effective(p.pets.main)==first_stars,"explicit off on legitimate gain stops updates without retracting stars")
	p.pets.aux3=pet(g,"aux3",1.)
	var re=g.fusion_preview(p,"main","aux3","",true)
	ck(re.ok and re.local_star.write and re.local_star.after.stars>=30 and re.local_star.delta>0,"after off another genuine positive can resume; no toggle-only mint")
	var on=g.fuse(p,"main","aux3","",true)
	var high=Star.saved(p.pets.main);ck(on.ok and Star.mode_enabled(p) and high.score>first and high.stars>=30 and g.fusion_preview(p,"main",[]).slots==4,"four-slot threshold only after real further gain")
	fact={"first":confirmed,"high":high,"range":g.initials.rows["200110"].bounds}
	var none=fresh(g,.8);none.pets.aux=pet(g,"same",.8);var pre=none.duplicate(true)
	var no_gain=g.fusion_preview(none,"main","aux","",true)
	ck(no_gain.ok and no_gain.total==0 and not no_gain.local_star.write and none==pre,"no-delta preview does not first award score")
	ck(g.fuse(none,"main","aux","",true).ok and not none.has(Star.MODE_KEY) and not none.pets.main.has(Star.RECORD),"practice-only confirmation cannot turn on or produce first score")
	var veteran=fresh(g,.7,40);var vr=g.fuse(veteran,"main","aux","",true)
	ck(vr.ok and veteran.pets.main.total_stars==40 and Star.saved(veteran.pets.main).stars<40 and Star.effective(veteran.pets.main)==40,"older manually recorded stars never overwritten or added to")
	# Existing record is frozen if a different policy loads. Still valid for gates.
	star.configure(normal,{"power":1})
	var freeze=g.fusion_preview(veteran,"main","aux2","",true)
	ck(freeze.ok and not freeze.local_star.write and freeze.local_star.message.contains("冻结") and Star.effective(veteran.pets.main)==40,"changed policy doesn't silently rebase prior record")
	ck(g.fuse(veteran,"main","aux2","",true).ok and Star.saved(veteran.pets.main).score==vr.local_star.after.score,"unrelated legitimate fusion after policy change retains exact old snapshot")
	star.configure(normal,{})
	var invalid=p.pets.main.duplicate(true);invalid[Star.RECORD].score=999999
	ck(Star.saved(invalid).is_empty() and Star.effective(invalid)==invalid.total_stars,"tampered sum fails closed")
	invalid=p.pets.main.duplicate(true);invalid[Star.RECORD].erase("uid");invalid[Star.RECORD].question=true
	ck(Star.saved(invalid).is_empty(),"missing snapshot key fails closed")
	invalid=p.pets.main.duplicate(true);invalid.birth6.row_sha256="0".repeat(64)
	ck(Star.saved(invalid).is_empty(),"source identity mismatch invalidates active record rather than re-evaluates")
	invalid=p.pets.main.duplicate(true);invalid.birth6.source.used_bounds.hp[1]-=1
	ck(Star.saved(invalid).is_empty(),"changed used range cannot become a new score")
	var identity=p.pets.main.duplicate(true);identity.total_stars=10
	ck(Star.effective(identity)==high.stars,"ordinary base and confirmed local score use max not sum")
	# A same-species identical five-vector has identical abstract quality even if born different.
	var a=pet(g,"good",.9);var d=pet(g,"bad",.2)
	d.birth6.current=a.birth6.current.duplicate(true)
	var sa=star.offer({},a,g.initials.inspect(a),{},false);var sd=star.offer({},d,g.initials.inspect(d),{},false)
	ck(sa.current.score==sd.current.score and d.birth6.born!=a.birth6.born,"same species same current initial vector => same assessment")
	# A deliberately manufactured native-pet fixture proves only that the existing exact
	# ordinary-star consumer reads the local threshold; the sample lacks natural native donors.
	var db=b.load_native_traits(source)
	var native={"type_id":"201600","avatar":"monster_533","name":"飞天","origin":"local_native_starter","total_stars":0,"deployed":true}
	var made=g.initials.assign_new(native,"synthetic-native-gate")
	if db.ok and made:
		var will={}
		for k in g.initials.Keys:
			var rb=g.initials.rows[native.type_id].bounds[k]
			native.birth6.born[k]=int(rb[0])+floori((int(rb[1])-int(rb[0]))*.4);native.birth6.current[k]=native.birth6.born[k]
			will[k]=int(rb[0])+floori((int(rb[1])-int(rb[0]))*.7)
		var q=star.offer({},native,g.initials.inspect(native),will,true)
		var before_unit={"auto_template":"local_starter","spd":100,"hp":100,"max_hp":100}
		b.native_traits.apply_start(before_unit,native)
		if q.get("write",false):native.birth6.current=will.duplicate(true);native[Star.RECORD]=q.snapshot
		var after_unit={"auto_template":"local_starter","spd":100,"hp":100,"max_hp":100}
		b.native_traits.apply_start(after_unit,native)
		ck(q.get("write",false) and Star.effective(native)>=10 and Star.effective(native)<15 and native.total_stars==0 and before_unit.spd==100 and after_unit.spd==101 and after_unit.native_spd_percent==1,"source-verified native trait gate accepts synthetic opt-in 10+ but does not invent natural donor")
	else:ck(false,"source native fixture ready")
	print("LOCAL_STAR_POLICY "+JSON.stringify({"checks":checks,"failures":failed,"sample":fact}))
	quit(0 if failed.is_empty() else 1)
