extends SceneTree
## Explicit presentation fixture of two real species. Mechanics acquisition is tested separately.
const Book=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/source_party_cast.gd")
var count=0;var errors=[];var facts={};var ar;var fx
func ck(ok:bool,n:String):
	count+=1
	if not ok:errors.append(n);printerr("INNER_HEAL_FX_FAIL ",n)
func tick(s:float):
	fx._process(s)
	for tw in get_processed_tweens():tw.custom_step(s)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot()
	for u in snap.units:
		if not u.id in ["pet1","pet2"]:continue
		u.source_type="200110" if u.id=="pet1" else "100110";u.source_appearance="monster_101" if u.id=="pet1" else "monster_400";u.source_pet_id="isolated-"+u.id
		u.erase("starter_portrait_look");u.erase("right_hand")
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	for row in [["6197192","pet1","200110","monster_101","hero2",400,328],["6297192","pet2","100110","monster_400","pet2",500,0]]:
		var id=row[0];var who=row[1];var tar=row[4];var r=fx.describe(id)
		ck(r.groups==[{"phase":"hit","anchor":"target","name":"magic_200020","field":"strHitEffect"}] and int(r.actions.uAtkAction)==901 and int(r.actions.uAtkDelay)==1800 and int(r.actions.uHitCount)==1 and r.sounds.is_empty(),"read actual original pet skill source "+id)
		var e=[{"kind":"cast","skill":id,"actor":who,"target":tar,"amount":row[5],"rank":1,"core_source_type":row[2],"core_actor_appearance":row[3],"source_route":r.duplicate(true)},{"kind":"heal","skill":id,"actor":who,"target":tar,"amount":row[6]}]
		var wrong={"kind":"heal","skill":id,"actor":who,"target":"enemy1","amount":100}
		e.append(wrong);e.append(e[1].duplicate(true))
		ck(Plan.core_owner(ar.source_state,ar.actor_sources,e[0]),"actual original type and appearance matched current caster "+id)
		var p=Plan.contacts(e,0,r.actions,ar._chest,ar._foot)
		ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==[tar] and p.effect_time=={1:1.8},"single exact genuine selected heal including zero; no duplicate or wrong recipient "+id)
		var av=ar.actors[who];ck(ar.loaded[who] and av.unit_id==row[3] and av.has_source_action(901),"actual own pet 901 binds to actual body "+id)
		var snd=fx.issued_sounds;var before=fx.issued_fx
		ar.play_events(e)
		ck(av.action=="source:901" and av.info().path.ends_with("/901.c3") and av.info().path.contains("/"+str(row[3]).trim_prefix("monster_")+"/"),"actual species plays its own 901 not human motion "+id)
		var pos=av._parts[0].posed.duplicate();var moved=false
		for n in [.25,.5,.82]:av.inspect_frame(floori(n*(av.info().frames-1)));moved=moved or pos!=av._parts[0].posed
		ck(moved,"actual mesh deformation from own source 901 "+id)
		facts[id]={"source":av.info().path,"frames":av.info().frames,"target":tar,"heal":row[6]}
		ck(ar.toast.contains(Plan.CORE_HEALS[id]) and ar.toast.contains("缺1组原演出") and not ar.toast.contains("缺原音"),"explicit real missing group only, source silent "+id)
		tick(1.79);ck(ar.tips.is_empty(),"no premature local label "+id);tick(.02)
		var label="+%d"%row[6] if row[6]>0 else "生命已满"
		ck(ar.tips.map(func(q):return q.text)==[label] and ar.tips[0].id==tar and fx.issued_fx==before and snd==fx.issued_sounds,"real selected heal one label and no substitute FX/audio "+id)
		tick(4.);ar.tips.clear();fx.clear_fx()
		var mark=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);mark.fill(Color.CYAN)
		fx.groups.magic_200020={"src":"atlases/route-marker-only.webp","frames":1,"duration":3.,"fps":1,"w":8,"h":8,"cols":1};fx._textures.magic_200020=ImageTexture.create_from_image(mark)
		ar.play_events(e);tick(1.81)
		ck(fx.issued_fx==before+1 and fx.active.size()==1 and fx.active[0].source_group=="magic_200020" and fx.active[0].pos==ar._chest(tar) and fx.issued_sounds==snd,"temporary route marker only on true selected friend "+id)
		tick(4.);ar.tips.clear();fx.clear_fx();before=fx.issued_fx;av.set_action("idle")
		var false_owner=e.duplicate(true);false_owner[0].core_actor_appearance="monster_443";ar.play_events(false_owner);tick(.16)
		ck(not Plan.core_owner(ar.source_state,ar.actor_sources,false_owner[0]) and fx.issued_fx==before and av.action=="idle" and ar.toast.contains("内丹原个体或外观不匹配"),"wrong actor source cannot play pet animation or group "+id)
		tick(4.);ar.tips.clear();fx.clear_fx();av.set_action("idle")
		var no_route=e.duplicate(true);no_route[0].erase("source_route");ar.play_events(no_route);tick(.16)
		ck(fx.issued_fx==before and av.action=="idle" and ar.toast.contains("本阶缓存缺失或不匹配"),"missing proof refuses cached group/motion "+id)
		tick(4.);ar.tips.clear();fx.clear_fx();av.set_action("idle")
		# Restore exact current sample missing group before next skill.
		fx.groups.magic_200020={"status":"source_group_missing"};fx._textures.erase("magic_200020")
	ar.free();print("INNER_HEAL_FX ",JSON.stringify({"checks":count,"errors":errors,"facts":facts,"scope":"native animal body and actual source recipe; isolated visual events and temporary route marker only"}));quit(1 if not errors.is_empty() else 0)
