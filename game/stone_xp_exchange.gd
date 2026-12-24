extends RefCounted
## The local and published guides disagree about allowance and target. One save ledger covers both.
const State=preload("res://game/addition_state.gd")
const StoneLedger=preload("res://game/equipment_attach_smith.gd")
const Body=preload("res://game/body_expball.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const XP=preload("res://game/experience_progression.gd")
const Feed=preload("res://game/pet_feed.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const BLOOD="8003010"
const WHITE="8003013"
const KEY="stone_xp_exchange_v1"
const RULES="res://rules/stone_xp_exchange.json"
const OVER="user://stone_xp_exchange.local.json"
const TABLE="ini/sdb_tsv/ItemType.tsv"
const LABEL={"8003010":"血脂石","8003013":"白碧石"}
var proof
var book
var source=""
var rows={}
var version_path=""
var body=Body.new()
var pending={}
var bound={}
var serial=0
var clock:Callable
func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(RULES))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.stone-xp/1":return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var x=JSON.parse_string(f.get_as_text());if not x is Dictionary:return {}
		for k in x:
			if k not in ["enabled","guide_mode","blood_step_bp","white_step_bp"]:return {}
		p.merge(x,true)
	if not p.get("enabled") is bool or not p.get("guide_mode") is bool:return {}
	for k in ["blood_step_bp","white_step_bp"]:
		if not State.number(p.get(k),1,10000):return {}
	return p
func open(root:String,b,pr,date:Callable=Callable())->bool:
	source=root;book=b;proof=pr;clock=date;rows={};version_path="";cancel()
	if b==null or pr==null or root=="" or root!=pr.root or pr.records.get("4187",{}).get("cell")!=[277,218] or not pr.extra_files.has(TABLE) or not pr.current(true,"stone_xp"):return false
	version_path=pr.reader.locate("version.dat")
	if not version_ok():return false
	var f=FileAccess.open(pr.extra_files[TABLE][0],FileAccess.READ);if not f:return false
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t",true);var ix={}
	for k in ["uID","szName","strDesc"]:
		if cols.count(k)!=1:return false
		ix[k]=cols.find(k)
	if ix.uID!=0:return false
	var found={}
	while f.get_position()<f.get_length():
		var line=f.get_line().trim_suffix("\r");var id=line.get_slice("\t",0)
		if not LABEL.has(id):continue
		var a=line.split("\t",true)
		if found.has(id) or a.size()!=cols.size() or a[ix.szName]!=LABEL[id] or not a[ix.strDesc].contains("易灵君") or not a[ix.strDesc].contains("兑换巨额经验"):return false
		found[id]=line.sha256_text()
	if found.size()!=2 or not pr.current(true,"stone_xp"):return false
	rows=found;body.base=root;body.growth_values=b.values;return true
func version_ok()->bool:
	if version_path=="" or proof.reader.locate("version.dat")!=version_path:return false
	var f=FileAccess.open(version_path,FileAccess.READ);return f!=null and f.get_length()<=128 and f.get_as_text().strip_edges()=="5670"
func today()->String:return str(clock.call()) if clock.is_valid() else Time.get_date_string_from_system(false)
func allowance(p:Dictionary)->Dictionary:
	var d=today();var owner=Yuan.owner(p)
	if owner.is_empty() or not Feed.valid_day(d):return {}
	var fresh={"v":1,"owner":owner,"date":d,"blood":0,"white":0}
	if not p.has(KEY):return fresh
	var old=p[KEY]
	if not old is Dictionary or old.size()!=5 or not State.number(old.get("v"),1,1) or not Yuan.owner_matches(old.get("owner"),owner) or not Feed.valid_day(old.get("date")) or old.date>d or not State.number(old.get("blood"),0,2) or not State.number(old.get("white"),0,1):return {}
	if old.date.left(7)==d.left(7):fresh.white=int(old.white)
	if old.date==d:fresh.blood=int(old.blood)
	return fresh
static func cost(lv:int,id:String)->int:
	if lv<50 or not LABEL.has(id):return 0
	if id==WHITE:return 1
	return 1 if lv<90 else (2 if lv<180 else 3)
func preview(p:Dictionary,id:String,dest:String,deep:=false)->Dictionary:
	var cfg=rules();if cfg.is_empty() or not cfg.enabled:return no("易气规则已关闭或配置无效。")
	if not version_ok() or rows.size()!=2 or not LABEL.has(id) or proof==null or not proof.current(deep,"stone_xp") or not XP.source_matches(p,book.experience_source):return no("原仙官、石料或当前角色成长曲线未核实。")
	if dest not in ["person","yuan"] or (not cfg.guide_mode and (id!=BLOOD or dest!="person")):return no("保守规则只收血脂石换人物经验；白碧石和元婴仅在官网规则中开放。")
	var d=allowance(p);if d.is_empty():return no("原人物、日期或次数记录无效，未收材料。")
	var key="blood" if id==BLOOD else "white";var limit=2 if id==BLOOD and cfg.guide_mode else 1
	if d[key]>=limit:return no("今日血脂石次数已用完。" if id==BLOOD else "本月白碧石次数已用完。")
	var t=body.target(p,dest)
	if not t.ok:return no(t.message)
	if t.body not in ["hero","yuan"]:return no("请先退出保育修行；未核实保育员能用易气，不消耗材料。")
	var c=cost(int(t.level),id);if c<1:return no("实际目标未到50级，不能易气。")
	var cap=Yuan.level_cap(p,source) if dest=="yuan" else XP.HeroLimit.limit()
	if cap<1 or int(t.level)>=cap:return no("当前目标已到等级上限或上限无效，不消耗石料。")
	var a=State.inspect(p);var stock=StoneLedger.material_qty(p,a,id)
	if stock<c:return no("%d级需要%d枚%s，当前已有凭据的裸石%s。此处不收礼包，也不卖石。"%[int(t.level),c,LABEL[id],str(stock) if stock>=0 else "无效"])
	var bp=int(cfg.blood_step_bp if id==BLOOD else cfg.white_step_bp)
	if not State.number(t.step,1,XP.MAX) or int(t.step)>900000000000000:return no("目标经验基数不支持；不收石。")
	@warning_ignore("integer_division")
	var amount=maxi(1,int(t.step)*bp/10000)
	var grow=body._preview_growth(p,t,amount)
	if not grow.ok:return no("易气不能增加该目标经验（已达上限或成长数据不匹配）；不收石。")
	if int(grow.added)<1:return no("有效收益为零，不收石。")
	var after=grow.after;var ledger=State.inspect(after)
	if not StoneLedger.update_material(after,ledger,id,-c):return no("扣除实物时库存与原共享账不符。")
	if id==BLOOD or after.has(State.KEY):after[State.KEY]=ledger
	if StoneLedger.material_qty(after,State.inspect(after),id)!=stock-c:return no("材料共享账守恒校验未通过。")
	d[key]=int(d[key])+1;after[KEY]=d
	var msg="%s：交%d枚%s，库存%d→%d；%d级经验%d → %d级经验%d（实际 +%d）。本机收益系数%.2f%%，非原服公式。%s剩%d次。"%["人物" if dest=="person" else "元婴",c,LABEL[id],stock,stock-c,int(t.level),int(t.xp),int(grow.level),int(grow.xp),int(grow.added),bp/100.0,"今天" if id==BLOOD else "本月",limit-int(d[key])]
	return {"ok":true,"message":msg,"after":after,"id":id,"target":dest,"cost":c,"before":stock,"before_level":t.level,"before_xp":t.xp,"level":grow.level,"xp":grow.xp,"accepted":grow.added,"expected":amount,"policy":cfg,"sha":rows[id],"date":d.date,"remaining":limit-int(d[key])}
func cancel():pending={};bound={}
func quote(p:Dictionary,id:String,dest:String,w:Callable)->Dictionary:
	cancel()
	if not w.is_valid() or not w.call():return no("须在原仙官身旁站定。")
	var q=preview(p,id,dest)
	if not q.ok:return q
	serial+=1;bound=p;pending={"token":serial,"snap":p.duplicate(true),"review":q.duplicate(true)};return {"ok":true,"token":serial,"message":q.message}
func commit(p:Dictionary,token:int,w:Callable,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token or not is_same(bound,p) or not writer.is_valid() or not w.is_valid():return no("无有效确认。")
	var q=pending.review;var snap=pending.snap;cancel()
	if not w.call() or not Same.same_data(snap,p):return no("站点或真实存档变更，未扣石。")
	var now=preview(p,q.id,q.target,true)
	if not now.ok or not Same.same_data(q,now):return no("日期、材料、成长或规则已改变；请重看。")
	var saved=writer.call(now.after.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return no("存档未成功；原石、经验和次数都没有改变。")
	p.clear();p.merge(now.after,true);return {"ok":true,"message":"易气成功。"+q.message}
