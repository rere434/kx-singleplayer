extends RefCounted
## Original 2001995 item and independent official contribution route.
## Current 5670 sample does not contain its EmoneyShop shelf entry: do not
## derive a new mall consumer from the item price alone.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Next=preload("res://game/heaven_progress_record.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const EarthPoints=preload("res://game/immortal_points.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Rest=preload("res://game/local_rest.gd")
const Safe=preload("res://runtime/local_path.gd")
const REL=["version.dat","ini/sdb_tsv/ItemType.tsv"]
const WANT={"uID":"2001995","szName":"天仙渡劫盘","uPrice":"0","uEmoneyPrice":"980","unContributionPrice":"0","uGodBillPrice":"0","uIDAction":"9200000","ucChangeMap":"0","uAmountLimit":"1","ucPackNumLimit":"0","unMonopoly":"96","strTypeDesc":"任务物品","strDesc":"看上去只是一个木头做的八卦盘子，实际上却是天界特别研发能让修真者马上面对天劫的宝物，可广泛使用于第2—9次天仙飞升。点击右键使用。"}
var root=""
var row={}
var signature=""
var stamps=[]
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func stamp(rel:String,deep:bool)->Array:
	var p=Safe.file(root,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>[64,64*1024*1024][REL.find(rel)]:return []
	return [p,f.get_length(),FileAccess.get_modified_time(p),FileAccess.get_sha256(p) if deep else ""]
func prepare(base:String)->bool:
	root=base;row={};signature="";stamps=[]
	for rel in REL:
		var a=stamp(rel,true)
		if a.is_empty():return false
		stamps.append(a)
	if FileAccess.get_file_as_string(stamps[0][0]).strip_edges()!="5670":return false
	var f=FileAccess.open(stamps[1][0],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for key in WANT:
		if cols.count(key)!=1:return false
		ix[key]=cols.find(key)
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return false
		if line.get_slice("\t",ix.uID)!=Next.TOKEN:continue
		if not row.is_empty():return false
		var fields=line.split("\t",true)
		if fields.size()!=cols.size():return false
		for k in WANT:row[k]=fields[ix[k]]
	if row.is_empty() or not WANT.keys().all(func(k):return row.get(k)==WANT[k]):return false
	signature=Rec.material_sha(row)
	return current(true)
func current(deep:bool=true)->bool:
	if signature=="" or row.is_empty() or stamps.size()!=REL.size():return false
	for i in REL.size():
		var a=stamp(REL[i],deep)
		if a.is_empty() or a.slice(0,3)!=stamps[i].slice(0,3) or (deep and a[3]!=stamps[i][3]):return false
	return true
func eligibility(p:Dictionary,policy:Dictionary)->Dictionary:
	if not current(false) or not Rec.valid_policy(policy) or not policy.enabled or not policy.allow_local or policy.payment_mode!="guide_contribution":return no("当前原天仙后阶九场地图/编队仍未证；默认锁，须明确本机替代和官方200师门路线。")
	var actual=Rank.effective_status(p,root);var y=Yuan.status(p)
	if not actual.ok or actual.rank<21 or actual.rank>=Next.MAX_RANK or not actual.get("heaven") is Dictionary or not actual.get("heaven_history") is Array or actual.heaven_history.size()!=int(actual.rank)-21 or Role.opening_mode(p)!="adventure" or Breeder.active(p) or not y.ok or not y.exists:return no("须真正完成前一原天仙阶，且为同一正式本人。")
	var target=Rank.row_grade(root,int(actual.rank)+1)
	if target.is_empty() or target.sha!=actual.source.sha or int(p.level)<target.hero_req or int(y.data.level)!=target.yuan_req:return no("须真实人物与元婴均达到下一原等级，按每次+2独立经验成长。")
	if policy.require_earth_allocated:
		var pts=EarthPoints.status(p,root)
		if not pts.ok or pts.remaining!=0:return no("已明确开启本机额外先分完地仙点（非原官网前置）。")
	return {"ok":true,"rank":actual,"target":target,"owner":Yuan.owner(p),"policy":policy}
func preview(p:Dictionary,mode:String,deep:bool=false)->Dictionary:
	var policy=Next.settings();var e=eligibility(p,policy)
	if not e.ok:return e
	if mode!="guide_contribution" or Next.CURRENT in p or Next.amount(p)<0 or Next.amount(p)>=999999:return no("仅一次当前天仙渡劫盘，官网200贡献路线；当前样本未核原商城货位，不借。")
	if not current(deep):return no("原2001995资料内容发生变化，未扣。")
	var ledger=Credit.ledger(p)
	if ledger.is_empty() or Credit.balance(ledger)<Next.PRICE:return no("须真实已赚官网200师门贡献。")
	return e
func buy(p:Dictionary,mode:String,t:int=-1)->Dictionary:
	var e=preview(p,mode,true)
	if not e.ok:return e
	var q=Next.purchase_candidate(p,e,signature,Rest.now() if t<0 else t)
	if not q.ok:return q
	var z=Rank.effective_status(q.profile,root)
	return q if z.ok and z.rank==e.rank.rank and z.heaven_stage.get("phase")=="token" else no("已付真实原天仙盘候选未过核；未扣。")
