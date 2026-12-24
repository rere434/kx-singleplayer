extends RefCounted
## Native application chance is outside. One combined subsequent resistance
## check only; original school passive, true native core and medicines never
## create separate RNG rolls. No school field on unknown objects/reserve bodies.
const DRAUGHT="res://game/sleep_draughts.gd"
const Lessons=preload("res://game/school_counter_passives.gd")
const Role=preload("res://game/role_creation.gd")
static func native_pct(u:Dictionary,group:String)->int:
	var field={"sleep":"core_sleep_resist","stone":"core_stone_resist","confusion":"core_confusion_resist"}.get(group,"")
	var raw=u.get(field,0)
	if typeof(raw) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(raw)) or raw!=floor(raw) or raw<0 or raw>100:return 0
	return int(raw)
static func school_pct(u:Dictionary)->int:
	if u.get("id")!="hero1" or u.get("source_appearance") not in Role.AVATARS or u.get("source_type")=="yuan" or int(u.get("hp",0))<=0:return 0
	var n=u.get("school_bad_resist_rank",0)
	if not Role._exact_int(n,1,12):return 0
	var p=Lessons.FACT[Lessons.GUARD].percent[int(n)-1]
	return p if u.get("school_bad_resist_pct")==p else 0
static func available(group:String)->bool:
	if not ResourceLoader.exists(DRAUGHT):return false
	var helper=load(DRAUGHT)
	if helper==null:return false
	var name="resists_sleep" if group=="sleep" else "resists_poison" if group=="poison" else "resists_school"
	return helper.get_script_method_list().any(func(x):return x.name==name)
static func office_pct(u:Dictionary)->int:
	if u.get("id")!="hero1" or u.get("side")!="ally" or u.get("source_type")=="yuan" or u.get("source_appearance") not in Role.AVATARS or int(u.get("hp",0))<=0:return 0
	var bonus=u.get("local_pet_office",{})
	if not bonus is Dictionary or not bonus.get("parts",[]) is Array:return 0
	var pct=bonus.get("resist_pct",0)
	if not Role._exact_int(pct,1,100):return 0
	for part in bonus.get("parts",[]):
		if part is Dictionary and part.get("role")=="102" and part.get("resist_pct")==pct:return int(pct)
	return 0
static func combined_owner_pct(u:Dictionary)->int:return clampi(school_pct(u)+office_pct(u),0,100)
static func school_mark(evt:Dictionary,pct:int,native:int,total:int,officer:int=0)->void:
	if officer<=0:
		evt.reason="金刚护体与其他抗性" if total>pct else "金刚护体抵抗"
	else:
		evt.reason=("金刚护体、辟邪将军" if pct>0 else "辟邪将军")+("与其他抗性" if total>pct+officer else "抵抗")
		evt.office_resist_pct=officer;evt.office_role="102"
	if pct>0:evt.school_resist_pct=pct;evt.school_resist_skill=Lessons.GUARD
	else:evt.erase("school_resist_pct");evt.erase("school_resist_skill")
	evt.combined_resist_pct=total
	if native>0:evt.core_resist_pct=native
	else:evt.erase("core_resist_pct")
static func resists(sim,e:Array,u:Dictionary,v:Dictionary,spell:String,group:String)->bool:
	if group not in ["sleep","stone","confusion"]:return false
	var native=native_pct(v,group);var school=school_pct(v);var officer=office_pct(v);var pct=clampi(native+school+officer,0,100)
	if available(group):
		var helper=load(DRAUGHT)
		var stopped=helper.resists_sleep(sim,e,u,v,spell,pct) if group=="sleep" else helper.resists_school(sim,e,u,v,spell,group,pct)
		if stopped and school+officer>0:school_mark(e[-1],school,native,clampi(pct+int(e[-1].get(group+"_draught_pct",0)),0,100),officer)
		return stopped
	if pct<=0:return false
	var r=sim.rng.randf()
	if pct<100 and r>=pct*.01:return false
	sim._ev(e,"resist",u.id,v.id,spell,0)
	e[-1].reason="内丹抗昏睡" if group=="sleep" else "内丹抵抗"
	if group!="sleep":e[-1].core_resist_pct=native
	if school+officer>0:school_mark(e[-1],school,native,pct,officer)
	return true
static func school_negative(sim,e:Array,u:Dictionary,v:Dictionary,spell:String)->bool:
	var school=school_pct(v);var officer=office_pct(v);var pct=clampi(school+officer,0,100)
	if pct<=0 or u.get("side")==v.get("side"):return false
	if sim.rng.randf()>=pct*.01:return false
	sim._ev(e,"resist",u.id,v.id,spell,0)
	school_mark(e[-1],school,0,pct,officer)
	return true
static func resists_poison(sim,e:Array,u:Dictionary,v:Dictionary,spell:String)->bool:
	if spell not in ["300042","300043","6101362"]:return false
	var school=school_pct(v);var officer=office_pct(v);var combined=clampi(school+officer,0,100);var extra=0
	if available("poison"):
		var helper=load(DRAUGHT)
		if combined<=0:return helper.resists_poison(sim,e,u,v,spell)
		for method in helper.get_script_method_list():
			if method.name=="resists_poison" and method.args.size()>=5:
				var stopped=helper.resists_poison(sim,e,u,v,spell,combined)
				if stopped:school_mark(e[-1],school,0,int(e[-1].get("poison_resist_pct",combined)),officer)
				return stopped
		if helper.get_script_method_list().any(func(x):return x.name=="bonus_pct" and x.args.size()>=3):extra=helper.bonus_pct(v,sim.round_no,"poison")
	var total=clampi(combined+extra,0,100)
	if total<=0 or sim.rng.randf()>=total*.01:return false
	sim._ev(e,"resist",u.id,v.id,spell,0)
	if extra>0:e[-1].poison_draught_pct=extra
	e[-1].poison_resist_pct=total
	school_mark(e[-1],school,0,total,officer)
	return true
