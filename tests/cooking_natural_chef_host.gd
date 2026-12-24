extends "res://tests/cooking_officer_host.gd"
## Source REAL privately-generated egg-buyer save only; all mutations are on the isolated clone.
const Office=preload("res://game/pet_offices.gd")
const Chef=preload("res://game/cooking_office.gd")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-natural-chef-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated real direct-egg save clone"):finish();return
	var raw=FileAccess.get_file_as_bytes(seed);var sig=FileAccess.get_sha256(seed);var old=JSON.parse_string(raw.get_string_from_utf8()).profile;var key=""
	for k in old.pets:
		if old.pets[k].type_id=="200600" and old.pets[k].birth6.acquired.get("native_held")==true and old.pets[k].birth6.acquired.get("egg_item_id")=="10200600":key=k
	var partial=OS.get_cmdline_user_args().has("--after-flour")
	if not ck(key!="" and old.pets[key].level==51 and old.pets[key].total_stars==0 and not old.pets[key].deployed and old.wins==10 and ((not partial and old.gold==702 and not old.has(Office.KEY)) or (partial and old.gold==697 and old.get(Office.KEY,{}).get("roles",{}).get("130",{}).get("key","")==key and old.inventory.get("4240020",0)==1 and old.singleplayer_cooking.cuisine_xp["1"]==100)),"genuine retained hatch UID, fed Lv51 no body/no appointment/no original star"):finish();return
	var uid=old.pets[key].birth6.uid
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(raw);f.close()
	var v=FileAccess.open("user://rules.local.json",FileAccess.WRITE);v.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150}));v.close()
	if not ck(await start_seed(),"cold boot of isolated real slot"):finish();return
	if partial:
		var next=await kitchen()
		await dish(next,key,uid,seed,sig);return
	if not ck(click("幻兽官职"),"actual player world opens official appointments menu"):finish();return
	var m=ui.book.pet_offices;var pg=ui.body.find_child("PetOffices",true,false)
	var c=m.candidate(ui.profile,"130",key)
	if not ck(m.fresh() and pg!=null and pg.role_buttons.has("130") and not pg.role_buttons["130"].disabled and c.get("uid","")==uid and c.type=="200600" and c.stars==0,"source admits exact real chef without weak-name or avatar substitution"):finish();return
	pg.role_buttons["130"].pressed.emit();await process_frame
	if not ck(pg.pick_buttons.has(key),"actual owned individual listed on right"):finish();return
	var unchanged=FileAccess.get_sha256(SLOT)
	pg.pick_buttons[key].pressed.emit();pg.cancel.pressed.emit()
	if not ck(unchanged==FileAccess.get_sha256(SLOT) and not ui.profile.has(Office.KEY),"cancel appointment leaves real slot unchanged"):finish();return
	pg.pick_buttons[key].pressed.emit();pg.confirm.pressed.emit();await process_frame
	var appointed=disk().profile;var roles=appointed.get(Office.KEY,{}).get("roles",{})
	if not ck(roles.size()==1 and roles.get("130",{}).get("uid","")==uid and roles["130"].key==key and appointed.pets==old.pets and appointed.gold==old.gold and appointed.wins==old.wins and appointed.inventory==old.inventory,"genuine official appointed, no original pet/coins/items/win or deployment change"):finish();return
	if not ck(Chef.capture(appointed,m).is_empty() and int(m.effect("130",c,Office.cfg()).get("cook_bp",0))==0,"0 native or locally assessed stars do not yield 10-star bonus"):finish();return
	if not ck(click("返回地图") and choose_map("5topure05-01"),"actual switch to already available cave"):finish();return
	var k=await kitchen()
	if not ck(k!=null and k.loaded and select_recipe(k,1,"1001") and await go_to(k) and click("学习菜谱"),"walk to ordinary local practice stove and purchase native cuisine1 recipe"):finish();return
	var o=k.logic.offer(ui.profile,"1001");var pre=disk().profile
	if not ck(o.ok and o.recipe.cuisine==1 and pre.singleplayer_cooking.learned.has("1001") and pre.gold==old.gold-k.logic.settings.learn_fee,"recipe learning paid by player"):finish();return
	if not ck(click("开始烹饪"),"start the actual recipe with serving chef"):finish();return
	var paid=disk().profile;var job=paid.singleplayer_cooking.job
	if not ck(job.size()==8 and not job.has("chef_office") and job.id=="1001" and job.end-job.start==o.duration and paid.gold==pre.gold-o.cost and paid[Office.KEY]==appointed[Office.KEY],"no 10-star frozen boost, recipe and materials conserved"):finish();return
	if not ck(await await_finish(k) and click("出锅领取"),"actual same location elapsed cooking, one payout"):finish();return
	var endp=disk().profile;var l=endp.singleplayer_cooking;var base=pre.singleplayer_cooking;var stable=true
	for n in range(2,9):
		if l.cuisine_xp[str(n)]!=base.cuisine_xp[str(n)]:stable=false
	if not ck(stable and l.cuisine_xp["1"]==base.cuisine_xp["1"]+o.recipe.profession and l.profession_xp==base.profession_xp+o.recipe.profession and l.plates.is_empty() and endp.inventory.get("4240020",0)==1 and endp.pets==appointed.pets and endp.wins==old.wins and endp.xp==old.xp and not click("出锅领取"),"ordinary flour ingredient, not a perishable dish; only cuisine 1 changed, once"):finish();return
	await dish(k,key,uid,seed,sig)
func dish(k,key,uid,seed,sig):
	var before=disk().profile
	if not ck(k!=null and k.loaded and before.get(Office.KEY,{}).get("roles",{}).get("130",{}).get("uid","")==uid and before.singleplayer_cooking.plates.is_empty() and before.inventory.get("4240020",0)==1 and before.singleplayer_cooking.cuisine_xp["1"]==100 and before.singleplayer_cooking.cuisine_xp["8"]==0 and before.pets[key].total_stars==0 and Chef.capture(before,ui.book.pet_offices).is_empty(),"natural appointed 0-star chef, one actual flour and no effective benefit"):finish();return
	if not ck(select_recipe(k,8,"8005") and await go_to(k) and click("学习菜谱"),"same actual station buys the distinct native cuisine-8 shrimp recipe"):finish();return
	var offer=k.logic.offer(ui.profile,"8005");var learned=disk().profile
	if not ck(offer.ok and offer.recipe.product=="4251020" and offer.recipe.cuisine==8 and int(offer.held.get("4240020",0))==1 and int(offer.cost)==16 and learned.gold==before.gold-k.logic.settings.learn_fee,"held flour and exact 16-silver shortage, original cuisine and learned price"):finish();return
	if not ck(click("开始烹饪"),"begin actual second recipe"):finish();return
	var paid=disk().profile;var job=paid.singleplayer_cooking.job
	if not ck(job.size()==8 and not job.has("chef_office") and not paid.inventory.has("4240020") and paid.gold==learned.gold-offer.cost and job.end-job.start==offer.duration,"no early 10-star perk or duplicate ingredient, ordinary timer"):finish();return
	if not ck(await await_finish(k) and click("出锅领取") and not click("出锅领取"),"native dish real elapsed time and single payout"):finish();return
	var endp=disk().profile;var l=endp.singleplayer_cooking;var stable=true
	for n in range(1,8):
		if l.cuisine_xp[str(n)]!=before.singleplayer_cooking.cuisine_xp[str(n)]:stable=false
	if not ck(stable and l.cuisine_xp["8"]==140 and l.profession_xp==240 and l.plates.size()==1 and l.plates[0].expires==job.fresh_until and endp.inventory.get("4251020",0)==1 and endp[Office.KEY]==before[Office.KEY] and endp.pets==before.pets and endp.gold==paid.gold and endp.wins==before.wins and endp.xp==before.xp,"only cuisine 8 rises, ordinary expiry, roles, pets and hero unchanged"):finish();return
	k.close();await process_frame
	if not ck(await reload_host() and disk().profile[Office.KEY]==before[Office.KEY] and disk().profile.singleplayer_cooking==l and ui.book.pet_offices.candidate(ui.profile,"130",key).get("uid","")==uid and FileAccess.get_sha256(seed)==sig,"cold native appointment, both recipes and original source save untouched"):finish();return
	measures={"real_office":130,"type":"200600","uid":uid,"level":51,"stars":0,"deployed":false,"cuisines":l.cuisine_xp,"recipes":["1001","8005"],"elapsed_seconds_last":offer.duration,"last_material_silver":offer.cost,"ending_silver":endp.gold,"bonus_bp":0,"normal_expiry":true,"root_slot_unchanged":true,"location":ProjectSettings.globalize_path(SLOT)}
	finish()
