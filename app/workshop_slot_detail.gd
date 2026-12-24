extends RefCounted
## Original-style details for already loaded shop/workshop facts. No quote,
## no cost or effect inferred from a picture, no backing source scan at hover.
const Slot=preload("res://app/source_slot_button.gd")
const A=preload("res://game/addition_state.gd")
const Socket=preload("res://game/socket_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
static func button(host:Node,title:String,action:Callable)->Button:
	var b=Slot.new();host.add_child(b);b.text=title;b.pressed.connect(action);return b
static func line(title:String,value,tone:="normal")->Dictionary:return {"label":title,"value":str(value),"tone":tone}
static func paint(b,p:Dictionary,id:String,nm:String,row:Dictionary,quality=null,gems:Dictionary={})->void:
	if id=="":b.clear_slot();return
	var stats=""
	if quality!=null and quality.supports(id):stats=quality.statline(id)
	else:
		if row.has("unAttrPercentAdd_0"):stats=Gear.statline(row)
		elif row.has("pct") and row.has("stat") and row.stat in ["atk","def","spd"]:
			stats="%s +%d%% / +%d"%[{"atk":"攻击","def":"防御","spd":"敏捷"}[row.stat],int(row.pct),int(row.get("fixed",row.get("flat",0)))]
	var rows=[line("原货号",id,"muted"),line("背包数量",p.get("inventory",{}).get(id,0))]
	var req=int(row.get("level",row.get("usRequiredLevel",0)))
	if req>0:rows.append(line("等级","Lv."+str(req)))
	if row.has("quality_rank"):rows.append(line("原品质",row.quality_rank))
	if stats!="":rows.append(line("原属性",stats,"good"))
	var mark=A.record(p,id);var wear=A.durability_text(p,id,row)
	if wear!="":rows.append(line("剩余耐久",wear.trim_prefix("耐久 ")))
	if not mark.is_empty():
		rows.append(line("独立实物","#"+str(int(mark.uid))))
		if int(mark.get("rank",0))>0 or int(mark.get("points",0))>0:rows.append(line("追加","+%d · %d点"%[int(mark.rank),int(mark.points)]))
		if mark.has("socket"):
			rows.append(line("原孔数",mark.socket.holes))
			var items=[]
			for gem in A.socket_gems(mark):items.append(A.gem_name(gem)+("："+Socket.effect_text(gems[gem]) if gems.has(gem) else ""))
			rows.append(line("实际镶嵌","；".join(items) if not items.is_empty() else "空孔"))
		if mark.has("binding"):rows.append(line("绑定","待解除" if int(mark.binding.get("release_at",0))>0 else "已绑定","warn"))
		if mark.has("refine"):rows.append(line("精炼",str(int(mark.refine.rank))+"阶"))
		if mark.has("dragon"):rows.append(line("龙魂",str(int(mark.dragon.rank))+"阶"))
		if mark.has("soul"):rows.append(line("附灵","此UID独立原附灵"))
	if A.gem_id(id) and gems.has(id):rows.append(line("原效果",Socket.effect_text(gems[id]),"good"))
	if A.pack_rank(id)>0:rows.append(line("真实材料阶","+"+str(A.pack_rank(id))))
	b.bind_slot({"title":nm if nm!="" else id,"icon":b.icon,"rows":rows,"description":"仅查看已核原字段，实际工坊费用和材料以本次明确报价为准。"})
