extends "res://tests/school_traps_host.gd"
const NativeTrap=preload("res://fx/native_trap_presentation.gd")
var labels={}
var issued={}
var gap_events={}
func capture_labels(stage,until_clear:bool=true)->Dictionary:
	var found={};var stop=Time.get_ticks_msec()+12000
	while is_instance_valid(stage) and Time.get_ticks_msec()<stop:
		ui.auto_t.stop()
		var counts={}
		for t in stage.tips:
			var key=str(t.id)+"|"+str(t.text);counts[key]=int(counts.get(key,0))+1
		for key in counts:found[key]=maxi(int(found.get(key,0)),int(counts[key]))
		if not until_clear or not stage.present_gate.active:break
		await process_frame
	return found
func trial(id:String)->bool:
	ui.home();await process_frame;await process_frame
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return failed_at("actual original arena")
	var stage=ui.stage;var fx=stage.sk_fx;var until=Time.get_ticks_msec()+10000
	while stage.size.x<160 and Time.get_ticks_msec()<until:ui.auto_t.stop();await process_frame
	var s=ui.sim;var h=s.units.hero1;var v=s.units.enemy1;var tile=""
	var path=Grid.path(s.units,v.id,"hero2")
	for c in path:
		if c in s.targets(id):tile=c;break
	if tile.is_empty():return failed_at("legal source ground")
	var source=fx.describe(id,9);var mp=int(h.mp);var hp=int(v.hp)
	var recipe=stage.trap_recipes.get(id+":9",{});var actual_groups=recipe.get("groups",[])
	if not ck(actual_groups==NativeTrap.columns(id,9) and NativeTrap.cell_valid(tile) and int(source.actions.uHitCount)==0,"source groups and original zero hit count "+id):return false
	var misses=[];var actions=[]
	fx.asset_missing.connect(func(z,f,k,_w):
		if z==id:misses.append([f,k]))
	fx.action_cue.connect(func(z,ph,code):
		if z==id:actions.append([ph,code]))
	var old_sounds=fx.issued_sounds;var label=str(s._skill(id).name)+"　·　"+str(s._skill(id).cost)+" 法力"
	if not click("法术") or not click(label) or stage._target_at(stage._foot(tile))!=tile or stage._target_at(stage._foot(v.id))!="":return failed_at("ground selection",{"stage":str(stage.size),"tile":tile})
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=stage._foot(tile);stage._gui_input(ev)
	if not ck(s.traps.has(tile) and s.traps[tile].trap_groups==actual_groups and int(h.mp)==mp-int(s._school_rows[id].cost) and int(v.hp)==hp and stage.toast.contains("真实布置地格") and stage.toast.contains("缺") and stage.source_state.traps.has(tile),"actual real clicked placement, true MP, no false enemy hit "+id):return false
	var first=await capture_labels(stage)
	if not ck(int(first.get(tile+"|布置"+NativeTrap.NAMES[id],0))==1 and actions.all(func(a):return a[0]!="hit") and fx.issued_sounds==old_sounds,"actual placement single cue, no invented hit or unverified audio "+id):return false
	for n in 25:
		if s.actor==v.id:break
		if not await wait_act():return false
		var q=s.act("defend",s.actor)
		if not q.ok:return false
		ui.handle_turn(q)
	if s.actor!=v.id or not await wait_act():return failed_at("true enemy turn")
	var actual=s.act("attack","hero2")
	if not actual.ok:return false
	var moves=actual.events.filter(func(q):return q.kind=="trap_move")
	var trigger=actual.events.filter(func(q):return q.kind=="trap_trigger")
	if moves.size()!=1 or trigger.size()!=1:return failed_at("actual source path events",actual)
	var mov=moves[0];ui.handle_turn(actual)
	if not ck(stage.trap_path_feedback.get("cells")==mov.cells and stage.trap_path_feedback.get("actor")==v.id and stage.trap_path_feedback.get("cancelled")==mov.cancelled and not s.traps.has(tile) and stage._trap_retiring.has(tile),"actual renderer used only true traversed prefix, retires at contact "+id):return false
	var seen=await capture_labels(stage)
	if not ck(int(seen.get(tile+"|踩中"+NativeTrap.NAMES[id],0))==1 and not stage._trap_retiring.has(tile),"one actual contact, consumed marker removed "+id):return false
	var receipt={"pixel":[ev.position.x,ev.position.y],"placement":first,"actual_path":mov.cells,"cancelled":mov.cancelled,"contact":seen,"native_phase_actions":actions.duplicate(true)}
	if id==TL.ICE:
		if actual.events.any(func(q):return q.kind=="freeze"):
			if not ck(mov.cancelled and int(seen.get(v.id+"|冰冻 · 中止本次攻击",0))==1 and not actual.events.any(func(q):return q.kind=="cast" and q.actor==v.id),"true freeze exactly one interrupted attack, no fake ordinary cast"):return false
			var thawed=false
			for n in 25:
				if s.actor==v.id:break
				if not await wait_act():return false
				var row=s.act("defend",s.actor)
				if not row.ok:return false
				ui.handle_turn(row)
				if row.events.any(func(e):return e.kind=="trap_thaw" and e.actor==v.id):
					var tips_=await capture_labels(stage)
					thawed=int(tips_.get(v.id+"|冰冻解除",0))==1
			if not ck(thawed and not v.has(Traps.FROZEN),"actual next personal action thaws once"):return false
		else:
			if not ck(not mov.cancelled and actual.events.any(func(q):return q.kind=="resist") and actual.events.any(func(q):return q.kind=="cast" and q.actor==v.id),"naturally resisted freeze followed by real attack without fake interrupt"):return false
	else:
		var actual_damage=actual.events.filter(func(q):return q.kind=="damage" and q.skill==id and q.target==v.id)
		if actual_damage.size()!=1:return failed_at("actual single initial burn",actual)
		var n0=int(actual_damage[0].amount)
		if not ck(not mov.cancelled and int(seen.get(v.id+"|阳炎 −%d"%n0,0))==1 and int(seen.get(v.id+"|阳炎 · 3回合",0))==1 and hp-v.hp==n0 and v.has(Traps.BURN),"actual initial burn, true status, independent continued attack"):return false
		var ticks=[]
		for n in 65:
			if ticks.size()==3:break
			if not await wait_act():return false
			var row=s.act("defend",s.actor)
			if not row.ok:return false
			ui.handle_turn(row)
			for q in row.events:
				if q.kind=="damage" and q.skill==id and q.target==v.id and q.get("phase")=="tick":
					var got=await capture_labels(stage)
					if int(got.get(v.id+"|阳炎持续 −%d"%int(q.amount),0))<1:return failed_at("real later tick missing",got)
					ticks.append(int(q.amount))
		if not ck(ticks.size()==3 and ticks.all(func(n):return int(n)==n0) and hp-v.hp==n0*4 and not v.has(Traps.BURN),"three real later HP losses, three periodic cues, state expires"):return false
		receipt.ticks=ticks
	receipt.missing_native=misses;receipt.pre_gate_mode=stage.last_presentation.get("mode","")
	gap_events[id]=receipt
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-traps-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"private copy of actual earned test slot"):done();return
	var profile=disk().profile
	if not ck(int(profile.level)==193 and int(profile.wins)==4 and TL.IDS.all(func(x):return int(profile.martial_lessons.known.get(x,0))==9),"real trained source dual IX from four ordinary wins"):done();return
	if not ck(await start_host(),"actual original material cold host"):done();return
	await create_timer(.2).timeout
	if not ck(await trial(TL.ICE),"actual ice no award formal bytes unchanged"):done();return
	if not ck(await trial(TL.FIRE),"actual fire no award formal bytes unchanged"):done();return
	evidence.original_fx=gap_events;done()
