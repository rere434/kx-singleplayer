extends SceneTree
## 24 ordinary source recipes and exact state/receipt test fixtures.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"300005":true,"400020":true}
const LOOKS={"hero1":"player_0001","hero2":"player_0003","enemy1":"monster_400","enemy2":"monster_480","enemy3":"monster_469","enemy4":"monster_101","enemy5":"monster_278"}
var snap={"units":[]}
var checks=0
var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("DISARM_CHARGE_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func identity(who:String,dst:String,g:int)->Dictionary:return {"rank":g,"source_id":who,"source_body":LOOKS[who],"source_appearance":LOOKS[who],"source_pet_key":"","source_pet_uid":"","target_body":LOOKS[dst]}
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var src=str(a[0]);var n=Native.routes_from_source(src,IDS);var status=Plan.graded_status_refs(src)
	var fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,IDS)
	for key in LOOKS:snap.units.append({"id":key,"side":"ally" if key.begins_with("hero") else "enemy","hp":100,"source_appearance":LOOKS[key]})
	ck(n.size()==25 and n.has("400020:89") and not status.has("400020:89"),"24 ordinary source + old extra89 excluded")
	for g in range(1,13):
		var tail="" if g<=2 else "_"+str(mini(5,ceili(float(g)/2.)));var d=fx.describe("300005",g)
		var c=fx.describe("400020",g);var dk="300005:"+str(g);var hk="400020:"+str(g)
		ck(d==n[dk] and d.groups.map(func(x):return x.name)==["conjure-xiuluo"+tail,"magic_300005_screen"+tail,"magic_300005"+tail] and d.sounds.is_empty() and int(d.actions.uAtkAction)==611 and int(d.actions.uAtkDelay)==1000 and int(d.actions.uHitAction)==320 and int(d.actions.uHitCount)==1,"disarm exact original route "+dk)
		ck(c==n[hk] and c.groups.map(func(x):return x.name)==["cardshow01","magic_400020_store"+tail] and c.sounds=={"attack":"sound/skill-mz-tlf.wav"} and int(c.actions.uIntoneAction)==613 and int(c.actions.uIntoneDelay)==0 and int(c.actions.uAtkAction)==613 and int(c.actions.uAtkDelay)==0 and int(c.actions.uHitCount)==1,"self charge exact original route "+hk)
		ck(status.get(dk,{}).get("state",{}).get("name")=="magic505_2" and not status[dk].has("event") and status.get(hk,{}).get("state",{}).get("name")=="magic400020_statuslast" and not status[hk].has("event") and Plan._status_spec("400020",g)[3]=="0","exact independent states and real zero raw duration "+dk)
		ck((d.groups+c.groups).all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs("300005",g).is_empty() and fx.missing_audio_refs("400020",g)==["sound/skill-mz-tlf.wav"],"actual private sample own groups/audio unavailable "+dk)
		var cap=[2,2,2,3,3,4,4,5,5,5,5,5][g-1]
		var picks=["enemy2","enemy1","enemy3","enemy4","enemy5"].slice(0,cap)
		var dc={"kind":"cast","skill":"300005","actor":"hero1","target":picks[0],"target_count":cap,"disarm_targets":picks,"source_route":d};dc.merge(identity("hero1",picks[0],g))
		var ev=[dc]
		for target in picks:
			var e={"kind":"debuff","skill":"300005","actor":"hero1","target":target,"stat":"outgoing_damage","amount":2,"percent":10,"attempt_rank":g,"refreshed":true,"source_status_group":"magic505_2","source_event_group":"NULL"};e.merge(identity("hero1",target,g));ev.append(e)
		var p=Plan.plan(ev,0,d.actions,point,point,LOOKS,snap)
		ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==picks and p.effect_time.size()==cap and p.effect_time.values().all(func(t):return is_equal_approx(float(t),1.0)),"actual fresh selected effects only "+dk)
		var bad=dc.duplicate(true);bad.disarm_targets=["enemy2","enemy2"];bad.target_count=2
		ck(Plan.plan([bad,ev[1]],0,d.actions,point,point,LOOKS,snap).is_empty(),"duplicate list rejected "+dk)
		bad=ev[1].duplicate(true);bad.source_body="foreign"
		ck(Plan.plan([dc,bad],0,d.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong disarm source rejected "+dk)
		bad=ev[1].duplicate(true);bad.rank=1 if g>1 else 2
		ck(Plan.plan([dc,bad],0,d.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong fresh grade rejected "+dk)
		var retained=ev[1].duplicate(true);var prev=2 if g==1 else 1
		retained.merge(identity("hero2","enemy2",prev),true);retained.refreshed=false
		var proof=retained.duplicate(true);proof.merge({"target_seat":"enemy2","status_group":"magic505_2","tick_group":"NULL"},true)
		var prior=snap.duplicate(true);var u=prior.units.filter(func(x):return x.id=="enemy2")[0];u.merge({"huabing":2,"huabing_pct":10,"huabing_proof":proof},true)
		p=Plan.plan([dc,retained],0,d.actions,point,point,LOOKS,prior)
		ck(p.retained_indices==[1] and p.pulses[0].contacts.is_empty() and p.effect_time=={1:1.} and not Plan.lasting_result(retained) and Plan.lasting_states(u)=={"300005":2} and Plan.state_rank(u,"300005")==prev,"real prior disarm retained; no new state or contact "+dk)
		proof.target_body="foreign";ck(Plan.lasting_states(u).is_empty(),"invalid prior target no persistent state "+dk)
		var cc={"kind":"cast","skill":"400020","actor":"hero1","target":"hero1","phase":"charge","source_route":c};cc.merge(identity("hero1","hero1",g))
		var ce={"kind":"charge","phase":"charge","skill":"400020","actor":"hero1","target":"hero1","amount":1,"percent":30,"source_status_group":"magic400020_statuslast","source_event_group":"NULL"};ce.merge(identity("hero1","hero1",g))
		p=Plan.plan([cc,ce],0,c.actions,point,point,LOOKS,snap)
		ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==["hero1"] and p.motions.map(func(x):return x.code)==[613,613] and p.effect_time=={1:0.} and Plan.lasting_result(ce),"self charge real original cue only "+hk)
		var cp=ce.duplicate(true);cp.merge({"ready":2,"status_group":"magic400020_statuslast","tick_group":"NULL","target_seat":"hero1"},true)
		prior=snap.duplicate(true);u=prior.units.filter(func(x):return x.id=="hero1")[0];u.tianlei_charge=cp;prior.round=2
		ck(Plan.lasting_states(u)=={"400020":1} and Plan.state_rank(u,"400020")==g,"zero RAW duration separate actual pending status "+hk)
		var rel={"kind":"cast","skill":"400020","actor":"hero1","target":"enemy2","phase":"release","charge_rank":g};rel.merge(identity("hero1","enemy2",g))
		var hit={"kind":"damage","skill":"400020","actor":"hero1","target":"enemy2","amount":125,"phase":"release","charge_rank":g};hit.merge(identity("hero1","enemy2",g))
		ck(Plan.plan([rel,hit],0,c.actions,point,point,LOOKS,prior).is_empty() and Plan.release_effect_time([rel,hit],0,LOOKS,prior)=={1:.15},"actual release numeric only, no stored charge source replay "+hk)
		rel.source_route=c
		ck(Plan.plan([rel,hit],0,c.actions,point,point,LOOKS,prior).is_empty() and Plan.release_effect_time([rel,hit],0,LOOKS,prior)=={1:.15},"pasted charge route never used for release "+hk)
		var wrong=hit.duplicate(true);wrong.rank=2 if g==1 else 1
		ck(Plan.release_effect_time([rel,wrong],0,LOOKS,prior).is_empty(),"wrong actual spent charge rank rejected "+hk)
		prior.round=3;ck(Plan.release_effect_time([rel,hit],0,LOOKS,prior).is_empty(),"wrong actual release round rejected "+hk);prior.round=2
		u.erase("tianlei_charge")
		ck(Plan.lasting_states(u).is_empty() and Plan.release_effect_time([rel,hit],0,LOOKS,prior).is_empty(),"cancelled charge cannot release or retain original layer "+hk)
		var bad_charge=cc.duplicate(true);bad_charge.target="enemy2";bad_charge.target_body=LOOKS.enemy2
		ck(Plan.plan([bad_charge,ce],0,c.actions,point,point,LOOKS,snap).is_empty(),"invalid enemy charge no original phase "+hk)
	fx.free();print("DISARM_CHARGE_RANK_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"scope":"24 original ordinary recipes, controlled action and state proofs without fake media"}));quit(0 if errors.is_empty() else 1)
