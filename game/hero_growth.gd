extends RefCounted
## Named births follow their verified school; legacy examples keep optional training templates.
const Codec=preload("res://runtime/content_db.gd")
const Achievement=preload("res://game/person_achievements.gd")
const Birth=preload("res://game/role_creation.gd")
const CFG="res://rules/hero_training_policy.json"
const FIELDS=["hp","mp","atk","def","spd"]
const KEY="hero_training"
const Draught=preload("res://game/attribute_draught_facts.gd")
const Practice=preload("res://game/active_practice_record.gd")
var rules:Dictionary={}
var schools:Array=[]
var group:Dictionary={}
var manual_plans:Dictionary={} # Not in the v1 save fingerprint: adding a UI preset cannot invalidate existing investments.
var total:Dictionary={}
var signature:=""
var legacy_185_signature:="" # Exact old rule + verified source prefix only; never a wildcard.
var error:=""
var base_level:=13
var source:=""
func fail(why:String)->Dictionary:return {"ok":false,"message":why}
func _uint(x,max_:int=1000000)->bool:return (x is float or x is int) and is_finite(float(x)) and x>=0 and x<=max_ and floor(float(x))==x
func _vec(x,cap:int=10000)->bool:
	if not (x is Array) or x.size()!=5:return false
	for n in x:
		if not _uint(n,cap):return false
	return true
func _arr(x)->Array:
	var out:Array=[]
	for n in x:out.append(int(n))
	return out
func _sum(x:Array)->int:
	var amt=0
	for n in x:amt+=int(n)
	return amt
func _ini(s:String)->Dictionary:
	var out={};var key=""
	for raw in s.split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			key=line.substr(1,line.length()-2)
			if out.has(key):return {}
			out[key]={}
		elif not key.is_empty() and line.contains("="):
			var ix=line.find("=");var field=line.substr(0,ix).strip_edges()
			if out[key].has(field):return {}
			out[key][field]=line.substr(ix+1).strip_edges()
	return out
func _text(db,filename:String,max_len:int)->String:
	var path=db._safe_file(["ini",filename])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if f==null or f.get_length()>max_len:return ""
	var b=f.get_buffer(f.get_length());if b.find(0)>=0:return ""
	return db._decode(b,db._utf8_probe(b))
func _bad_config(msg:String)->Dictionary:error=msg;manual_plans={};group={};schools=[];total={};signature="";legacy_185_signature="";return fail(msg)
func prepare(path:String,start_level:=13)->Dictionary:
	source=path;manual_plans={};group={};schools=[];total={};signature="";legacy_185_signature="";error="";base_level=start_level
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary:return _bad_config("单机配点参数表无法读取。")
	var override_path="user://hero_training.local.json"
	if FileAccess.file_exists(override_path):
		var ov=JSON.parse_string(FileAccess.get_file_as_string(override_path))
		if not ov is Dictionary:return _bad_config("本机配点覆盖文件必须是JSON对象。")
		for k in ov:
			if k not in ["fixed_weights","fixed_points_per_level","growth_variant","growth_divisor","free_resets_per_day","highest_verified_level"]:return _bad_config("未知配点覆盖项："+str(k))
			c[k]=ov[k]
	if c.get("schema")!="kx.hero-points-policy/1" or not _uint(c.get("highest_verified_level"),250) or c.highest_verified_level<13 or not _uint(c.get("fixed_points_per_level"),25) or not _uint(c.get("growth_variant"),1) or not _uint(c.get("growth_divisor"),100000) or c.growth_divisor==0 or not _vec(c.get("fixed_weights"),100) or _sum(c.fixed_weights)==0 or not _uint(c.get("free_resets_per_day"),1) or not c.get("free_point_types") is Array or c.free_point_types.size()!=2:return _bad_config("配点参数类型/范围不正确，未启用。")
	c.free_point_types=_arr(c.free_point_types)
	rules=c
	var db=Codec.new();db.root_path=path
	var codepage=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not codepage is String or codepage.length()!=23940:return _bad_config("GBK码页缺失；不能核对门派及方案原名。")
	db._cp=codepage
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):return _bad_config("没有可读的本机素材根目录。")
	var simps=_ini(_text(db,"UserManualPointConfigScenario.ini",131072));var sets=_ini(_text(db,"ManualPointConfigType.ini",262144))
	var bounds=_text(db,"FreePointAddType.ini",1048576);var grow=_text(db,"UserAttributeType.ini",2097152)
	if simps.is_empty() or sets.is_empty() or bounds.is_empty() or grow.is_empty():return _bad_config("缺少或不能读取人物配点的四份源表。")
	var bucket:Dictionary={};var coeff:Dictionary={};var invalid:Dictionary={}
	for line in bounds.split("\n",false):
		var a=line.strip_edges().split(" ",false);if a.size()!=3 or not a[0].is_valid_int() or not a[1].is_valid_int() or not a[2].is_valid_int():continue
		var t=int(a[0]);var level=int(a[1]);var num=int(a[2])
		if t not in c.free_point_types or level<1 or level>int(c.highest_verified_level):continue
		var code="%d:%d"%[t,level];if bucket.has(code) or num<0 or num>10000:return _bad_config("属性点累计曲线重名或超界。")
		bucket[code]=num
	for lev in range(1,int(c.highest_verified_level)+1):
		var one=bucket.get("%d:%d"%[int(c.free_point_types[0]),lev],-1);var two=bucket.get("%d:%d"%[int(c.free_point_types[1]),lev],-2)
		if one!=two or (lev>1 and (one<total[lev-1] or one-total[lev-1]>20)):return _bad_config("两份人物累计点键在等级%d不一致，不猜公式。"%lev)
		total[lev]=one
	for ln in grow.split("\n",false):
		var a=ln.strip_edges().split(" ",false);if a.size()<10 or a[9]!=str(int(c.growth_variant)) or not a[0].is_valid_int() or not a[1].is_valid_int():continue
		var lev=int(a[0]);var typ=int(a[1]);var id=int(typ/10);if typ%10!=1 or id not in range(1,7) or lev<1 or lev>int(c.highest_verified_level):continue
		var v=[];for i in range(2,7):
			if not a[i].is_valid_int() or int(a[i])<=0 or int(a[i])>100000:invalid[id]=true;break
			v.append(int(a[i]))
		if not coeff.has(id):coeff[id]={}
		if coeff[id].has(lev):invalid[id]=true
		coeff[id][lev]=v
	for id in range(1,7):
		var sc:Dictionary=simps.get(str(id),{});var preset=sets.get("ConfigIndex"+str(sc.get("SuggestConfig","")),{})
		var digits=str(preset.get("ManualConfig",""));var feature=str(sc.get("Features",""));var name=feature.split("，")[0].strip_edges()
		if invalid.has(id) or not coeff.has(id) or coeff[id].size()!=total.size() or name.is_empty() or name.length()>8 or not digits.is_valid_int() or digits.length()>10:continue
		digits=digits.lpad(10,"0");var weights:Array=[]
		for k in 5:weights.append(int(digits.substr(k*2,2)))
		if _sum(weights)<1 or preset.get("Name","").is_empty():continue
		group[id]={"rates":coeff[id],"id":id,"name":name,"scheme_name":str(preset.Name).strip_edges(),"weights":weights}
		manual_plans[id]=_plans(sc,sets)
		schools.append({"id":id,"name":name,"scheme_name":group[id].scheme_name,"weights":weights.duplicate()})
	if group.is_empty():return _bad_config("未核实任何门派的完整配点模式。")
	# Expanding the supported range must not silently drop a previously valid school.
	if int(rules.highest_verified_level)==250 and group.size()!=6:return _bad_config("1—250级配点源缺少某门派的完整唯一成长行；恢复完整原表或明确使用原185级上限。")
	signature=JSON.stringify([rules,total,group]).sha256_text()
	legacy_185_signature=_legacy_prefix_signature()
	return {"ok":true,"count":group.size(),"levels":total.size()}
func _legacy_prefix_signature()->String:
	# Only the specific extension 185 -> 250 is migratable. Preserve every other
	# policy term, every old coefficient and school/recommendation in the old hash.
	# JSON parsed historical rules use a float for the cap; reconstruct that value.
	if int(rules.highest_verified_level)!=250 or group.size()!=6 or total.size()!=250:return ""
	var old_rules=rules.duplicate(true);old_rules.highest_verified_level=185.0
	var old_total={};var old_group=group.duplicate(true)
	for lev in range(1,186):
		if not total.has(lev):return ""
		old_total[lev]=total[lev]
	for school in old_group:
		var rates={}
		for lev in range(1,186):
			if not group[school].rates.has(lev):return ""
			rates[lev]=group[school].rates[lev].duplicate(true)
		old_group[school].rates=rates
	return JSON.stringify([old_rules,old_total,old_group]).sha256_text()
func _plans(sc:Dictionary,sets:Dictionary)->Array:
	var picks=[str(sc.get("SuggestConfig",""))];var options=str(sc.get("ConfigTypes","")).split(",",true)
	if options.size()>8:return []
	picks.append_array(Array(options));var out=[];var seen={}
	for pick in picks:
		var key=str(pick).strip_edges()
		if not key.is_valid_int() or str(int(key))!=key or int(key)<101 or int(key)>125 or seen.has(key):return []
		seen[key]=true
		var row:Dictionary=sets.get("ConfigIndex"+key,{})
		var raw=str(row.get("ManualConfig",""));var label=str(row.get("Name","")).strip_edges()
		if not raw.is_valid_int() or raw.begins_with("-") or raw.begins_with("+") or raw.length()>10 or label.is_empty() or label.length()>12:return []
		var digits=raw.lpad(10,"0");var w=[]
		for k in 5:w.append(int(digits.substr(k*2,2)))
		var sumw=_sum(w)
		# Single-stat rows encode 10 units, mixed rows 70:30. These are weights, not literal percentages.
		if not (sumw==100 or (sumw==10 and w.count(0)==4)):return []
		out.append({"id":int(key),"name":label,"weights":w,"recommended":out.is_empty()})
	return out
func plans_for(school:int)->Array:return manual_plans.get(school,[]).duplicate(true)
func at_birth(p:Dictionary)->void:
	# Only called for a newly constructed save. Never silently migrates a pre-existing one.
	if p.has(KEY) or signature.is_empty():return
	var role=Birth.get_role(p)
	if role.is_empty() or not group.has(int(role.school_id)) or not _uint(p.get("level")) or p.level<1 or p.level>int(rules.highest_verified_level):return
	p[KEY]=_blank(int(p.level),int(role.school_id),"auto")
func _day()->String:return str(Time.get_date_string_from_system(false))
func _split(n:int,weights:Array)->Array:
	var out=[0,0,0,0,0];var drift=[0,0,0,0,0];var sumw=_sum(weights)
	if n<=0 or sumw<=0:return out
	for j in 5:out[j]=int(n/sumw)*int(weights[j])
	for _step in n%sumw:
		var winner=0
		for j in 5:
			drift[j]+=int(weights[j])
			if drift[j]>drift[winner]:winner=j
		drift[winner]-=sumw;out[winner]+=1
	return out
func _blank(anchor:int,school:int,mode:String)->Dictionary:return {"v":1,"anchor":anchor,"settled":anchor,"school":school,"mode":mode,"alloc":[0,0,0,0,0],"reserve":0,"achievement_points":0,"reset_day":"","reset_count":0,"src":signature}
func _read(p:Dictionary,optional_school:int=1)->Dictionary:
	if signature.is_empty():return fail(error if error!="" else "须先从本机加载配点资料。")
	var actual_level=p.get("level")
	if not _uint(actual_level) or actual_level<1:return fail("当前人物等级无效。")
	var level=mini(int(actual_level),int(rules.highest_verified_level))
	var raw=p.get(KEY)
	if not p.has(KEY):
		if p.has("created_role"):
			var role=Birth.get_role(p)
			if role.is_empty():return fail("人物身份不完整，不启用错派成长。")
			optional_school=int(role.school_id)
		if not group.has(optional_school):return fail("所选配点模板不存在。")
		return {"ok":true,"s":_blank(mini(int(level),maxi(1,base_level)),optional_school,"auto"),"enabled":false}
	var old_source:bool=raw is Dictionary and not legacy_185_signature.is_empty() and raw.get("src") == legacy_185_signature
	# A legacy record could only have settled through the old 185 cap. Never
	# validate it against the new, larger range before checking the old ledger.
	var checked_level=mini(level,185) if old_source else level
	if not raw is Dictionary or raw.get("v")!=1 or (raw.get("src")!=signature and not old_source) or not _uint(raw.get("school"),6) or not group.has(int(raw.school)) or raw.get("mode") not in ["auto","manual"] or not _uint(raw.get("anchor"),checked_level) or raw.anchor<1 or not _uint(raw.get("settled"),checked_level) or raw.settled<raw.anchor or not _uint(raw.get("reserve"),20000) or not _vec(raw.get("alloc"),20000) or not raw.get("reset_day") is String or not _uint(raw.get("reset_count"),1):return fail("配点档或本机规则与保存时不一致；不改现有投入。")
	var migrating=false
	if old_source:
		var actual_role=Birth.get_role(p)
		if p.has("created_role") and actual_role.is_empty():return fail("旧185级档的正式人物身份无效；旧投入不改。")
		# Old anonymous examples and intentionally retained historic templates remain
		# usable at the exact old cap. They do not acquire a new school or new ranks.
		migrating=not actual_role.is_empty() and int(actual_role.school_id)==int(raw.school)
	var s=raw.duplicate(true);s.school=int(s.school);s.anchor=int(s.anchor);s.settled=int(s.settled);s.reserve=int(s.reserve);s.alloc=_arr(s.alloc)
	var prior=s.get("achievement_points",0);var verified=Achievement.points(p)
	if not _uint(prior,20000) or verified<0 or int(prior)>verified:return fail("成就自由点收据不完整；原投入保留。")
	s.achievement_points=int(prior)
	var taken=Draught.read(s,Draught.owner(p),"hero")
	if not taken.ok:return taken
	var practice_prior=s.get("practice_points",0);var practice_verified=Practice.free_total(p)
	if not _uint(practice_prior,9) or practice_verified<0 or int(practice_prior)>practice_verified:return fail("真实主动历练自由点收据异常；保留原投入。")
	if s.has("practice_points") or int(practice_prior)>0:s.practice_points=int(practice_prior)
	if _sum(s.alloc)+s.reserve!=total[s.settled]-total[s.anchor]+int(prior)+taken.used.size()+int(practice_prior):return fail("总点数与等级、成就、永久丹及已真历练自由点收据不一致；原档保留。")
	# Only a normal later confirmed allocation/mode/reset/consumable transaction
	# persists this candidate. Status and battle projection never write or reset it.
	if migrating:s.src=signature
	return {"ok":true,"s":s,"enabled":true,"migration_from_185":migrating,"legacy_preserved_185":old_source and not migrating}
func _record_cap(s:Dictionary)->int:
	return 185 if not legacy_185_signature.is_empty() and s.get("src")==legacy_185_signature else int(rules.highest_verified_level)
func _project(s:Dictionary,level:int,achievement_points:int=0,practice_points:int=0)->void:
	level=mini(level,_record_cap(s))
	var more=achievement_points-int(s.get("achievement_points",0))
	var newly_practiced=practice_points-int(s.get("practice_points",0))
	if level<=s.settled and more<=0 and newly_practiced<=0:return
	var earned=int(total[level])-int(total[s.settled])+maxi(0,more)+maxi(0,newly_practiced);s.settled=level;s.achievement_points=achievement_points
	if practice_points>0 or s.has("practice_points"):s.practice_points=practice_points
	if s.mode=="manual":s.reserve+=earned
	else:
		var spent=_sum(s.alloc);var upto=_split(spent+earned,group[s.school].weights);var prior=_split(spent,group[s.school].weights);var added=[]
		for j in 5:added.append(upto[j]-prior[j])
		for j in 5:s.alloc[j]+=added[j]
func _view(s:Dictionary,enabled:bool,actual_level:int)->Dictionary:
	var level=mini(actual_level,_record_cap(s))
	var fixed=_split((level-int(s.anchor))*int(rules.fixed_points_per_level),rules.fixed_weights)
	var coeff=group[s.school].rates[level];var bonus=[]
	for j in 5:bonus.append(int((int(s.alloc[j])+fixed[j])*int(coeff[j])/int(rules.growth_divisor)))
	return {"ok":true,"enabled":enabled,"level":actual_level,"verified_through":level,"anchor":s.anchor,"school":s.school,"mode":s.mode,"reserve":s.reserve,"earned":total[level]-total[s.anchor]+int(s.get("achievement_points",0))+s.get(Draught.KEY,{}).get("used",[]).size()+int(s.get("practice_points",0)),"practice_points":int(s.get("practice_points",0)),"achievement_points":int(s.get("achievement_points",0)),"draught_points":s.get(Draught.KEY,{}).get("used",[]).size(),"alloc":s.alloc.duplicate(),"fixed":fixed,"bonus":bonus,"schools":schools.duplicate(true),"reset_today":s.reset_day==_day() and int(s.reset_count)>0,"message":("超过已核实的%d级，只保留已核实等级的成长，不耽误战斗。"%level) if actual_level>level else "只改变第一主角的基础面板，不更换门派、职业技能或宠物。"}
func status(p:Dictionary,optional_school:int=1)->Dictionary:
	var r=_read(p,optional_school);if not r.ok:return r
	var s=r.s;var achieved=Achievement.points(p)
	if achieved<0:return fail("成就点收据无效。")
	var practiced=Practice.free_total(p)
	if practiced<0:return fail("真实历练自由点收据无效。")
	_project(s,int(p.level),achieved,practiced);var v=_view(s,r.enabled,int(p.level))
	var role=Birth.get_role(p);v.school_locked=not role.is_empty()
	v.legacy_template=v.school_locked and int(role.school_id)!=int(s.school)
	if r.get("migration_from_185",false):
		v.migration_from_185=true
		v.message+=" 已核对旧185级源签名和原投入；只按当前实际等级补齐源表可得成长，确认合法配点操作时才更新存档签名。"
	elif r.get("legacy_preserved_185",false):
		v.legacy_preserved_185=true
		v.message+=" 已保留旧185级示例或历史非本门派模板，未授186级以上成长，签名不迁移。"
	return v
func preview(p:Dictionary,op:String,details:Dictionary={})->Dictionary:
	var role=Birth.get_role(p);var option=details.get("school",role.get("school_id",1));if not _uint(option,6):return fail("无效门派模板。")
	var r=_read(p,int(option));if not r.ok:return r
	var s:Dictionary=r.s;var level=int(p.level);var mode=details.get("mode","manual");var achieved=Achievement.points(p)
	if achieved<0:return fail("成就点收据无效。")
	var practiced=Practice.free_total(p)
	if practiced<0:return fail("真实历练自由点收据无效。")
	if op=="enable":
		if (not role.is_empty() and int(option)!=int(role.school_id)) or r.enabled or not group.has(int(option)) or mode not in ["auto","manual"]:return fail("当前不可重新启用配点。")
		s.mode=mode;_project(s,level,achieved,practiced)
	else:
		if not r.enabled:return fail("先为第一主角选择配点模板。")
		_project(s,level,achieved,practiced)
		match op:
			"mode":
				if mode not in ["auto","manual"] or mode==s.mode:return fail("配点模式没有变化。")
				if mode=="auto":
					var a=_split(s.reserve,group[s.school].weights);s.reserve=0
					for j in 5:s.alloc[j]+=a[j]
				s.mode=mode
			"assign":
				var a=details.get("points");if s.mode!="manual" or not _vec(a) or _sum(a)==0 or _sum(a)>s.reserve:return fail("未确认的点数超出可用范围。")
				s.reserve-=_sum(a);for j in 5:s.alloc[j]+=int(a[j])
			"preset":
				var pid=details.get("scheme")
				if s.mode!="manual" or s.reserve<=0 or not _uint(pid,125):return fail("需要手动模式和未分配的自由点。")
				var selected:Dictionary={}
				for v in manual_plans.get(int(s.school),[]):
					if int(pid)==int(v.id):selected=v;break
				if selected.is_empty():return fail("此方案不在本门派的人物原表中。")
				var a=_split(s.reserve,selected.weights);s.reserve=0
				for j in 5:s.alloc[j]+=int(a[j])
			"reset":
				if int(rules.free_resets_per_day)<1 or (s.reset_day==_day() and int(s.reset_count)>=int(rules.free_resets_per_day)):return fail("今天免费的重配已经使用；单机不提供付费重配。")
				if _sum(s.alloc)==0:return fail("没有已投入的自由点。")
				s.reserve+=_sum(s.alloc);s.alloc=[0,0,0,0,0];s.mode="manual";s.reset_day=_day();s.reset_count=1
			_:return fail("未知配点操作。")
	var candidate=p.duplicate(true);candidate[KEY]=s
	return {"ok":true,"message":("本次只分配剩余自由点，已投入和固定点不变。" if op=="preset" else "确认后更新第一主角配点。"),"next_profile":candidate,"view":_view(s,true,level)}
# A consumable grants exactly one genuine free point. No ordinary level,
# achievement or previously allocated point changes; keep the selected mode.
func permanent_draught(p:Dictionary,id:String)->Dictionary:
	var r=_read(p)
	if not r.ok:return r
	if not r.enabled or Draught.owner(p).is_empty():return fail("先启用正式人物的原配点模板。")
	var achieved=Achievement.points(p)
	if achieved<0:return fail("成就点收据无效。")
	var practiced=Practice.free_total(p)
	if practiced<0:return fail("真实历练自由点收据无效。")
	var s=r.s;_project(s,int(p.level),achieved,practiced)
	var granted=Draught.grant(s,Draught.owner(p),"hero",id)
	if not granted.ok:return granted
	var next=granted.record;next.reserve+=1
	var candidate=p.duplicate(true);candidate[KEY]=next
	return {"ok":true,"profile":candidate,"reserve":int(next.reserve)}
func bonus(p:Dictionary)->Array:
	if not p.has(KEY):return [0,0,0,0,0]
	var r=status(p)
	return r.bonus if r.ok else [0,0,0,0,0]
