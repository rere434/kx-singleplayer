extends RefCounted
## Pure UI policy. Only the explicit, verified quote operation may remove a
## redundant confirmation. All actual payment/consume work stays in its
## own existing source proof, snapshot, quote token, writer and commit.
const Interaction=preload("res://app/interaction_policy.gd")
static func direct(domain:String,q:Dictionary,resolved_policy:Dictionary={})->bool:
	if q.get("ok")!=true or not q.has("token"):return false
	var op=str(q.get("op",""));var key="";var tags=["ordinary_buy"]
	match domain:
		"addition":
			if op not in ["buy","open"]:return false
			var rank=int(q.get("material_rank",0))
			if rank<1 or rank>11 or rank>=8:return false
			key="fee"
			if op=="open":
				if q.get("fee")!=0:return false
				tags=["stack_use"]
		"quality":
			if op!="buy":return false
			key="fee"
		"socket","gem_fusion":
			if op in ["buy_drill","buy_drill2","buy_gem","buy_blood3","buy_blood10","buy_fusion_input"]:key="cost"
			elif op=="open_blood3" and q.get("consume")==1 and q.get("produce")==3 and q.get("cost")==0:
				key="cost";tags=["stack_use"]
			else:return false
		"repair":
			if op not in ["normal","buy"]:return false
			key="cost"
			if op=="normal":tags=["ordinary"]
		"forge":
			if op!="buy_stone":return false
			key="fee"
		"refine":
			if op!="buy":return false
			key="fee"
		"attach":
			if op!="buy":return false
			key="cost"
		_:return false
	if not q.has(key):return false
	var d=Interaction.review("silver",q[key],tags,resolved_policy)
	return d.get("valid",false) and not d.get("confirm",true)
