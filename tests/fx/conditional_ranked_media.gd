extends SceneTree
## Exact native recipe and controlled proof cases; not earned gameplay.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"400304":"苍宇流星","400306":"断念佛光"}
const LOOKS={"hero1":"player_0003","enemy1":"monster_400","enemy2":"monster_480","hero2":"player_0001"}
const SNAP={"units":[{"id":"hero1","side":"ally","hp":100,"source_appearance":"player_0003"},{"id":"hero2","side":"ally","hp":100,"source_appearance":"player_0001"},{"id":"enemy1","side":"enemy","hp":120,"source_appearance":"monster_400"},{"id":"enemy2","side":"enemy","hp":130,"source_appearance":"monster_480"}]}
var checks=0
var errors=[]
var fx
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("CONDITIONAL_RANK_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_dst:String)->Vector2:return Vector2(100,100)
func cast(id:String,g:int,r:Dictionary)->Dictionary:
	return {"kind":"cast","skill":id,"rank":g,"actor":"hero1","target":"enemy2","target_count":1,"source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"target_body":LOOKS.enemy2,"source_route":r}
func result(c:Dictionary,bonus:bool)->Dictionary:
	return {"kind":"damage","skill":c.skill,"rank":c.rank,"actor":c.actor,"target":c.target,"source_id":c.source_id,"source_body":c.source_body,"source_appearance":c.source_appearance,"target_body":c.target_body,"condition":Plan.CONDITIONAL[c.skill],"condition_met":bonus,"base_pct":110,"effective_damage_pct":125 if bonus else 110,"bonus_pct":15 if bonus else 0,"amount":124}
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var src=str(a[0]);var n=Native.routes_from_source(src,IDS)
	fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,IDS)
	ck(n.size()==25 and n.has("400304:81") and n.keys().filter(func(k):return int(str(k).get_slice(":",1)) in range(1,13)).size()==24,"24 ordinary and one raw nonordinary row")
	for id in IDS:
		for g in range(1,13):
			var key=id+":"+str(g);var r=fx.describe(id,g)
			var grade=mini(5,ceili(float(g)/2.));var tail="" if grade==1 else "_"+str(grade)
			var stone=id=="400304";var names=["magic_304"+tail,"beat_304"+tail] if stone else ["magic_400306_beat"+tail]
			var sound="sound/skill-mz-cylx.wav" if stone else "sound/skill-mz-dnfg.wav";var t=4. if stone else 2.5;var motion=604 if stone else 606
			ck(r==n.get(key) and r.groups.map(func(q):return q.name)==names and r.sounds=={"attack":sound} and int(r.actions.uAtkAction)==motion and float(r.actions.uAtkDelay)*.001==t and int(r.actions.uHitAction)==320 and int(r.actions.uHitCount)==1 and int(r.actions.uHitInterval)==(800 if stone else 0),"exact original group action and timing "+key)
			ck(Plan.requires_exact_grade(id) and Plan.control_status_ref(src,id,g).is_empty() and Plan.periodic_tick_ref(src,id,g).is_empty(),"no fictional lasting or periodic reference "+key)
			ck(r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs(id,g)==[sound],"actual sample own missing art/audio only "+key)
			var c=cast(id,g,r)
			for bonus in [false,true]:
				var d=result(c,bonus)
				for field in ["condition","condition_met","base_pct","bonus_pct","effective_damage_pct"]:c[field]=d[field]
				var p=Plan.plan([c,d],0,r.actions,point,point,LOOKS,SNAP)
				ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==["enemy2"] and p.effect_time=={1:t} and Plan.conditional_label(d).contains("增伤")==bonus,"one actual selected result; truthful conditional label "+key)
				var bad=d.duplicate(true);bad.condition_met=not bonus
				ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"condition false proof rejected "+key)
				bad=d.duplicate(true);bad.effective_damage_pct+=1
				ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"mismatched arithmetic rejected "+key)
			var d=result(c,true)
			for field in ["condition","condition_met","base_pct","bonus_pct","effective_damage_pct"]:c[field]=d[field]
			var mult=d.duplicate(true);var cm=c.duplicate(true);mult.effective_damage_pct=126.5;cm.effective_damage_pct=126.5
			ck(Plan.plan([cm,mult],0,r.actions,point,point,LOOKS,SNAP).effect_time=={1:t},"explicit tunable multiplication receipt also valid "+key)
			var bad=d.duplicate(true);bad.rank=2 if g==1 else 1
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"foreign rank cannot hit "+key)
			bad=d.duplicate(true);bad.target_body="monster_other"
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"foreign receiver body cannot hit "+key)
			bad=d.duplicate(true);bad.source_id="hero2"
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"foreign caster cannot hit "+key)
			bad=c.duplicate(true);bad.target="hero2";bad.target_body=LOOKS.hero2
			ck(Plan.plan([bad,d],0,r.actions,point,point,LOOKS,SNAP).is_empty(),"friendly target cannot cast "+key)
			bad=c.duplicate(true);bad.erase("source_body")
			if g>1:ck(Plan.plan([bad,d],0,r.actions,point,point,LOOKS,SNAP).is_empty(),"missing exact source identity "+key)
			var miss=d.duplicate(true);miss.kind="evade"
			ck(Plan.plan([c,miss],0,r.actions,point,point,LOOKS,SNAP).effect_time.is_empty(),"miss no actual fabricated contact "+key)
			var no=Plan.choose_route_grade(id,g,true,func(_id,_grade):return {})
			ck(no.rank==g and no.route.is_empty(),"missing exact grade cannot borrow I "+key)
	ck(Plan.plan([cast("400304",81,fx.describe("400304",81))],0,{},point,point,LOOKS,SNAP).is_empty(),"nonordinary raw 81 not admitted")
	fx.free();print("CONDITIONAL_RANK_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"scope":"24 actual original ordinary recipes; controlled valid and invalid actual-proof shapes, no visual substitutes"}));quit(0 if errors.is_empty() else 1)
