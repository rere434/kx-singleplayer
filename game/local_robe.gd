extends "res://game/local_armor.gd"
## Ordinary clothing, not cash cosmetic coats or character-creation starter model candidates.
const Role=preload("res://game/role_creation.gd")
const SCHOOLS=["","蜀山","蓬莱","修罗","禅宗","望月","罗刹"]
func merchant()->Array:return ["[Shop2]","3","服装商",24]
func categories()->Dictionary:
	var result={}
	for k in range(1,7):result[str(130+k)]=[SCHOOLS[k]+"派衣服","robe","def"]
	return result
func load_local(base:String)->bool:
	if not super.load_local(base):return false
	# 5670 has four rows per class. Do not silently hide the 21st entry on a different shelf.
	var n=[0,0,0,0,0,0,0]
	for row in rows.values():n[row.school]+=1
	for k in range(1,7):
		if n[k]!=4:return fail("服装货架不符合六派各四件的已核版本。")
	return true
func supported_slots()->Array:return ["robe"]
func extra_columns()->Array:return ["strTypeDesc"]
func accepted_restrictions()->Array:return ["ucRequiredProfession","ucRequiredSex"]
func check_row(row:Dictionary,fields:PackedStringArray,col:Dictionary)->void:
	var k=int(str(row.id).left(3))-130
	row.school=k;row.school_name=SCHOOLS[k];row.sex=-1
	if fields[col.ucRequiredProfession]!=str(k) or fields[col.strTypeDesc]!="衣服" or fields[col.ucRequiredSex] not in ["0","1","2"]:
		row.reason="仅陈列：门派、性别或服装部位与原分类不一致。"
	else:row.sex=int(fields[col.ucRequiredSex])
func role_issue(p:Dictionary,id:String)->String:
	if not rows.has(id):return "本机没有这件衣服。"
	var r=Role.get_role(p);var item=rows[id]
	if r.is_empty():return "需用正式建角档确认门派；旧演示档只可浏览。"
	if int(r.school_id)!=item.school:return "仅"+str(item.school_name)+"可购穿；当前角色不属于该派。"
	var sex=1 if int(r.leader)==1 else 2
	if item.sex!=0 and item.sex!=sex:return "此件的原表性别限制与角色不符。"
	var loadout=p.get(KEY,{})
	if not loadout is Dictionary:return "衣物槽资料异常；未改档。"
	if loadout.has("robe"):
		var old=loadout.robe
		if not old is String or not row_current(old) or rows[old].reason!="" or not held(p,old) or rows[old].school!=int(r.school_id) or rows[old].sex not in [0,sex] or not uint_ok(p.get("level"),9999) or p.level<rows[old].usRequiredLevel:return "现有衣物槽记录失效，不能启用或覆盖。"
	return ""
