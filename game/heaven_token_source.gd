extends RefCounted
## Exact original Spirit Mall root/category and item columns. Source price
## Original catalog uEmoneyPrice=980, unContributionPrice=0. Independent
## official talisman507.shtml NPC exchange explicitly requires 200 contribution.
## Unknown original uIDAction is never executed; only the local consumer.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Points=preload("res://game/immortal_points.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Rest=preload("res://game/local_rest.gd")
const Safe=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const FIELDS=["uID","szName","uPrice","uEmoneyPrice","unContributionPrice","uGodBillPrice","uIDAction","ucChangeMap","uAmountLimit","ucPackNumLimit","unMonopoly","strTypeDesc","strDesc"]
const WANT={"uID":"2001994","szName":"飞升令·天仙","uPrice":"0","uEmoneyPrice":"980","unContributionPrice":"0","uGodBillPrice":"0","uIDAction":"9200000","ucChangeMap":"0","uAmountLimit":"1","ucPackNumLimit":"0","unMonopoly":"96","strTypeDesc":"任务物品","strDesc":"它看上去像一张纸，但却可以让你直接进入待渡劫状态，是修真者飞升天仙阶段梦寐以求的至宝。右键点击使用。"}
const REL=["version.dat","ini/EmoneyShop.dat","ini/sdb_tsv/ItemType.tsv"]
var root=""
var row={}
var signature=""
var stamps=[]
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func stamp(rel:String,deep:bool)->Array:
	var p=Safe.file(root,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>[64,2097152,64*1024*1024][REL.find(rel)]:return []
	return [p,f.get_length(),FileAccess.get_modified_time(p),FileAccess.get_sha256(p) if deep else ""]
func prepare(base:String)->bool:
	root=base;row={};signature="";stamps=[]
	for rel in REL:
		var a=stamp(rel,true)
		if a.is_empty():return false
		stamps.append(a)
	if FileAccess.get_file_as_string(stamps[0][0]).strip_edges()!="5670":return false
	var f=FileAccess.open(stamps[2][0],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for key in FIELDS:
		if cols.count(key)!=1:return false
		ix[key]=cols.find(key)
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return false
		if line.get_slice("\t",ix.uID)!=Rec.TOKEN:continue
		if not row.is_empty():return false
		var a=line.split("\t",true)
		if a.size()!=cols.size():return false
		for k in FIELDS:row[k]=a[ix[k]]
	if row.is_empty() or not WANT.keys().all(func(k):return row.get(k)==WANT[k]) or not str(row.get("strDesc","")).contains("直接进入待渡劫状态") or not str(row.strDesc).contains("飞升天仙"):return false
	var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var raw=FileAccess.get_file_as_bytes(stamps[1][0]);var text=c._decode(raw,c._utf8_probe(raw));var goods=0;var sort=0;var section=""
	for l in text.split("\n",false):
		var ln=l.strip_edges()
		if ln.begins_with("["):section=ln
		if section=="[Sort]" and ln.begins_with("401 "):
			if ln!="401 Shop_NurturanceBtn 道具_人物养成":return false
			sort+=1
		if section=="[Item]" and ln.begins_with(Rec.TOKEN+" "):
			if ln!="2001994 401 16 0 null":return false
			goods+=1
	if sort!=1 or goods!=1:return false
	signature=Rec.material_sha(row)
	return current(true)
func current(deep:bool=true)->bool:
	if signature=="" or row.is_empty() or stamps.size()!=REL.size():return false
	for i in REL.size():
		var a=stamp(REL[i],deep)
		if a.is_empty() or a.slice(0,3)!=stamps[i].slice(0,3) or (deep and a[3]!=stamps[i][3]):return false
	return true
func eligibility(p:Dictionary,policy:Dictionary)->Dictionary:
	if not current(false) or not Rec.valid_policy(policy) or not policy.enabled or not policy.allow_local:return no("原天仙九场编队与地图未证；默认严锁，请显式启用本机替代。")
	var actual=Rank.effective_status(p,root);var target=Rank.row_grade(root,Rec.GRADE);var y=Yuan.status(p)
	if not actual.ok or actual.rank!=19 or actual.history.size()!=8 or target.is_empty() or target.sha!=actual.source.sha or Role.opening_mode(p)!="adventure" or Breeder.active(p) or not y.ok or not y.exists or int(p.level)<Rec.LEVEL or int(y.data.level)!=Rec.LEVEL:return no("须实际前9次飞升完成、真实本人及元婴双172，退出保育员。")
	if policy.require_earth_allocated:
		var e=Points.status(p,root)
		if not e.ok or e.remaining!=0:return no("已显式开启本机需先分完地仙点的附加规则（非原官网前置）。")
	return {"ok":true,"rank":actual,"target":target,"owner":Yuan.owner(p),"policy":policy}
func preview(p:Dictionary,mode:String,deep:bool=false)->Dictionary:
	var policy=Rec.settings();var e=eligibility(p,policy)
	if not e.ok:return e
	if Rec.KEY in p or not Rec.permits(policy,mode) or Rec.amount(p)<0 or Rec.amount(p)>=999999:return no("已有独立天仙令或选择了其它明确交易渠道。")
	if not current(deep):return no("原天仙令目录/真实字段已变化；不扣费。")
	var l=Rec.payment_ledger(p,mode);var price=Rec.price_for(policy,mode)
	if l.is_empty() or int(l.earned)-int(l.spent)<price:return no("未真实赚够%d%s。"%[price,Rec.payment_label(mode)])
	return e
func buy(p:Dictionary,mode:String,t:int=-1)->Dictionary:
	var e=preview(p,mode,true)
	if not e.ok:return e
	var q=Rec.buy_candidate(p,e.owner,e.target.sha,signature,e.policy,Rest.now() if t<0 else t,mode)
	if not q.ok:return q
	var st=Rec.status(q.profile,e.rank,e.owner,e.target.sha)
	return q if st.ok and st.exists and st.record.phase=="token" else no("实际已付款天仙令候选流水未通过；未扣。")
