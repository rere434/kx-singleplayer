extends "res://tests/school_native_sword_host.gd"
var actual_rank=0
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grade="):actual_rank=int(a.trim_prefix("--grade="))
	if not ck(actual_rank in [1,12] and h.get_file().begins_with("kx-native-sword-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"copy of actual prior earned sword profile; original untouched"):done();return
	var p=disk().profile;var known=p.get("martial_lessons",{}).get("known",{})
	if not ck(p.created_role.school_id==1 and int(p.wins)==4 and int(known.get("100003",0))==actual_rank and int(known.get("100001",0))>=1 and int(known.get("100701",0))>=1,"actual genuine learned grade and original predecessor chain"):done();return
	if not ck(await start_host(),"cold actual source and legitimately trained profile"):done();return
	ui.home();var original=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_arena(),"actual original three-opponent runtime battle"):done();return
	var s=ui.sim;var u=s.units.hero1;var row=s._skill("100003")
	var original_mana=u.mp
	if not ck(row.rank==actual_rank and row.learned_sword and row.route_proof.actions.uHitCount=="3" and row.source_camera.strCameraTrack_0=="Camera21" and row.source_camera.strCameraTrack_2=="Camera20" and u.formation==0 and not s.act("100003","enemy2").ok and u.mp==original_mana,"original grade/source/camera and default without real current formation rejected, no MP cost"):done();return
	if not ck(action("飞仙剑阵　·　1 法力","100001","hero1") and u.formation>0 and await drive_to("hero1"),"actual legitimate source formation and following owner turn"):done();return
	var v=s.units.enemy2
	if not ck(v.hp>0,"actual original enemy alive before sword"):done();return
	var before=int(v.hp);var mp=int(u.mp);var other=int(s.units.enemy1.hp);var stage=ui.stage;var fx=stage.sk_fx
	var art_before=fx.issued_fx;var snd_before=fx.issued_sounds;var missing={"n":0};var cues={"n":0}
	fx.asset_missing.connect(func(id,field,key,_why):
		if id=="100003" and field=="strHitEffect" and key=="magic_100003_3":missing.n+=1)
	fx.action_cue.connect(func(id,ph,_code):
		if id=="100003" and ph=="hit":cues.n+=1)
	var hud=stage.get_node("BattleHUD")
	if not ck(click("法术") and click("御剑术　·　"+str(row.cost)+" 法力") and hud.chosen=="100003" and stage._target_at(stage._chest(v.id))==v.id,"actual learned grade menu and legitimate real enemy pointer"):done();return
	var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=stage._chest(v.id);stage._gui_input(mouse);ui.auto_t.stop()
	var loss=before-int(v.hp)
	if not ck(loss>0 and int(u.mp)==mp-int(row.cost) and int(s.units.enemy1.hp)==other,"one actual real selected HP result and true MP cost, other original enemy unchanged"):done();return
	var q=fx._queue.filter(func(x):return str(x.id)=="100003" and x.ph=="hit")
	var all_contacts=q.map(func(x):return x.impact.contacts.map(func(z):return z.id))
	var absolute_beats=q.map(func(x):return snappedf(float(x.time),.1))
	var expected_count=3 if v.hp>0 else 1
	var desired=[[v.id],[v.id],[v.id]] if expected_count==3 else [[v.id],[],[]]
	var caster=stage.actors.hero1
	if not ck(q.size()==3 and q.all(func(x):return int(x.level)==actual_rank) and absolute_beats==[1.,1.8,2.6] and all_contacts==desired and stage.toast.contains("原三拍 · 单次结算") and stage.toast.contains("无可用贴图") and stage.toast.contains("缺原音") and (actual_rank==1 or stage.toast.contains("12阶")),"actual original exact 3-beat source schedule directed only at single real recipient, early defeat prunes further contacts"):done();return
	if not ck(stage.loaded.hero1 and caster.action=="source:618" and str(caster.info().path).ends_with("/618.c3") and fx.issued_fx==art_before+1 and fx.active.any(func(x):return x.source_group=="magic_100003_1") and fx.issued_sounds==snd_before,"real native own sword actor action and actual original starting atlas only"):done();return
	await create_timer(1.12 if expected_count==1 else 2.73).timeout;ui.auto_t.stop()
	var tips=stage.tips.filter(func(t):return t.id==v.id and t.text=="−%d"%loss)
	if not ck(tips.size()==1 and missing.n==expected_count and fx.issued_fx==art_before+1 and fx.issued_sounds==snd_before and int(v.hp)==before-loss,"one actual HP result popup only; exact native missing hit lookup count, no invented material or sound"):done();return
	evidence={"actual_grade":actual_rank,"actual_source_body":caster.unit_id,"actual_cast_clip":str(caster.info().path),"target":v.id,"target_source":v.source_appearance,"before":before,"after":int(v.hp),"actual_single_damage":loss,"actual_mp":row.cost,"real_source_beats":absolute_beats,"actual_contacts":all_contacts,"missing_native_hit_lookup":missing.n,"actual_start_fx":fx.issued_fx-art_before,"actual_popup_count":tips.size(),"source_camera_declared":row.source_camera,"actual_wins":p.wins,"actual_silver":p.gold,"toast":stage.toast}
	ck(await return_noaward(original),"actual genuine no-award battle does not modify legitimate formal save")
	done()
