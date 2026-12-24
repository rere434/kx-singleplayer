extends "res://game/battle_medicine.gd"
const Catalog=preload("res://game/grocery_catalog.gd")
var catalog=Catalog.new()
func load_source(base:String,_override_path:String="")->bool:
	asset_root=base;why="";items.clear();config={}
	if not catalog.read(base):return _fault(catalog.why)
	for id in Catalog.POTIONS:
		var r=catalog.rows[id]
		if r.reason=="":items[id]=r.duplicate()
	return not items.is_empty()
func available(current_root:String,ordinary:bool)->bool:return ordinary and not items.is_empty() and catalog.current(current_root)
func _valid(p:Dictionary)->bool:
	if not super._valid(p):return false
	for id in Catalog.POTIONS:
		if not n(p.inventory.get(id,0),0,999999):return false
	return true
func eligible(_p:Dictionary)->bool:return false
func claim(_p:Dictionary,_root:String,_ordinary:bool,_cb:Callable)->Dictionary:return err("普通杂货药需买入，不计入首胜药囊。")
var living=preload("res://game/living_medicine_targets.gd").new()
const Graves=preload("res://game/grave_potions.gd")
func preview(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool)->Dictionary:
	if target.begins_with(living.PFX):return living.offer(self,p,sim,id,target,token,root,ordinary)
	if target.begins_with(Graves.PREFIX):return Graves.offer(self,p,sim,id,target,token,root,ordinary)
	return super.preview(p,sim,id,target,token,root,ordinary)
func use(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool,write:Callable)->Dictionary:
	if not catalog.current(root,true):return err("原表已改变，用药和回合未结算。")
	if target.begins_with(living.PFX):return living.execute(self,p,sim,id,target,token,root,ordinary,write)
	if target.begins_with(Graves.PREFIX):return Graves.execute(self,p,sim,id,target,token,root,ordinary,write)
	return super.use(p,sim,id,target,token,root,ordinary,write)
