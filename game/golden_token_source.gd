extends RefCounted
## Exact 5670 two original legal Golden consumables; first exact shelf 980,
## later official 200 contribution only (not an invented native shelf).
const Rec=preload("res://game/heaven_ascension_record.gd")
const Gold=preload("res://game/golden_progress_record.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Points=preload("res://game/immortal_points.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Rest=preload("res://game/local_rest.gd")
const Safe=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const COMMON={"uPrice":"0","uEmoneyPrice":"980","unContributionPrice":"0","uGodBillPrice":"0","uIDAction":"9200000","ucChangeMap":"0","uAmountLimit":"1","ucPackNumLimit":"0","unMonopoly":"96","strTypeDesc":"物品说明","usRequiredLevel":"0","ucRequiredSex":"0","ucRequiredProfession":"0","unReqStatus":"0"}
const FIELDS=["uID","szName","uPrice","uEmoneyPrice","unContributionPrice","uGodBillPrice","uIDAction","ucChangeMap","uAmountLimit","ucPackNumLimit","unMonopoly","strTypeDesc","strDesc","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]
const WANT={"2002352":{"szName":"飞升令·金仙","strDesc":"它看上去像一张纸，但却可以让你直接进入待渡劫状态，是修真者飞升金仙梦寐以求的至宝。右键点击使用。"},"2002353":{"szName":"金仙渡劫盘","strDesc":"镜内有乾坤，看上去只是一面普通的雕花镜子，实际上能让你马上面对天劫，是进行第2—9次金仙飞升的修真者所求之不得的仙界至宝。点击右键使用。"}}
const REL=["version.dat","ini/EmoneyShop.dat","ini/sdb_tsv/ItemType.tsv"]
var root=""
var rows={}
var signatures={}
var stamps=[]
var first_shelf=false
var later_shelf_count=0
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func stamp(rel:String,deep:bool)->Array:
	var p=Safe.file(root,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>[64,2097152,64*1024*1024][REL.find(rel)]:return []
	return [p,f.get_length(),FileAccess.get_modified_time(p),FileAccess.get_sha256(p) if deep else ""]
func prepare(base:String)->bool:
	root=base;rows={};signatures={};stamps=[];first_shelf=false;later_shelf_count=0
	for rel in REL:
		var a=stamp(rel,true)
		if a.is_empty():return false
		stamps.append(a)
	if FileAccess.get_file_as_string(stamps[0][0]).strip_edges()!="5670":return false
	var f=FileAccess.open(stamps[2][0],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in FIELDS:
		if cols.count(k)!=1:return false
		ix[k]=cols.find(k)
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>32768:return false
		var id=l.get_slice("\t",ix.uID)
		if not WANT.has(id):continue
		if rows.has(id):return false
		var a=l.split("\t",true);var row={}
		if a.size()!=cols.size():return false
		for k in FIELDS:row[k]=a[ix[k]]
		if not COMMON.keys().all(func(k):return row.get(k)==COMMON[k]) or not WANT[id].keys().all(func(k):return row.get(k)==WANT[id][k]):return false
		rows[id]=row;signatures[id]=Rec.material_sha(row)
	if rows.size()!=2:return false
	var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var raw=FileAccess.get_file_as_bytes(stamps[1][0]);var text=c._decode(raw,c._utf8_probe(raw));var goods=0;var sort=0;var section=""
	for l in text.split("\n",false):
		var ln=l.strip_edges()
		if ln.begins_with("["):section=ln
		if section=="[Sort]" and ln.begins_with("401 "):
			if ln!="401 Shop_NurturanceBtn 道具_人物养成":return false
			sort+=1
		if section=="[Item]" and ln.begins_with(Gold.FIRST+" "):
			if ln!="2002352 401 16 0 null":return false
			goods+=1
		if section=="[Item]" and ln.begins_with(Gold.DISK+" "):later_shelf_count+=1
	first_shelf=goods==1 and sort==1
	# A first exact shelf is independent of the NPC path. Later shelf is not
	# enabled automatically if a user's broader version adds other records.
	return goods<=1 and sort<=1 and current(true)
func current(deep:bool=true)->bool:
	if signatures.size()!=2 or rows.size()!=2 or stamps.size()!=REL.size():return false
	for i in REL.size():
		var a=stamp(REL[i],deep)
		if a.is_empty() or a.slice(0,3)!=stamps[i].slice(0,3) or (deep and a[3]!=stamps[i][3]):return false
	return true
func eligibility(p:Dictionary,policy:Dictionary)->Dictionary:
	if not current(false) or not Gold.valid_policy(policy) or not policy.enabled or not policy.allow_local:return no("原金仙完整地图/九战编队未证，默认严锁；需明确本机原种替代。")
	var actual=Rank.effective_status(p,root);var y=Yuan.status(p)
	if not actual.ok or (int(actual.rank)!=29 and int(actual.rank) not in range(Gold.GRADE,Gold.MAX_RANK)) or not actual.get("heaven_history") is Array or actual.heaven_history.size()!=8 or not actual.get("golden_history") is Array or actual.golden_history.size()!=(0 if actual.rank==29 else int(actual.rank)-Gold.GRADE+1) or Role.opening_mode(p)!="adventure" or Breeder.active(p) or not y.ok or not y.exists:return no("须真实取得天仙九阶或前一金仙，正式本人且退出保育模式。")
	var target=Rank.row_grade(root,Gold.next_rank(int(actual.rank)))
	if target.is_empty() or target.sha!=actual.source.sha or int(p.level)<int(target.hero_req) or int(y.data.level)!=int(target.yuan_req):return no("须实际双等级达到下一核验原阶；不能用30或跳阶。")
	if policy.require_earth_allocated:
		var pts=Points.status(p,root)
		if not pts.ok or pts.remaining!=0:return no("本机独立明确开启已分完地仙20附加门槛，非官方必需。")
	return {"ok":true,"rank":actual,"target":target,"owner":Yuan.owner(p),"policy":policy}
func preview(p:Dictionary,mode:String,deep:bool=false)->Dictionary:
	var cfg=Gold.settings();var e=eligibility(p,cfg)
	if not e.ok:return e
	var target=int(e.target.rank);var item=Gold.material(target);var price=Gold.price_for(cfg,target,mode)
	if price<1 or p.has(Gold.CURRENT) or Gold.amount(p,item)<0 or Gold.amount(p,item)>=999999 or (mode=="source_spirit" and not first_shelf):return no("本次真实原令/盘仅一份；商城原货位缺则不走原980；后阶独立官网200。")
	if not current(deep):return no("原物名、原来源或商城目录已变化；不扣。")
	var wallet=Rec.payment_ledger(p,mode)
	if wallet.is_empty() or int(wallet.earned)-int(wallet.spent)<price:return no("须实际已赚%d%s。"%[price,Rec.payment_label(mode)])
	return e
func buy(p:Dictionary,mode:String,t:int=-1)->Dictionary:
	var e=preview(p,mode,true)
	if not e.ok:return e
	var item=Gold.material(int(e.target.rank));var q=Gold.purchase_candidate(p,e,str(signatures[item]),Rest.now() if t<0 else t,mode)
	if not q.ok:return q
	var z=Rank.effective_status(q.profile,root)
	return q if z.ok and z.rank==e.rank.rank and z.golden_stage.get("phase")=="token" else no("实际付款候选未过源、身份与原历史校验；不扣。")
