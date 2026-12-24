extends RefCounted
## Never expose the white training-only counterpart. An owned exceptional piece
## has both a native same-tier reciprocal exchange and an established base line.
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Policy=preload("res://game/equipment_convert_policy.gd")
static func ring_permitted(id:String)->bool:
	return id.left(3)!="141" or Policy.read().get("allow_native_ring_variant",false)
static func build(grades,goods:Dictionary,regular:Dictionary,advanced:Dictionary)->Dictionary:
	var levels={};var highs={};var of={};var ambiguous={}
	for id in grades.converted:
		var r=grades.converted[id];var src=str(r.get("paired_original",""))
		if src=="" or of.has(src):ambiguous[src]=true;continue
		of[src]=id
		var ring=id.left(3)=="141";var pc="unAttrPercentAdd_"+("4" if ring else "1");var fv="unAttrValueAdd_"+("7" if ring else "1")
		goods[id]={"id":id,"name":r.szName,"level":int(r.usRequiredLevel),"price":int(r.uPrice),"slot":r.slot,"kind":"accessory","stat":"spd" if ring else "mp","pct":int(r[pc]),"fixed":int(r[fv]),"quality_rank":4}
	for src in of:
		var next=str(advanced.get(src,regular.get(src,"")))
		if ambiguous.has(src) or ambiguous.has(next) or not of.has(next) or not goods.has(src) or not goods.has(next):continue
		var id=str(of[src]);var dest=str(of[next])
		var a=grades.converted[id];var b=grades.converted[dest];var x=goods[id];var y=goods[dest]
		if x.slot!=y.slot or x.stat!=y.stat or id.left(3)!=dest.left(3) or a.quality_rank!=4 or b.quality_rank!=4 or x.level!=goods[src].level or y.level!=goods[next].level or x.level>=y.level or not Scope.increasing_price(int(x.price),int(y.price),int(y.level)) or x.pct>y.pct or x.fixed>y.fixed or (x.pct==y.pct and x.fixed==y.fixed):continue
		var permitted=["uID","szName","usRequiredLevel","uPrice","uAmountLimit","paired_original"]
		permitted.append("unAttrPercentAdd_"+("4" if x.stat=="spd" else "1"));permitted.append("unAttrValueAdd_"+("7" if x.stat=="spd" else "1"))
		var identical=a.size()==b.size() and int(y.quality_rank)==4 and int(b.uAmountLimit)>=int(a.uAmountLimit)
		for k in a:
			if k not in permitted and a[k]!=b.get(k):identical=false;break
		if not identical:continue
		levels[id]=dest
		if advanced.has(src):highs[id]=true
	return {"levels":levels,"advanced":highs}
