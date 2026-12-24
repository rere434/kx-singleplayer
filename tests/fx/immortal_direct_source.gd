extends SceneTree
## All 24 ordinary actual source recipes, controlled GP and damage receipts.
const Direct=preload("res://fx/immortal_direct_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const LP=preload("res://runtime/local_path.gd")
const FX=preload("res://fx/skill_fx.gd")
const LOOKS={"hero1":"player_0001","enemy1":"monster_400","enemy2":"monster_480","hero2":"player_0003"}
const SNAP={"units":[{"id":"hero1","side":"ally","hp":100,"source_appearance":"player_0001","god_rank":16,"max_god_power":1000,"god_power":900},{"id":"hero2","side":"ally","hp":100,"source_appearance":"player_0003"},{"id":"enemy1","side":"enemy","hp":120,"source_appearance":"monster_400"},{"id":"enemy2","side":"enemy","hp":130,"source_appearance":"monster_480"}]}
var checks=0
var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("IMMORTAL_DIRECT_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func cast(id:String,g:int,r:Dictionary)->Dictionary:
	return {"kind":"cast","skill":id,"actor":"hero1","target":"enemy2","source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"target_body":LOOKS.enemy2,"rank":g,"learned_immortal":true,"source_route":r,"amount":65,"gp_cost":Direct.GP[id],"gp_before":900,"gp_after":900-Direct.GP[id],"immortal_direct_targets":["enemy2"],"target_count":1,"source_visual_beats":3 if id=="500055" else 1,"percent":175 if id=="400040" else 153}
func damage(c:Dictionary,kind:String="damage")->Dictionary:
	return {"kind":kind,"skill":c.skill,"actor":c.actor,"target":c.target,"source_id":c.source_id,"source_body":c.source_body,"source_appearance":c.source_appearance,"target_body":c.target_body,"rank":c.rank,"learned_immortal":true,"source_visual_beats":c.source_visual_beats,"percent":c.percent,"amount":120 if kind=="damage" else 0}
func status_rows(src:String)->int:
	var p=LP.file(src,"ini/sdb_tsv/SkillStatus.tsv")
	if p.is_empty():return -1
	var f=FileAccess.open(p,FileAccess.READ);if f==null:return -1
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var idx=cols.find("dwSkillID");if idx<0:return -1
	var count=0
	while f.get_position()<f.get_length():
		var id=f.get_line().get_slice("\t",idx)
		if id.begins_with("400040") or id.begins_with("500055"):count+=1
	return count
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var src=str(a[0]);var n=Native.routes_from_source(src,Direct.NAMES)
	var fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,Direct.NAMES)
	ck(n.size()==26 and n.has("400040:92") and n.has("500055:92"),"24 actual ordinary + two raw nonordinary92")
	ck(status_rows(src)==0,"no independent original status rows")
	for id in Direct.NAMES:
		for g in range(1,13):
			var key=id+":"+str(g);var r=fx.describe(id,g);var arrow=id=="500055"
			ck(r==n[key] and Direct.original(id,r),"actual exact native route, no original art/voice "+key)
			var c=cast(id,g,r);var d=damage(c)
			var p=Direct.plan(SNAP,LOOKS,[c,d],0,point,point)
			var beats=[2.,3.8,5.6] if arrow else [1.]
			ck(not p.is_empty() and p.pulses.size()==beats.size() and p.pulses.map(func(q):return q.at)==beats and p.pulses.all(func(q):return q.contacts.map(func(x):return x.id)==["enemy2"]) and p.effect_time.size()==1 and is_equal_approx(float(p.effect_time[1]),beats[-1]),"actual one HP receipt with original beats only "+key)
			var defeat=damage(c,"defeat");p=Direct.plan(SNAP,LOOKS,[c,d,defeat],0,point,point)
			ck(p.pulses[0].contacts.size()==1 and p.pulses.slice(1).all(func(q):return q.contacts.is_empty()) and p.effect_time=={1:beats[0]},"true defeated recipient never later hit "+key)
			ck(Direct.plan(SNAP,LOOKS,[c,d,d.duplicate(true)],0,point,point).is_empty(),"double HP receipt rejected "+key)
			var bad=c.duplicate(true);bad.gp_after+=1
			ck(Direct.plan(SNAP,LOOKS,[bad,d],0,point,point).is_empty(),"incorrect actual debit rejected "+key)
			bad=c.duplicate(true);bad.immortal_direct_targets=["enemy1","enemy2"];bad.target_count=2
			ck(Direct.plan(SNAP,LOOKS,[bad,d],0,point,point).is_empty(),"second receiver cannot borrow single original spell "+key)
			bad=d.duplicate(true);bad.rank=1 if g>1 else 2
			ck(Direct.plan(SNAP,LOOKS,[c,bad],0,point,point).is_empty(),"wrong receipt tier rejected "+key)
			bad=d.duplicate(true);bad.source_body="foreign"
			ck(Direct.plan(SNAP,LOOKS,[c,bad],0,point,point).is_empty(),"wrong original caster rejected "+key)
			bad=d.duplicate(true);bad.target_body="foreign"
			ck(Direct.plan(SNAP,LOOKS,[c,bad],0,point,point).is_empty(),"wrong original receiver rejected "+key)
			bad=d.duplicate(true);bad.source_visual_beats=2
			ck(Direct.plan(SNAP,LOOKS,[c,bad],0,point,point).is_empty(),"incorrect original beat proof rejected "+key)
			bad=d.duplicate(true);bad.kind="evade"
			p=Direct.plan(SNAP,LOOKS,[c,bad],0,point,point)
			ck(p.effect_time.is_empty() and p.pulses.all(func(q):return q.contacts.is_empty()),"evade has no fake contact or HP "+key)
			var gain={"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":LOOKS.hero1,"god_rank":16,"max_god_power":1000,"gp_before":c.gp_after,"gp_after":c.gp_after+7,"amount":7}
			ck(Direct.gain_label(SNAP,LOOKS,[c,d,gain],2)=="神力 +7","actual recovery after debit "+key)
			gain.gp_before+=1;ck(Direct.gain_label(SNAP,LOOKS,[c,d,gain],2).is_empty(),"fake GP balance rejected "+key)
			p=Direct.plan(SNAP,LOOKS,[c,d],0,point,point)
			var cues=[];var cb=func(s,phase,code):
				if s==id:cues.append([phase,code])
			fx.clear_fx();fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
			fx.play_skill(id,point(c.actor),point(c.target),g,p.pulses)
			ck(cues==([["intone",901],["attack",610]] if arrow else [["attack",607]]),"original caster action cues "+key)
			fx._process(beats[0]-.01);ck(cues.size()==(2 if arrow else 1),"no early native target cue "+key)
			fx._process(.02)
			if arrow:fx._process(1.8);fx._process(1.8)
			ck(cues.filter(func(x):return x[0]=="hit").size()==beats.size() and before==[fx.issued_fx,fx.issued_sounds],"actual source cues only, no fabricated graphic or sound "+key)
			fx.action_cue.disconnect(cb)
	var extra=cast("400040",92,fx.describe("400040",92));ck(Direct.plan(SNAP,LOOKS,[extra],0,point,point).is_empty(),"unadmitted 92 no original execution")
	fx.free();print("IMMORTAL_DIRECT_SOURCE ",JSON.stringify({"checks":checks,"errors":errors,"scope":"24 original ordinary recipes and controlled source/GP/HP receipts; native beats, no original art/audio"}));quit(0 if errors.is_empty() else 1)
