extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## One arithmetic path for ordinary XP rewards and externally verified pet feeds.
## Uses the current local book's XP per level and combat-stat increments, never
## the species birth rolls, Dao, stars or owner XP.
const R=preload("res://game/role_creation.gd")
static func preview(pet:Dictionary,earned:int,v:Dictionary,owner:Dictionary={})->Dictionary:
	if not R._exact_int(earned,0,1000000000) or not R._exact_int(pet.get("level"),1,100000) or not R._exact_int(pet.get("xp"),0,1000000000000 if owner.has(XPProgress.KEY) else 1000000000) or not pet.get("attrs") is Dictionary:return {"ok":false}
	for k in ["hp","atk"]:
		if not R._exact_int(pet.attrs.get(k),1,1000000000):return {"ok":false}
	if not R._exact_int(v.get("pet_level_xp"),1,10000) or not R._exact_int(v.get("pet_growth_atk"),0,300) or not R._exact_int(v.get("pet_growth_hp"),0,3000):return {"ok":false}
	if owner.has(XPProgress.KEY):
		var plan=XPProgress.preview(owner,"pet",int(pet.level),int(pet.xp),earned,int(v.pet_level_xp),250)
		if not plan.ok:return plan
		var new_hp=int(pet.attrs.hp)+int(plan.levels)*int(v.pet_growth_hp);var new_atk=int(pet.attrs.atk)+int(plan.levels)*int(v.pet_growth_atk)
		if new_hp>1000000000 or new_atk>1000000000:return {"ok":false}
		return {"ok":true,"earned":plan.accepted,"need":plan.need,"levels":plan.levels,"level":plan.level,"xp":plan.xp,"hp":new_hp,"atk":new_atk}
	var need=int(v.pet_level_xp);var total=int(pet.xp)+earned
	@warning_ignore("integer_division")
	var levels=total/need
	var level=int(pet.level)+levels;var hp=int(pet.attrs.hp)+levels*int(v.pet_growth_hp);var atk=int(pet.attrs.atk)+levels*int(v.pet_growth_atk)
	if level>100000 or hp>1000000000 or atk>1000000000:return {"ok":false}
	return {"ok":true,"earned":earned,"need":need,"levels":levels,"level":level,"xp":total%need,"hp":hp,"atk":atk}
static func gain(pet:Dictionary,earned:int,v:Dictionary,owner:Dictionary={})->Dictionary:
	var plan=preview(pet,earned,v,owner)
	if plan.ok:
		pet.level=plan.level;pet.xp=plan.xp;pet.attrs.hp=plan.hp;pet.attrs.atk=plan.atk
	return plan
