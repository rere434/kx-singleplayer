extends "res://app/jewelry_shop_page.gd"
const R=preload("res://game/local_robe.gd")
var school=1
var choices:Dictionary={}
func _init():system=preload("res://game/robe_shop.gd").new()
func repair_counter_name()->String:return "服装商"
func vendor_text()->Dictionary:return {"policy":"user://robe_shop.local.json","title":"服装商 · 门派衣服","note":"仙隐城原服装商货架；本机按门派分栏，可阅六派，正式主角只购穿本派。","help":"选择门派预览四档衣服；买入、穿上是两步。未满级可以先购入本派服装。","status":"本派衣服增加原防御；可在背包锻造、镶嵌及修理。上身原造型未核，不更换。","caption":"原普通商店底板；分派标签为单机辅助。不是专属原店实拍。","shop_tip":"服装购买与穿脱说明"}
func setup(p:Dictionary,root_dir:String)->Dictionary:
	var role=R.Role.get_role(p);school=int(role.get("school_id",1))
	var r=super.setup(p,root_dir)
	var bar=HBoxContainer.new();bar.name="Schools";add_child(bar);move_child(bar,2);bar.alignment=BoxContainer.ALIGNMENT_CENTER
	for i in range(1,7):
		var b=action(bar,R.SCHOOLS[i],select_school.bind(i));b.name="School"+str(i);choices[i]=b
	select_school(school);return r
func shelf_ids()->Array:
	var out=[]
	for id in system.ids:
		if system.items[id].school==school:out.append(id)
	return out
func select_school(k:int):
	if k<1 or k>6:return
	system.cancel();discard_sale();token=0;school=k;var stock=shelf_ids();chosen="" if stock.is_empty() else stock[0];bag_selected=false
	for i in choices:choices[i].disabled=i==k
	refresh()
func slot_title(id:String)->String:return "上衣·"+str(system.items[id].school_name) if system.items.has(id) else "衣服"
func worn_id(_id:String)->String:return system.armor.worn(profile,"robe")
func comparison(id:String)->String:
	var old=worn_id(id);var item=system.items[id];var sex=["男女均可","限男性","限女性"][item.sex] if item.sex in [0,1,2] else "性别未核"
	return "%s · %s · %s"%[item.school_name,sex,"目前未穿门派衣" if old=="" else ("正穿"+system.armor.rows[old].name)]
func delta(_id:String)->String:return ""
func refresh():
	super.refresh()
	if system.items.has(chosen) and equip!=null and system.armor.role_issue(profile,chosen)!="":equip.disabled=true
