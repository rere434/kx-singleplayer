extends SceneTree
## Prior genuine slot is read-only. All positive actions occur on authored
## checker ground and IN-MEMORY save callback, with explicitly simulated time.
const S=preload("res://quests/school_hearts/source.gd")
const K=preload("res://quests/school_hearts/contract.gd")
const H=preload("res://game/school_heart_ledger.gd")
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const F=preload("res://game/family_incubator.gd")
const W=preload("res://world/kx_world.gd")
const C=preload("res://quests/bamboo_trial/trial.gd")
const Spirit=preload("res://game/local_spirit_shop.gd")
var p={}
var world
var logic=K.new()
var source
var m
var errors=[]
var checks=0
var writes=0
var allow=false
var f_ok=false
var clock=2000000000
var first_reward={}
class UIApp extends Node:
	var screen="world"
	var training=false
	var block_save=false
	var profile={}
	var source=""
	var supplement=""
	var world_view
	var growth
	var notice=""
	func tell(s:String):notice=s
class UIJournal extends Node:
	var world
	var npc_dispatch
	var multi_hunt
	var cultivation_story
	var _track_story=false
	var _track_hunt=false
	var story_routing=false
	var story_level_step=100
	var page=Control.new()
	var overview=Control.new()
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var depot_writer:Callable
	func _ready():add_child(page);add_child(overview)
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:errors.append(s);printerr("SCHOOL_FAIL ",s)
	else:print("SCHOOL_OK ",s)
	return v
func done():
	print("SCHOOL_HEART_GUARD ",JSON.stringify({"checks":checks,"errors":errors,"authored_terrain":true,"durable_player_writes":0,"candidate_writer_calls":writes,"clock_simulation":true,"hearts":H.inspect(p).get("hearts"),"pocket":H.inspect(p).get("record",{}).get("phase")}))
	if is_instance_valid(world):world.free()
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:writes+=1;return {"ok":allow}
func steps()->bool:
	for i in range(7000):
		if world.state().steps_left==0:break
		world._process(.09)
	return world.state().steps_left==0
func at(n:Dictionary)->bool:
	f_ok=false
	if not logic.route(p,world,n) or not steps() or not logic.at(world,n):return false
	world.request_source_quest();return f_ok
func here_domain(dom:String)->bool:
	var d=source.checks.get("1000" if dom=="9000" else dom,{});if d.is_empty():return false
	var map=S.physical("1000" if dom=="9000" else dom);var c=d.terrain.start
	if world.state().get("map")!=map and not world.setup(source.root,map):return false
	var r=world.restore_state({"map":map,"cell":[c.x,c.y],"logical_arrival":dom,"leader":0,"zoom":1.1});world.resume_world();return r
func unpack()->bool:
	var q=K.pack_quote(p,source);var r=K.pack_open(p,source,q)
	if not r.ok:return false
	return logic.saved(p,r.profile,writer,r.message).ok
func opened(box:String)->bool:
	var q=m.quote(p,box,H.BOXES[box].egg);var r=m.opened(p,q)
	if not r.ok:print("OPEN_FAILED",r);return false
	p.assign(r.profile);return not m.opened(p,q).ok
func run():
	var a={};for arg in OS.get_cmdline_user_args():a[arg.get_slice("=",0)]=arg.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-school-proof-") or not a.has("--fixture") or not a.has("--old") or not a.has("--low"):quit(3);return
	var hash_=FileAccess.get_sha256(a["--old"]);var low_hash=FileAccess.get_sha256(a["--low"])
	var old=JSON.parse_string(FileAccess.get_file_as_string(a["--old"])).profile;var low=JSON.parse_string(FileAccess.get_file_as_string(a["--low"])).profile;p=old.duplicate(true)
	source=S.new();if not ck(source.prepare(a["--fixture"],"",3) and source.source_ok and source.rows.size()==12 and source.checks.size()==2,"AUTHORED two checker floors, original six-school rows, exact source flags and path preflight"):print(source.review());done();return
	logic.set_source(source,100);var birth=B.new();if not ck(birth.open(source.root,"").ok,"private real source birth rows"):done();return
	m=P.source(source.root,birth,true)
	if not ck(m.heart_rows.size()==2 and not m.ledger(p).is_empty() and H.school(p)==3 and p.level==147 and prior_unchanged(p,old),"actual prior high role, no manufactured hearts, old ordinary egg ledger valid, two exact package/egg joins"):done();return
	ck(H.school(low)==6 and not logic.eligible(low),"actual low 罗刹 role cannot use 修罗 branch")
	var ls=S.new();var lc=K.new();lc.set_source(ls,100)
	ck(ls.prepare(source.root,"",H.school(low)) and lc.status(low).get("ok",false) and lc.status(low).get("blocked","").contains("50") and not lc.eligible(low),"actual own 罗刹 source, actual level13 cannot accept original Lv50; no staged role changes")
	world=W.new();world.size=Vector2(900,570);world.set_avatar_enabled(false);root.add_child(world);world.set_travel_gate(func(_id):return true);world.set_auxiliary_move_guard(func(_key):return "")
	if not ck(here_domain("3020"),"AUTHORED school engine scene in original unique domain"):done();return
	world.source_quest_requested.connect(func(dom,id,pos):f_ok=logic.contact(p,world,dom,id,pos))
	ck(not logic.quest_confirm(p,world,writer).ok and writes==0,"no reward or acceptance from list or without F")
	if not ck(at(S.target(3,true)),"actual authored school walking to original mentor and engine F"):print(world.state());done();return
	ck(not logic.quest_confirm(p,world,writer).ok and writes==1 and C.same_data(p,old),"reject acceptance CAS does not modify any inventory or level")
	allow=true
	if not ck(logic.quest_confirm(p,world,writer).ok and H.inspect(p).record.phase==1 and p.gold==old.gold and p.inventory==old.inventory and not logic.quest_confirm(p,world,writer).ok,"accept exactly once, no payout"):done();return
	if not ck(at(S.target(3,false)) and logic.quest_confirm(p,world,writer).ok and H.inspect(p).packs==1 and H.inspect(p).hearts==0 and p.gold==old.gold,"actual original messenger F, original300 XP one package, no coin"):done();return
	first_reward=p.duplicate(true)
	var q=K.pack_quote(p,source);var copy_=p.duplicate(true);var opened_quote=K.pack_open(p,source,q)
	ck(q.ok and opened_quote.ok and C.same_data(p,copy_) and H.inspect(opened_quote.profile).hearts==5,"original heart pack preview and candidate, no early mutation")
	allow=false;ck(not logic.saved(p,opened_quote.profile,writer,opened_quote.message).ok and C.same_data(p,copy_),"failed package write retains original package")
	allow=true;if not ck(logic.saved(p,opened_quote.profile,writer,opened_quote.message).ok and H.inspect(p).packs==0 and H.inspect(p).hearts==5 and not K.pack_open(p,source,q).ok,"one real candidate package converts to five actual heart units; old confirmation unusable"):done();return
	if not ck(here_domain("9000"),"AUTHORED same physical city but deliberately wrong logical domain"):done();return
	ck(not logic.route(p,world,S.CITY) and not logic.trade_quote(p,world,m,"2001235").ok,"wrong 9000 domain cannot exchange or navigate transaction NPC")
	if not ck(here_domain("1000") and at(S.CITY),"AUTHORED city real engine path to exact objective-only NPC, original flag + 10 source targets; actual F event"):print(world.state(),logic.status(p));done();return
	ck(not logic.trade_quote(p,world,m,"2014346").ok,"history 50-heart panda lacks verified current package bridge, no substitution")
	var trade=logic.trade_quote(p,world,m,"2001235");if not ck(trade.ok and trade.cost==2 and trade.price_basis=="local_minimum_configured" and trade.message.contains("不扣任何金币"),"explicit local minimum-based price, not original final price"):print(trade);done();return
	copy_=p.duplicate(true);allow=false;ck(not logic.trade_confirm(p,world,m,trade,writer).ok and C.same_data(p,copy_),"trade candidate write failure retains all five hearts")
	allow=true
	if not ck(logic.trade_confirm(p,world,m,trade,writer).ok and H.inspect(p).hearts==3 and H.inspect(p).boxes.get("2001235")==1 and p.gold==old.gold and Spirit.ledger(p)==Spirit.ledger(old),"one exact two-heart debit to one original package; no other currency"):done();return
	ck(not logic.trade_confirm(p,world,m,trade,writer).ok and not logic.quest_confirm(p,world,writer).ok,"stale receipt and premature messenger reward rejected")
	if not ck(opened("2001235") and p.inventory.get("10401700")==1 and H.inspect(p).boxes.is_empty() and H.inspect(p).hearts==3,"ordinary existing egg package opening consumes only exchanged original package and creates one real original egg"):done();return
	var nonce=H.held_receipt(p,"10401700").uid
	# Use existing exact own earned spirit balance and same species direct purchase
	# on the isolated memory profile; this is not a real played wallet write.
	var buy=m.quote_direct(p,"10401700");var initial_wallet=int(Spirit.ledger(p).balance)
	if not ck(buy.ok and buy.price==2,"actual older paid wallet can buy same species from its independent direct source"):print(buy);done();return
	var purchased=m.purchase_direct(p,buy);if not ck(purchased.ok,"paid-direct candidate accepted"):done();return
	p.assign(purchased.profile)
	ck(p.inventory.get("10401700")==2 and P.heart_nonce(p,"10401700")=="" and int(Spirit.ledger(p).balance)==initial_wallet-2,"earlier ordinary paid stock has priority; independent real heart receipt not mislabeled")
	var inc=F.new();if not ck(inc.open(m,func():return clock) and inc.eligible_family("10401700")=="灵兽系" and inc.eligible_family("10402900")=="灵兽系","existing native four-family incubator sees both original species with exact source"):done();return
	var first=inc.place(p,inc.quote(p,"灵兽系","10401700",1,"held"));if not ck(first.ok,"existing incubator starts prior paid actual-source egg in first slot (candidate only)"):print(first);done();return
	p.assign(first.profile);var j1=inc.state(p).slots[first.slots[0]]
	ck(not j1.pet.birth6.acquired.has("school_heart_receipt") and P.heart_nonce(p,"10401700")==nonce,"older paid egg not relabeled; one heart receipt now ready")
	var second=inc.place(p,inc.quote(p,"灵兽系","10401700",1,"held"));if not ck(second.ok,"second true held source selects own heart receipt"):print(second);done();return
	p.assign(second.profile);var j2=inc.state(p).slots[second.slots[0]]
	ck(j2.pet.birth6.acquired.school_heart_receipt==nonce and j1.pet.birth6.uid!=j2.pet.birth6.uid and H.inspect(p).started_by_egg.get("10401700")==1 and m.receipt_valid(p,j1) and m.receipt_valid(p,j2),"unique real acquisition salts, proper single heart-to-hatch serial and two distinct pet UIDs")
	ck(not inc.collect(p,second.slots[0],j2.id,j2.pet.birth6.uid).ok,"cannot grant unready egg creature")
	clock=maxi(int(j1.due),int(j2.due))+1
	var c1=inc.collect(p,first.slots[0],j1.id,j1.pet.birth6.uid);if not ck(c1.ok,"existing real incubator collection after explicit fixture clock"):print(c1);done();return
	p.assign(c1.profile);var c2=inc.collect(p,second.slots[0],j2.id,j2.pet.birth6.uid);if not ck(c2.ok,"one heart-earned native ready individual"):print(c2);done();return
	p.assign(c2.profile)
	ck(p.pets.size()==old.pets.size()+2 and not inc.collect(p,second.slots[0],j2.id,j2.pet.birth6.uid).ok and p.pets[j2.id].birth6.uid==j2.pet.birth6.uid and not m.ledger(p).is_empty(),"both unique original species candidates, no duplicate collection")
	if not ck(here_domain("3020") and at(S.target(3,false)) and logic.quest_confirm(p,world,writer).ok,"AUTHORED return to same original messenger F after actual exchange and opened original egg; original second reward"):print(world.state(),logic.status(p));done();return
	ck(H.inspect(p).record.phase==4 and H.inspect(p).packs==1 and H.inspect(p).record.grants["3778"].original_xp==750 and not logic.quest_confirm(p,world,writer).ok,"exact second task award once, separate authentic grant UID")
	if not ck(unpack() and H.inspect(p).hearts==8,"second exact package opens to five additional units without prior package replay"):done();return
	if not ck(here_domain("1000") and at(S.CITY),"authored second real NPC contact"):done();return
	var bear=logic.trade_quote(p,world,m,"2001219");if not ck(bear.ok and logic.trade_confirm(p,world,m,bear,writer).ok and opened("2001219") and H.inspect(p).hearts==6 and p.inventory.get("10402900")==1,"second exact original pack/species, actual separate two-heart debit"):done();return
	var cold=JSON.parse_string(JSON.stringify(p));ck(not m.ledger(cold).is_empty() and H.inspect(cold).hearts==6 and H.inspect(cold).counts.get("10402900")==1 and H.inspect(cold).started_by_egg.get("10401700")==1 and cold.gold==old.gold and cold.pets.size()==old.pets.size()+2,"cold JSON numeric semantics; paid and heart receipt conservation without real writes")
	var bad=cold.duplicate(true);bad.inventory[H.HEART]=7;ck(H.inspect(bad).is_empty() and m.ledger(bad).is_empty(),"unreceipted heart inflation fails closed")
	bad=cold.duplicate(true);bad[H.KEY].trades["1"].hatch_uid=j1.pet.birth6.uid;ck(m.ledger(bad).is_empty(),"cannot assign heart receipt to earlier paid body UID")
	bad=cold.duplicate(true);bad.inventory["2001219"]=1;ck(m.ledger(bad).is_empty(),"cannot duplicate spent original reward package")
	bad=cold.duplicate(true);bad[H.KEY].school=5;ck(H.inspect(bad).is_empty(),"wrong branch cannot inherit or manufacture passport")
	bad=cold.duplicate(true);bad[H.KEY].grants["3778"].original_xp=300;ck(H.inspect(bad).is_empty(),"invalid second reward source never becomes a third package")
	await ui_guard(old)
	ck(FileAccess.get_sha256(a["--old"])==hash_ and FileAccess.get_sha256(a["--low"])==low_hash and C.same_data(old,JSON.parse_string(FileAccess.get_file_as_string(a["--old"])).profile),"all copied prior real slot bytes unchanged")
	done()
func prior_unchanged(now:Dictionary,old:Dictionary)->bool:return not now.has(H.KEY) and H.inspect(now).hearts==0 and C.same_data(now,old)

func ui_guard(prior:Dictionary):
	# Actual task controls and right-click use window, using the already
	# proven authored floors and reject-only local callback. No real screen
	# capture or durable player write is implied by headless visual controls.
	if not ck(here_domain("3020"),"AUTHORED actual UI fixture original school domain"):return
	var ui=UIApp.new();ui.source=source.root;ui.profile=prior.duplicate(true);ui.world_view=world;root.add_child(ui)
	var jo=UIJournal.new();jo.world=world;jo.skin.root=source.root;jo.depot_writer=writer;root.add_child(jo)
	var pane=preload("res://quests/school_hearts/panel.gd").new();jo.add_child(pane);pane.setup(jo,ui);pane.rules.set_source(source,100)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(900,570);pane.open();await process_frame;await process_frame
	var before=ui.profile.duplicate(true);var calls=writes;allow=false
	ck(pane.win.visible and pane.body.text.contains("3858") and pane.act.disabled and not pane.nav.disabled and pane.win.size.x<=900 and pane.win.size.y<=570,"actual task panel 900×570 shows current original branch; direct action disabled before F")
	pane.quest_confirm();ck(writes==calls and C.same_data(ui.profile,before),"panel direct action without F cannot make a candidate write")
	var hook=func(dom,id,pos):pane.from_here(dom,id,pos)
	world.source_quest_requested.connect(hook);pane.nav.pressed.emit();steps();world.request_source_quest();await process_frame
	if ck(pane.win.visible and not pane.act.disabled and pane.rules.contact_witness.get("n")==S.target(3,true),"actual panel walks then original F grants only confirm permission"):
		pane.act.pressed.emit();await process_frame;ck(writes==calls+1 and C.same_data(ui.profile,before),"panel reject-only saver preserves prior candidate")
	world.source_quest_requested.disconnect(hook);pane.cancel();jo.free();ui.free()
	var box=preload("res://app/school_heart_pack_window.gd").new();root.add_child(box);var original=first_reward.duplicate(true);box.open(original,source.root,writer);var called=writes
	for i in range(500):
		if not box.action.disabled:break
		await create_timer(.02).timeout
	if ck(box.visible and not box.action.disabled and box.note.text.contains("5个蛋宠之心") and writes==called,"actual backpack pack popup reads original source asynchronously and confirms 5, no early use"):
		box.action.pressed.emit();await process_frame;ck(writes==called+1 and C.same_data(original,first_reward),"actual backpack right-click confirmation failed save preserves old package")
	box.queue_free()
