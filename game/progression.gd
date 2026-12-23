extends RefCounted
## Save-compatible state. All decisions stay local, previews never mutate.
var book
func setup(rules): book=rules; return self
func _pet(name_:String,type_id:String,lv:int,hp:int,atk:int,def:int,spd:int,deployed:bool)->Dictionary:
	return {"name":name_,"type_id":type_id,"level":lv,"xp":0,"attrs":{"hp":hp,"atk":atk,"def":def,"spd":spd},"deployed":deployed}
func _feed()->Dictionary: return _pet("火云老道·副宠","200110",1,1060,216,84,138,false)
func new_profile()->Dictionary:
	return {"version":1,"gold":0,"xp":0,"wins":0,"level":int(book.values.hero_initial_level),"inventory":{},"equipped":"","pets":{"pet1":_pet("火云老道","200110",1,1020,196,88,138,true),"pet2":_pet("BOSS树妖","311700",1,1060,176,96,120,true),"feed1":_feed()},"claimed":[]}
func claim_reward(p:Dictionary,res:Dictionary)->Dictionary:
	if res.get("result")!="win" or str(res.get("battle_id","")).is_empty(): return {"ok":false,"message":"仅可领取已胜利的战斗奖励。"}
	var receipt=str(res.battle_id)
	if receipt in p.claimed: return {"ok":false,"message":"本场奖励已发放。"}
	var v=book.values
	p.claimed.append(receipt);p.wins+=1;p.gold+=v.reward_gold;p.xp+=v.reward_xp
	while p.xp>=v.level_xp:p.xp-=v.level_xp;p.level+=1
	for key in p.pets:
		var pet=p.pets[key]
		if not pet.deployed:continue
		pet.xp+=v.pet_xp
		while pet.xp>=v.pet_level_xp:
			pet.xp-=v.pet_level_xp;pet.level+=1;pet.attrs.atk+=v.pet_growth_atk;pet.attrs.hp+=v.pet_growth_hp
	var item:String=v.reward_item
	p.inventory[item]=int(p.inventory.get(item,0))+1
	if v.reward_feed and not p.pets.has("feed1"):p.pets.feed1=_feed()
	return {"ok":true,"gold":v.reward_gold,"xp":v.reward_xp,"item_id":item,"message":"银两 +%d · 角色经验 +%d · 出阵幻兽经验 +%d · %s ×1"%[v.reward_gold,v.reward_xp,v.pet_xp,book.catalog.items[item].szName]}
func equip(p:Dictionary,item_id:String)->Dictionary:
	if not book.catalog.items.has(item_id) or int(p.inventory.get(item_id,0))<1: return {"ok":false,"message":"背包没有这件装备。"}
	var item=book.catalog.items[item_id]
	if int(p.level)<int(item.usRequiredLevel):return {"ok":false,"message":"未达装备要求等级。"}
	p.equipped=item_id
	return {"ok":true,"message":"主角已装备 "+str(item.szName)}
func fusion_preview(p:Dictionary,main_id:String="pet1",sub_id:String="feed1")->Dictionary:
	if main_id==sub_id or not p.pets.has(main_id) or not p.pets.has(sub_id):return {"ok":false,"message":"请选择两只不同的现有幻兽。"}
	var main=p.pets[main_id];var sub=p.pets[sub_id]
	if sub.deployed:return {"ok":false,"message":"出阵幻兽受保护，不能作为副宠。"}
	var before:Dictionary=main.attrs.duplicate(true);var after:Dictionary=before.duplicate(true);var gains={};var total:=0
	for key in before:
		var delta:=maxf(0.0,float(sub.attrs[key])-float(before[key]))
		var raw:float=delta*book.values.fusion_rate
		if book.values.fusion_formula=="diminishing":raw/=1.0+delta/float(book.values.fusion_curve_scale)
		var g:=floori(raw)
		if book.values.fusion_rounding=="nearest":g=roundi(raw)
		if book.values.fusion_rounding=="ceil":g=ceili(raw)
		g=mini(g,int(delta));after[key]=int(before[key])+g;gains[key]=g;total+=g
	return {"ok":total>0,"message": ("可融合："+sub.name+" → "+main.name) if total>0 else "没有可提升属性，不消耗副宠。","before":before,"after":after,"gains":gains,"rate":book.values.fusion_rate,"formula":book.values.fusion_formula,"will_consume":book.values.fusion_consume}
func fuse(p:Dictionary,main_id:String="pet1",sub_id:String="feed1")->Dictionary:
	var preview:=fusion_preview(p,main_id,sub_id)
	if not preview.ok:return preview
	p.pets[main_id].attrs=preview.after.duplicate(true)
	if book.values.fusion_consume:p.pets.erase(sub_id)
	preview.message="融合完成，数值已写入主宠。"+("副宠已消耗。" if book.values.fusion_consume else "副宠已保留。")
	return preview
