extends RefCounted
## Equal-time, single reversible offer. The writer remains the native shop host's
## location/source/revision check; no direct file write or second currency ledger.
const Attach=preload("res://game/equipment_attach_smith.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Terms=preload("res://game/ordinary_forge_terms.gd")
const PLAIN="8003000"
const STRONG="8003003"
const COST=5
var path=""
var book
var terms=Terms.new()
var pending={}
var bound={}
var serial=0
func setup(root:String,b):
	path=root;book=b;cancel()
func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
func cancel():pending={};bound={}
func preview(p:Dictionary,deep:=false)->Dictionary:
	if book==null or not terms.checked(path,deep) or not Attach.ensure_source(book,path,deep):return no("原锻造说明或两种斑斓石的资料缺失，不收材料。")
	var low=book.attach_source.rows.get(PLAIN,{});var high=book.attach_source.rows.get(STRONG,{})
	if not low.get("ordinary_level_forge",false) or low.get("name")!="斑斓石" or high.get("name")!="强化斑斓石":return no("两种材料的原ID或用途不一致。")
	if Role.get_role(p).is_empty():return no("须正式本机角色。")
	var a=State.inspect(p);var n=Attach.material_qty(p,a,PLAIN);var out=Attach.material_qty(p,a,STRONG)
	if n<COST or out<0 or out>=999999:return no("需5枚已有凭据的普通斑斓石；强化石库存也须有效且未满。")
	return {"ok":true,"source":low.sha,"target":high.sha,"terms":terms.snapshot.sha,"before":n,"output_before":out,"cost":COST,"output":1,"message":"消耗5枚斑斓石，取得1枚强化斑斓石。"}
func quote(p:Dictionary)->Dictionary:
	cancel();var x=preview(p)
	if not x.ok:return x
	serial+=1;bound=p;pending={"token":serial,"snap":p.duplicate(true),"q":x.duplicate(true)};x.token=serial;return x
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=token or not writer.is_valid():return no("确认已失效。")
	var snap=pending.snap;var q=pending.q;cancel()
	if p!=snap or preview(p,true)!=q:return no("材料、原始规则或存档已变化，请重新核对。")
	var c=p.duplicate(true);var a=State.inspect(c)
	if not Attach.update_material(c,a,PLAIN,-COST) or not Attach.update_material(c,a,STRONG,1):return no("无法结算实物账。")
	c[State.KEY]=a
	if State.inspect(c).is_empty() or Attach.material_qty(c,a,PLAIN)!=int(q.before)-COST or Attach.material_qty(c,a,STRONG)!=int(q.output_before)+1:return no("候选库存未通过核验。")
	var result=writer.call(c.duplicate(true))
	if not result is Dictionary or result.get("ok")!=true:return no("未能存档，原材料未扣除。")
	p.clear();p.merge(c,true);return {"ok":true,"message":"已兑换：消耗5枚斑斓石，取得1枚强化斑斓石。"}
