extends "res://tests/beginner_routes.gd"
const Guide=preload("res://app/arrival_guide.gd")
class Holder extends Node:
	var source="";var profile={};var journey;var world_view;var screen="world";var training=false;var block_save=false
	const SLOT="test-only"
	func _init():journey=self
	func can_enter(_id):return true
	func select_world_map(id):return world_view.switch_map(id)
	func capture_world():pass
	func capture_page(_i):pass
func finish_()->void:
	if is_instance_valid(ui_):ui_.free()
	print("ARRIVAL_CITY_AUTHORED_FIXTURE ",JSON.stringify({"passed":checks,"failed":failures,"notes":notes}));quit(0 if failures.is_empty() else 1)
func run()->void:
	base=OS.get_environment("KX_ROUTES_FIXTURE").simplify_path()
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-route-fixture-") or not DirAccess.get_files_at(base).is_empty():quit(3);return
	var src_text=setup_sample();DirAccess.copy_absolute(base.path_join("map/map/centercity03.dmap"),base.path_join("map/map/bamboo.dmap"))
	var a=Holder.new();ui_=a;root.add_child(a);a.source=base;a.profile={"level":1,"wins":0,"gold":32,"xp":12,"created_role":{"version":1,"school_id":1,"leader":0,"name":"QA","avatar":"player_0001","starter_type":"402700"}}
	var w=World.new();a.add_child(w);w.size=Vector2(900,590);w.set_avatar_enabled(false);a.world_view=w
	if not step_(w.setup(base,"bamboo"),"hand-authored source root + separate starting map"):finish_();return
	var j=Host.new();w.add_child(j);j.story_writer=save_qa;j.setup(base,a.profile,w);w.source_quest_requested.connect(j.show_newplayer_here)
	var g=Guide.new();w.add_child(g);g.setup(a,w,j);g.open()
	var t=Time.get_ticks_msec()+45000
	while (not j.newplayer.loaded or g.go.disabled) and Time.get_ticks_msec()<t:await process_frame
	g.refresh()
	if not step_(not g.go.disabled and w.state().map=="bamboo","full-source fixture only: proof available with original-ID tagged authored grid/POI; no automatic movement"):notes.append(g.source_note.text);finish_();return
	var policy="user://interaction_policy.local.json";var pf=FileAccess.open(policy,FileAccess.WRITE);pf.store_string('{"confirm_ordinary":true}');pf.close()
	var original=w.save_state();g.go.pressed.emit();check(g.confirm_box.visible and w.save_state()==original,"opt-in first click asks, no move")
	g.confirm_box.get_cancel_button().pressed.emit();g.confirm_box.canceled.emit();g.confirm_box.hide();g.travel();check(w.save_state()==original and a.profile.xp==12,"cancel preserves previous world")
	g.request_city();a.profile=a.profile.duplicate(true);g.travel();check(w.save_state()==original,"stale change of character reference invalidates confirmation");a.profile=g.p;g.confirm_box.hide()
	DirAccess.remove_absolute(policy);g.go.pressed.emit()
	if not step_(w.state().map=="centercity03" and j.newplayer.route_pending and not g.win.visible and not g.confirm_box.visible and not a.profile.has(Receipt.KEY),"single explicit action enters authored city, queues path not NPC receipt"):notes.append(g.say.text);finish_();return
	press_f(w);check(not j.page.visible,"no remote F handin")
	for i in 500:
		if w.state().steps_left==0:break
		w._process(.04)
	if not step_(w.state().cell==[4,1] and w.can_talk_source_quest(),"reached verified authored target, not old website coordinates"):finish_();return
	press_f(w);check(j.page.visible and not j.newplayer.confirm.disabled,"actual F enables journal receipt")
	j.story_writer=bad_write;j.newplayer.confirm.pressed.emit();check(not a.profile.has(Receipt.KEY),"failed disk action pays nothing")
	j.story_writer=save_qa;j.newplayer.confirm.pressed.emit();check(a.profile.has(Receipt.KEY) and a.profile.xp==12 and a.profile.gold==32,"explicit in-person visit only, no original prize")
	j.page.hide();g.open();g.refresh();check(g.go.disabled and g.source_note.text.contains("已经当面走访"),"one record only; preserve progress after reopening")
	a.profile.erase(Receipt.KEY);g.close();w.switch_map("bamboo");g.open();g.refresh();pf=FileAccess.open(policy,FileAccess.WRITE);pf.store_string('{"confirm_ordinary":true}');pf.close();g.request_city();put("ini/MapFlagNPC.ini","[1744]\nMapID=1000\nPos=4,2\nTips=引路仙子\n");g.travel()
	check(w.state().map=="bamboo" and not a.profile.has(Receipt.KEY),"actual changed POI file between ask and confirmation: no travel / receipt")
	notes.append({"fixture_only":true,"start":original.map,"destination":"centercity03","npc":"1744","cell":[4,1],"xp":a.profile.xp,"gold":a.profile.gold});finish_()
