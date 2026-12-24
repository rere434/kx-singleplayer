extends RefCounted
## Non-combat officer read-through. Only the existing real appointment service
## and current native rows can authorize a bonus; no item, pet or star is issued.
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
var model
var loaded_root=""
func proof(root:String,p:Dictionary,id:String,ledger=null)->Dictionary:
	var records=Office.records(p)
	if records.is_empty() or not records.roles.has(id):return {}
	var cfg=Office.cfg()
	if cfg.is_empty() or not cfg.enabled:return {}
	if model==null or loaded_root!=root:
		var b=ledger
		if b==null:
			b=Birth.new()
			if not b.open(root).ok:return {}
		var test=Office.new()
		if not test.load_original(root,b):return {}
		model=test;loaded_root=root
	return model.reviewed_effect(p,id)
func sphere(root:String,p:Dictionary,body:String,accepted:int,ledger=null)->Dictionary:
	var cfg=Office.cfg()
	if cfg.is_empty() or not cfg.enabled or cfg.ball_return_scope=="off" or (cfg.ball_return_scope=="person_only" and body not in ["hero","breeder"]):return {}
	var e=proof(root,p,"101",ledger)
	if e.is_empty() or int(e.ball_return_bp)<=0:return {}
	return {"uid":e.uid,"role":"101","basis":accepted,"bp":int(e.ball_return_bp),"extra":ball_extra(accepted,int(e.ball_return_bp),cfg.ball_return_rounding),"body":body}
static func ball_extra(accepted:int,bp:int,mode:String)->int:
	return maxi(0,Civil.rounded(float(accepted)*float(bp)/10000.,mode))
func forage(root:String,p:Dictionary,material:String,alchemy)->Dictionary:
	var cfg=Office.cfg()
	if cfg.is_empty() or not cfg.enabled or cfg.herb_quality_mode=="off":return {"id":material}
	var e=proof(root,p,"105")
	if e.is_empty() or int(e.herb_quality)<1:return {"id":material}
	var desired=quality_id(material,int(e.herb_quality),cfg.herb_quality_index)
	var r={"id":material,"uid":e.uid,"quality":int(e.herb_quality),"requested":material,"mode":cfg.herb_quality_index}
	if desired==material:return r
	var facts=alchemy.HERBS
	if desired.is_empty() or not facts.has(material) or not facts.has(desired) or facts[material]!=facts[desired] or not alchemy.verified_herbs.has(desired) or not alchemy.herb_gate(p,desired,false).ok:
		r.note="百草品质对应的本机原药材/可用原方未核；保留当前所选药材。";return r
	r.id=desired;r.note="百草本机品质对应药材 "+desired+"，同种原材料不同品质。"
	return r
static func quality_id(material:String,quality:int,index:String)->String:
	if not material.is_valid_int() or material.length()!=7 or not index in ["zero_based","one_based"] or quality<1 or quality>10:return ""
	var suffix=quality-1 if index=="zero_based" else quality
	if suffix>9:return ""
	return material.left(material.length()-1)+str(maxi(int(material.right(1)),suffix))
func quality_recipe(root:String,p:Dictionary,id:String,alchemy)->Dictionary:
	if not alchemy.recipes.has(id):return {}
	var book=alchemy.recipes;var current=book[id]
	var out={"id":id,"product":current.product}
	var cfg=Office.cfg()
	if cfg.is_empty() or not cfg.enabled or cfg.alchemy_quality_mode=="off" or current.stat=="permanent_point":return out
	var e=proof(root,p,"131")
	if e.is_empty() or int(e.alchemy_quality)<=int(current.medicine_level):return out
	var aim=int(e.alchemy_quality);out.uid=e.uid;out.quality=aim
	var best=int(current.medicine_level);var picked=id;var ids=book.keys();ids.sort()
	for k in ids:
		var q=book[k]
		# Only independently source-admitted grades of this exact five-digit
		# prescription family, same effect stat and actually unlocked cauldron.
		# No inference from item numerical adjacency, no new higher-tier skill.
		if k.left(3)!=id.left(3) or q.stat!=current.stat or q.medicine_level<=best or q.medicine_level>aim or not alchemy.grade_gate(p,k).ok:continue
		best=q.medicine_level;picked=k
	if picked==id:
		out.note="炼丹军师本机品质%d，当前已核同族更高品原方未解锁；保留原方产出。"%aim
		return out
	out.id=picked;out.product=book[picked].product;out.note="炼丹军师本机品质%d；按现已解锁同族原方取得「%s」×1。只消耗已确认基础方材料。"%[aim,book[picked].name]
	return out
