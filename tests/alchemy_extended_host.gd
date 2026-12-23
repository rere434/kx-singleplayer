extends "res://tests/herb_forage_host.gd"
const Alchemy=preload("res://game/alchemy.gd")
const Med=preload("res://game/battle_medicine.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const M40_IDS=["10001","10002","10003","10004","10005","10006","10101","10102","10103","10104","10105","10301","10302","10303"]
var rounds=[]
var crafts=[]
var effects=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("ALCHEMY_EXTENDED_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures,"production":crafts,"effects":effects}));quit(0 if failures.is_empty() else 1)
func alchemy_page():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("药鼎 · 炼丹"):return null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "model" in n and "recipe_scroll" in n:return n
	return null
func close_alchemy()->bool:return click("返回背包") and click("返回探索")
func paid_action(pg,action:String,confirm_btn:String,lock_test:bool)->bool:
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click(action) and pg.confirm.visible and click("取消") and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw,"actual preview/cancel "+action):return false
	if lock_test:
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(click(action) and DirAccess.make_dir_absolute(lock)==OK,"actual isolated lock for "+action):return false
		var clicked=click(confirm_btn);DirAccess.remove_absolute(lock)
		if not ck(clicked and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw and pg.status.text.contains("存档失败"),"actual failed write unchanged for "+action):return false
	return ck(click(action) and pg.token!=0 and click(confirm_btn) and not click(confirm_btn),"one actual "+action+" confirmation")
func one_recipe(pg,id:String,gathered:bool)->bool:
	var btn=pg.choices[id]
	pg.recipe_scroll.ensure_control_visible(btn);btn.pressed.emit();await process_frame
	var rec=pg.model.recipes[id]
	var before=ui.profile.duplicate(true)
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg.selected==id and pg.count.text.contains("官网丹药") and pg.count.text.contains(str(rec.grade)),"real source selection/grades "+id):return false
	if not gathered:
		var old_count=pg.model.remaining(before);var fee=pg.model.fee(id)
		if not paid_action(pg,"委托采药","确认委托",id in ["10006","11802","11805"]):return false
		if not ck(ui.profile.gold==before.gold-fee and pg.model.remaining(ui.profile)==old_count-1,"earned one commission/fee "+id):return false
		for mat in rec.ingredients:
			var expected=int(before.inventory.get(mat,0))+(rec.ingredients.count(mat) if Alchemy.HERBS.has(mat) else 0)
			if not ck(int(ui.profile.inventory.get(mat,0))==expected,"exact material/precursor not gifted "+id+"/"+mat):return false
	else:
		if not ck(Compare.same_data(ui.profile,before) and FileAccess.get_file_as_bytes(SLOT)==raw,"gathered material no commission"):return false
	before=ui.profile.duplicate(true)
	if not paid_action(pg,"开炉炼制","确认炼制",id in ["10006","11802","11805"]):return false
	var expected=before.duplicate(true)
	for mat in rec.ingredients:
		var rem=int(expected.inventory[mat])-1
		if rem==0:expected.inventory.erase(mat)
		else:expected.inventory[mat]=rem
	expected.inventory[rec.product]=int(expected.inventory.get(rec.product,0))+1
	if not ck(Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"atomic exact original recipe all consumed, actual one raw product "+id):return false
	crafts.append({"id":id,"product":rec.product,"grade":rec.grade,"source_ingredients":rec.ingredients,"gathered":gathered,"gold":ui.profile.gold})
	return true
func gather(id:String)->bool:
	var g=await open_forage(id)
	if not ck(g!=null and g.plan.phase=="ready" and not g.plan.native_site and not g.can_start(),"actual local practice field for higher herb "+id):return false
	if not ck(await approach(g),"really walk to high ingredient "+id):return false
	var before=ui.profile.duplicate(true);var pos=g.plan.site.cell
	if not ck(click("开始采药战") and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and await auto_win(),"actual higher herb battle, original actors "+id):return false
	if not ck(ui.profile.inventory.get(id,0)==1 and ui.profile.gold==before.gold-4 and ui.profile.wins==before.wins and ui.profile.claimed==before.claimed,"real exact herb/fee, no ordinary payout"):return false
	var raw=FileAccess.get_file_as_bytes(SLOT);ui.refresh_battle()
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw,"repeated refresh cannot duplicate the earned harvest"):return false
	if not ck(click("返回地图"),"return to real map after the unique harvest"):return false
	if not ck(await reload_host(),"actual cold source and slot restart after harvest"):return false
	g=await open_forage(id)
	if not ck(g!=null and g.plan.site.cell==pos and g.plan.check_harvest(ui.profile).message.contains("恢复") and not g.can_start(),"higher herb actual separate cooldown survives restart"):return false
	g.close();await process_frame
	measures[id]={"cell":[pos.x,pos.y],"silver":ui.profile.gold};return true
func use_high(id:String)->bool:
	if not ck(click("进入斗法") and ui.sim.result=="","actual new ordinary combat "+id):return false
	var steps=0;var actor="";var from=0;var top=0;var stat=Med.FACTS[id][1];var sent_spell=false
	while ui.sim.result=="" and steps<120:
		steps+=1
		var who=ui.sim.actor;var u:Dictionary=ui.sim.units[who]
		if who in ["hero1","hero2"] and u.hp>0 and int(u.get("sleep",0))==0 and int(u.get("bind",0))==0:
			if u[stat]<u["max_"+stat]:actor=who;from=int(u[stat]);top=int(u["max_"+stat]);break
			if stat=="mp" and not sent_spell:
				for action in ui.sim.actions():
					var targets=ui.sim.targets(action.id)
					if action.enabled and action.cost>0 and not targets.is_empty():
						var r=ui.sim.act(action.id,targets[0])
						if r.ok:ui.handle_turn(r);sent_spell=true;break
				if sent_spell:continue
		if who.begins_with("enemy"):ui.handle_turn(ui.sim.auto_step())
		else:
			# Let real enemies hit while allies defend, never edit stats or fabricate damage.
			var def=ui.sim.act("defend",who)
			if def.ok:ui.handle_turn(def)
			else:ui.handle_turn(ui.sim.auto_step())
		await process_frame
	if not ck(actor!="" and from<top and (stat!="mp" or sent_spell),"actual damage/mana expenditure before medicine "+id):return false
	var hud=ui.stage.get_node("BattleHUD");var bridge=hud.get_node("BattleMedicine");hud.execution_until=0;hud._process(.001)
	if not ck(click("辅助") and click("道具　·　随身药囊"),"actual medicine overlay "+id):return false
	var idx=-1
	for i in bridge.rows.item_count:
		if bridge.rows.get_item_metadata(i)==id:idx=i;break
	if not ck(idx>=0 and bridge.window.visible,"actual owned advanced recipe appears in usable list "+id):return false
	bridge.rows.select(idx);bridge.rows.item_selected.emit(idx)
	var raw=FileAccess.get_file_as_bytes(SLOT);var before=ui.profile.duplicate(true);var tok=bridge.key
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(not bridge.use_btn.disabled and DirAccess.make_dir_absolute(lock)==OK,"actual high medicine preview and write lock"):return false
	bridge.use_btn.pressed.emit();DirAccess.remove_absolute(lock)
	if not ck(ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw and ui.sim.units[actor][stat]==from and bridge.key==tok,"failed high use leaves HP/MP, inventory and turn"):return false
	bridge.use_btn.pressed.emit()
	if not ck(ui.sim.units[actor][stat]==mini(top,from+Med.FACTS[id][2]) and not ui.profile.inventory.has(id) and not disk().profile.inventory.has(id) and disk().profile.singleplayer_medicine.last_turn==tok and not disk().profile.singleplayer_medicine.kit,"actual high item spent once/durable, restored correct capped value"):return false
	effects.append({"item":id,"actor":actor,"stat":stat,"nominal":Med.FACTS[id][2],"actual":[from,int(ui.sim.units[actor][stat])]})
	return click("返回地图") and await reload_host()
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-alchemy-extended-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"actual fresh isolated account"):finish();return
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"no gift or edited profile"):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==79 and pg.model.verified_herbs.size()==199 and pg.model.current_grade(ui.profile)==2,"old two grades and 79 verified source recipes visible"):finish();return
	pg.choices["10006"].pressed.emit();var initial=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("委托采药") and pg.token==0 and pg.status.text.contains("还需6") and FileAccess.get_file_as_bytes(SLOT)==initial and close_alchemy(),"no free highest tier before real six wins"):finish();return
	# 13 ordinary receipts fund 13 exact commissions; the third HP recipe is physically gathered.
	for i in range(1,14):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual ordinary win "+str(i)):finish();return
		if i==1 or i==6:print("ALCHEMY_EARNED ",i," gold=",ui.profile.gold)
	if not ck(choose_map("5topure05-01"),"complete source cave"):finish();return
	for id in ["4135103","4136303"]:
		if not await gather(id):finish();return
	if not ck(measures["4135103"].cell!=measures["4136303"].cell,"two new higher herb locations separated"):finish();return
	pg=alchemy_page()
	if not ck(pg!=null and pg.model.current_grade(ui.profile)==9 and pg.model.remaining(ui.profile)==13,"earned actual level-nine borrow access"):finish();return
	var start_gold=int(ui.profile.gold)
	var loot=ui.profile.inventory.duplicate(true)
	for key in Alchemy.HERBS:loot.erase(key)
	var fees=0
	for id in M40_IDS:
		if id!="10003":fees+=pg.model.fee(id)
		if not await one_recipe(pg,id,id=="10003"):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and int(ui.profile.singleplayer_alchemy.commissions)==13 and ui.profile.gold==start_gold-fees and ui.profile.inventory.size()==loot.size()+3 and ui.profile.inventory.get("1100005",0)==1 and ui.profile.inventory.get("1100010",0)==1 and ui.profile.inventory.get("1100016",0)==1,"complete all 14 recipes in real backpack, only three final product leaves"):finish();return
	measures["silver"]=ui.profile.gold;measures["ordinary_wins"]=ui.profile.wins;measures["commission_fees"]=fees
	var old=ui.profile.duplicate(true)
	if not ck(close_alchemy() and await reload_host() and Compare.same_data(old,ui.profile),"all final pills/gold/commission receipts cold"):finish();return
	if not ck(click("捕兽与出征"),"actual owned pet care entry"):finish();return
	var cap=page()
	for i in cap.pet_picker.item_count:
		if cap.pet_picker.get_item_metadata(i)=="starter":cap.pet_picker.select(i);cap.pet_picker.item_selected.emit(i);break
	var loyalty=int(ui.profile.pets.starter.loyalty)
	if not ck(cap.picked_pet=="starter" and not cap.care_button.disabled,"actual starter selected"):finish();return
	cap.care_button.pressed.emit();var w=cap.care_popup;old=ui.profile.duplicate(true)
	if not ck(w!=null and not w.use["1100016"].disabled,"actual crafted final loyalty pill usable"):finish();return
	w.use["1100016"].pressed.emit();w.approve.pressed.emit()
	if not ck(ui.profile.gold==old.gold and not ui.profile.inventory.has("1100016") and ui.profile.pets.starter.loyalty==mini(100,loyalty+30) and Compare.same_data(ui.profile.pets.starter.birth6,old.pets.starter.birth6),"real own pet loyalty restored without buying another item, unchanged birth and gold"):finish();return
	effects.append({"item":"1100016","actual":[loyalty,ui.profile.pets.starter.loyalty]})
	w.close();await process_frame
	if not ck(click("返回探索") and await reload_host() and not ui.profile.inventory.has("1100016"),"crafted loyalty use cold"):finish();return
	for id in ["1100005","1100010"]:
		if not await use_high(id):finish();return
	ck(ui.profile.gold==measures.silver and ui.profile.wins==13 and Compare.same_data(ui.profile.inventory,loot) and int(ui.profile.singleplayer_alchemy.commissions)==13,"all real craft leaves consumed, no free or repeat rewards")
	finish()
