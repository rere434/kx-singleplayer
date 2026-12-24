extends SceneTree
## Controlled actual-format receipts. Original source rows read from
## user source; generated test HP/targets are not real learned gameplay.
const F=preload("res://fx/immortal_sever_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const A=preload("res://app/arena.gd")
var n=0;var errors=[];var routes={};var snap={};var looks={"hero1":"player_0001","enemy1":"monster_400","enemy2":"monster_443"}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_SEVER_RECEIPT_FAIL ",msg)
func _initialize():run.call_deferred()
func fixture(g:int,hp:int,mode:String="literal_current_hp",rounding:String="truncate",evade:bool=true)->Array:
	snap={"units":[{"id":"hero1","side":"ally","source_type":"hero","source_appearance":looks.hero1,"hp":1500,"mp":500,"god_rank":21,"max_god_power":2000,"god_power":1600},{"id":"enemy1","side":"enemy","source_appearance":looks.enemy1,"hp":hp,"max_hp":hp+100},{"id":"enemy2","side":"enemy","source_appearance":looks.enemy2,"hp":3000,"max_hp":3000}],"yuanying":{"active":"hero"}}
	var wanted=F.requested(hp,g,rounding)
	var proof={"rank":g,"source_mode":"source_agree","source_needgod":10,"required_god_rank":21,"learned_immortal":true,"source_visual_beats":1,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_pet_key":"","source_pet_uid":"","target":"enemy1","target_body":looks.enemy1,"target_id":"enemy1","target_seat":"enemy1","heaven_cut_targets":["enemy1"],"target_count":1,"current_hp_basis":hp,"hp_cut_pct":F.PCT[g-1],"hp_cut_cap":F.CAP[g-1],"requested_hp_cut":wanted,"rounding":rounding,"damage_mode":mode,"respect_native_evade":evade,"phase":"current_hp_cut","hp_before":hp}
	var c=proof.duplicate(true)
	c.merge({"kind":"cast","skill":F.ID,"amount":121,"source_route":routes[F.ID+":"+str(g)],"mp_cost":121,"mp_before":500,"mp_after":379,"gp_cost":500,"gp_before":1600,"gp_after":1100})
	var e=proof.duplicate(true);var loss=wanted if mode=="literal_current_hp" else floori(wanted*.5)
	e.merge({"kind":"damage" if wanted>0 else "cut_zero","skill":F.ID,"amount":loss,"hp_after":hp-loss})
	var out=[c,e]
	if hp-loss==0:
		var dead=proof.duplicate(true);dead.merge({"kind":"defeat","skill":F.ID,"amount":0,"hp_after":0});out.append(dead)
	return out
func plan(e:Array)->Dictionary:return F.plan(snap,looks,e,0)
func wrong(e:Array,i:int,k:String,value)->bool:
	var q=e.duplicate(true);q[i][k]=value;return plan(q).is_empty()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size() not in [1,2]:quit(2);return
	routes=N.routes_from_source(a[0],F.NAMES)
	ck(S.requires_exact_grade(F.ID) and F.actual_absent_status(a[0]),"current strict native grade and truly absent original status")
	for g in range(1,13):
		for mode in F.MODES:
			for rounding in ["truncate","nearest"]:
				var e=fixture(g,123456,mode,rounding);var p=plan(e);var tag="%d/%s/%s"%[g,mode,rounding]
				ck(not p.is_empty() and p.contact and p.actual_loss==e[1].amount and p.motions==[{"code":902,"at":0.}] and p.labels=={1:"−%d"%int(e[1].amount)},"real single primary original contact and actual loss; source cap "+tag)
				ck(not F.plan(JSON.parse_string(JSON.stringify(snap)),looks,JSON.parse_string(JSON.stringify(e)),0).is_empty(),"semantic original JSON numeric equality "+tag)
				ck(e[0].requested_hp_cut==mini(F.CAP[g-1],roundi(123456.*F.PCT[g-1]*.01) if rounding=="nearest" else floori(123456.*F.PCT[g-1]*.01)),"actual source current HP percentage/cap before any local pipeline "+tag)
				ck(wrong(e,0,"hp_cut_pct",99) and wrong(e,0,"hp_cut_cap",99999999) and wrong(e,0,"current_hp_basis",snap.units[1].max_hp) and wrong(e,0,"requested_hp_cut",1),"no maxHP, invented percentage or source cap "+tag)
				ck(wrong(e,0,"gp_cost",499) and wrong(e,0,"gp_after",1101) and wrong(e,0,"mp_cost",120) and wrong(e,0,"mp_after",378),"actual source MP/GP balance required "+tag)
				ck(wrong(e,0,"source_body",looks.enemy2) and wrong(e,0,"target_body",looks.enemy2) and wrong(e,0,"heaven_cut_targets",["enemy1","enemy2"]) and wrong(e,0,"source_mode","other"),"strict actual body and target list/source mode "+tag)
				ck(wrong(e,1,"target_body",looks.enemy2) and wrong(e,1,"rank",89) and wrong(e,1,"source_pet_uid","wrong") and wrong(e,1,"hp_after",123456),"real outcome body/grade and HP accounting "+tag)
				var q=e.duplicate(true);q[1].amount=e[0].requested_hp_cut+1;q[1].hp_after=123456-int(q[1].amount);ck(plan(q).is_empty(),"local pipeline cannot exceed proven original cut principal "+tag)
				q=e.duplicate(true);q.append(q[1]);ck(plan(q).is_empty(),"repeated target HP loss not another original beat "+tag)
				snap.units[0].god_rank=19;ck(plan(e).is_empty(),"Earth deity19 cannot use Heaven1 "+tag)
				snap.units[0].god_rank=20;ck(plan(e).is_empty(),"raw nonexistent20 cannot use Heaven1 "+tag)
				snap.units[0].god_rank=21;snap.yuanying.active="yuan";ck(plan(e).is_empty(),"no borrowed Yuan body "+tag)
	var e=fixture(12,1,"literal_current_hp","truncate",true);var p=plan(e)
	ck(not p.is_empty() and not p.contact and p.actual_loss==0 and p.labels[1].contains("取整"),"actual explicit zero cut, own902 only")
	e=fixture(12,1000,"direct_pipeline","truncate",true);e[1].merge({"kind":"cut_zero","amount":0,"hp_after":1000},true);p=plan(e)
	ck(not p.is_empty() and not p.contact and p.labels[1].contains("本机防护"),"actual normalized direct_pipeline zero receipt is defense, not rounding")
	e=fixture(12,1000);e[1].merge({"kind":"cut_zero","amount":0,"hp_after":1000},true);ck(plan(e).is_empty(),"literal positive source principal cannot become unproven normalized zero")
	e=fixture(12,1,"literal_current_hp","nearest",true);p=plan(e)
	ck(not p.is_empty() and p.contact and p.actual_loss==1,"actual legal one HP rounded defeat one contact")
	e.pop_back();ck(plan(e).is_empty(),"missing actual defeat from lethal result rejected")
	e=fixture(12,1000);var evade=e[1].duplicate(true)
	evade.merge({"kind":"evade","skill":"school_accuracy","incoming_skill":F.ID,"chance":100.,"amount":0,"hp_after":1000},true);e[1]=evade
	p=plan(e);ck(not p.is_empty() and not p.contact and p.labels[1]=="闪避","actual native evade receipt keeps native defender skill and no target hit")
	ck(wrong(e,1,"incoming_skill","another") and wrong(e,1,"chance",0),"unrelated dodge not actual contact")
	e[0].respect_native_evade=false;e[1].respect_native_evade=false;ck(plan(e).is_empty(),"explicit no-native-evade policy cannot claim dodge")
	e=fixture(12,1000,"direct_pipeline","truncate",true)
	var d=e[1].duplicate(true);d.merge({"phase":"cut_diversion","cut_primary_target":"enemy1","target":"enemy2","target_id":"enemy2","target_seat":"enemy2","target_body":looks.enemy2,"amount":100},true);d.erase("hp_before");d.erase("hp_after")
	e.append(d);p=plan(e);ck(not p.is_empty() and p.contact and p.actual_diversion=={"enemy2":100} and p.labels[2]=="分担 −100" and p.cast_target=="enemy1","controlled future allowed real secondary HP receipt, never another original target")
	e[2].amount=1000;ck(plan(e).is_empty(),"actual combined cut principal cap")
	e=fixture(12,1000);e.append({"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":looks.hero1,"god_rank":21,"max_god_power":2000,"gp_before":1100,"gp_after":1130,"amount":30})
	ck(F.gain_label(snap,looks,e,e.size()-1)=="神力 +30","actual post-debit gain");e[-1].gp_before=1600;ck(F.gain_label(snap,looks,e,e.size()-1)=="","invalid recovery rejected")
	if a.size()==2:
		for variant in ["hit","evade","zero","pipeline_zero"]:
			var q=fixture(12,1 if variant=="zero" else 1980,"direct_pipeline" if variant=="pipeline_zero" else "literal_current_hp","truncate",true)
			if variant=="evade":q[1].merge({"kind":"evade","skill":"school_accuracy","incoming_skill":F.ID,"chance":100.,"amount":0,"hp_after":1980},true)
			if variant=="pipeline_zero":q[1].merge({"kind":"cut_zero","amount":0,"hp_after":1980},true)
			var expected=plan(q)
			for u in snap.units:
				u.name=str(u.id);u.max_hp=int(u.get("max_hp",u.hp));u.max_mp=int(u.get("mp",0));u.mp=int(u.get("mp",0))
			var ar=A.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
			var cues=[];var cb=func(id,ph,code):
				if id==F.ID:cues.append([ph,code])
			ar.sk_fx.action_cue.connect(cb);var before=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]
			var r=ar.present_turn(q,preload("res://fx/turn_presentation_policy.gd").settings(false));ar.sk_fx._process(.2);ar.present_gate.step(maxf(1.2,float(r.get("hold",0.))+.01))
			ck(r.get("ok",false) and ar.flags.hero1.has("last_order") and not ar.toast.contains("未核，不播放") and ar.toast.contains("原主图音NULL"),"controlled first real scene initialization and exact source "+variant)
			ck(cues==([["intone",902],["hit",320]] if variant=="hit" else [["intone",902]]) and [ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]==before,"formal Arena source cue only for true positive contact "+variant)
			ck(ar.tips.filter(func(v):return v.get("id")=="enemy1" and v.get("text")==expected.labels[1]).size()==1,"one actual-format outcome; no generic duplicate "+variant)
			ar.sk_fx.action_cue.disconnect(cb);ar.free()
	print("IMMORTAL_SEVER_RECEIPT_CONTROLLED ",JSON.stringify({"checks":n,"errors":errors,"scope":"controlled 48 local mode/rounding/ordinary-grade combinations + true original source. Not a real learned battle."}))
	quit(0 if errors.is_empty() else 1)
