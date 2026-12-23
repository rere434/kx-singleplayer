extends "res://tests/pet_core_abilities_guard.gd"
const Arena=preload("res://app/arena.gd")
class TraceSim extends "res://game/battle_sim.gd":
	var receipts:Array=[]
	func act(id:String,target:String)->Dictionary:
		var before=snapshot() if id in ["6197192","6297192"] else {}
		var r=super.act(id,target)
		if r.ok and not before.is_empty():receipts.append({"id":id,"target":target,"prior":before,"events":r.events.duplicate(true),"consumed":false})
		return r
var traces:Array=[]
func battle(b,p):
	var x=TraceSim.new().setup(b);x.start(p,41);traces.append(x);return x
func ck(ok:bool,msg:String):
	super.ck(ok,msg)
	if not ok:return
	var matchers={"actual selected living ally, original 400MP and capped 6000":["6197192",6000],"legal full HP costs MP, no fabricated positive effect":["6197192",0],"actual second original 500MP/8000 cap":["6297192",8000]}
	if not matchers.has(msg):return
	var want=matchers[msg];var got={}
	for sim in traces:
		for q in sim.receipts:
			if q.consumed or q.id!=want[0]:continue
			if q.events.any(func(e):return e.get("kind")=="heal" and int(e.get("amount",-1))==want[1]):got=q;break
		if not got.is_empty():break
	super.ck(not got.is_empty(),"actual simulated core event receipt "+str(want))
	if got.is_empty():return
	got.consumed=true;var source="";var cache=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--fx-cache="):cache=arg.trim_prefix("--fx-cache=")
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",cache);ar.setup(source,{},got.prior)
	var fx=ar.sk_fx;var original=ar.actors.pet2
	ar.play_events(got.events)
	var q=fx._queue.filter(func(e):return str(e.id)==got.id and e.ph=="hit")
	super.ck(ar.loaded.pet2 and original.action=="source:901" and original.info().path.ends_with("/monster/101/901.c3") and original.info().frames==51 and q.size()==1 and is_equal_approx(q[0].time,1.8) and q[0].impact.contacts.map(func(c):return c.id)==[got.target],"actual simulator result uses actual own body and selected native contact "+str(want))
	fx._process(1.81)
	for tr in get_processed_tweens():tr.custom_step(1.81)
	var label="生命已满" if want[1]==0 else "+%d"%int(want[1])
	super.ck(ar.toast.contains("缺1组原演出") and fx.issued_fx==0 and fx.issued_sounds==0 and ar.tips.map(func(t):return t.text)==[label] and ar.tips[0].id==got.target,"actual simulator amount one label; no invented source audio or FX "+str(want))
	print("CORE_ACTUAL_EVENT_FX ",JSON.stringify({"id":got.id,"actual_target":got.target,"amount":want[1],"source":"c3/monster/101/901.c3","source_frames":51,"group":"magic_200020","material":"missing","source_silent":true,"scope":"real simulation with isolated core grade/stat comparator"}))
	ar.free()
