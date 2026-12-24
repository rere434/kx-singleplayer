extends "res://game/martial_ranks.gd"
## Real first immortal active root, original tree/text/metadata and 12 ranks.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const ID="600006"
const PCT=[90,92,94,96,98,100,102,104,106,108,111,115]
const EM=[44,87,174,305,479,697,958,1306,1306,1306,1306,0]
const EXP=[725,1451,2902,5080,7983,11612,15967,21773,21773,21773,21773,0]
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
func unchanged(m)->bool:return not frozen.is_empty() and GP.settings()==frozen and bool(frozen.enabled) and status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func parse_thunder(m)->Dictionary:
	levels={ID:{}};limit={ID:0};gap={ID:"缺原法术、真实前置或本机规则。"};frozen=GP.settings();price={};status_path="";status_stamp=[]
	if m.sid!=6 or frozen.is_empty() or not frozen.enabled or not m.rows.has("600007"):return {}
	price[ID]=frozen.upgrade.duplicate()
	# No independent original duration/status for this root. If a future
	# source changes that fact, do not silently retain direct-only behavior.
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var st=FileAccess.open(status_path,FileAccess.READ) if status_path!="" else null
	if not st or st.get_length()>4194304:return {}
	var h=st.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if h.count("dwSkillID")!=1:return {}
	while st.get_position()<st.get_length():
		var line_=st.get_line();if line_.length()>32768:return {}
		var v=line_.split("\t")
		if v.size()>h.find("dwSkillID") and v[h.find("dwSkillID")].begins_with(ID):return {}

	var desc=m.sections(m.text(m.files[0]),[ID])
	if desc.get(ID,{}).get("Name")!="雷霆之刃":return {}
	var keys=[]
	for tier in range(1,13):keys.append(ID+"%02d"%tier)
	var tr=m.sections(m.text(m.files[1]),keys)
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8388608:return {}
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var exact={"uTarget":"4","uArea":"10401","strUsrOrPet":"U","nUsingType":"1","uBatTypeLimit":"1","dwCostMp":"70","dwCostGp":"300","dwCostHp":"0","bHasIntone":"1","uIntoneAction":"903","strIntoneEffect":"100knife1_conjure","strIntoneSound":"sound/Skill-ltzr.wav","uIntoneDelay":"0","bHasAtk":"0","uAtkAction":"401","bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strHitEffect":"twilightdance_hit","bHasBack":"0","strCameraTrack_0":"Camera11","strCameraTrack_1":"Camera14"}
	for k in exact.keys()+["idType","uLevel"]:
		if cols.count(k)!=1:return {}
	var raw={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		if line.get_slice("\t",0)!=ID:continue
		var a=line.split("\t");if a.size()<=cols.find("uLevel"):continue
		var key=a[cols.find("uLevel")]
		raw[key]=a if not raw.has(key) and a.size()==cols.size() else []
	var base=raw.get("1",[])
	if base.size()!=cols.size() or not exact.keys().all(func(k):return base[cols.find(k)]==exact[k]):return {}
	var proof=provenance(cols,base)
	if proof.is_empty():return {}
	var first={}
	for tier in range(1,13):
		var i=tier-1;var nd=tr.get(keys[i],{});var row=raw.get(str(tier),[])
		var line="消耗70点法力，300点神力，召唤冥界雷霆，对2个敌人单体造成%d%%的伤害。"%PCT[i]
		if desc[ID].get("Explain"+str(tier))!=line or row.size()!=cols.size():break
		var want=["60000701"];if tier>1:want.append(ID+"%02d"%(tier-1))
		var actual=[];var ok=true
		for j in 6:
			var a=nd.get("Precondition"+str(j))
			if a==null:ok=false
			elif a!="0":actual.append(a)
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:
			if nd.get(k)!="0":ok=false
		var clan=180 if tier==1 else 0;var silver=500 if tier==1 else 0
		if not ok or actual!=want or nd.get("Level")!="130" or nd.get("ClanType")!="6" or nd.get("Page")!="1" or nd.get("Pos")!="10" or nd.get("NeedGod")!="1" or nd.get("ClanProffer")!=str(clan) or nd.get("Money")!=str(silver) or nd.get("EMoney")!=str(EM[i]) or nd.get("NeedExp")!=str(EXP[i]):break
		for j in cols.size():
			if row[j]!=(str(tier) if cols[j]=="uLevel" else base[j]):ok=false;break
		if not ok:break
		var gate=17 if frozen.needgod_mode=="historical_rank17" else 11
		var r={"id":ID,"name":"雷霆之刃","rank":tier,"level":130,"prerequisite":"600007","requires":want,"page":1,"pos":10,"target_kind":"enemy","targets":2,"hits":1,"cost":70,"gp_cost":300,"percent":PCT[i],"learned_immortal":true,"source_needgod":1,"required_god_rank":gate,"source_contribution":clan,"source_costs":[silver,EM[i],EXP[i]],"branch_fee":int(frozen.first_fee),"route_proof":proof.duplicate(true),"description":line+" 原表NeedGod=1；官网地仙7阶，当前本机口径需真实仙阶%d。"%gate}
		if tier==1:first=r
		else:levels[ID][tier]=r
		limit[ID]=tier
	if limit[ID]==12:gap[ID]=""
	return first
func learning_gate(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	if frozen.is_empty() or GP.settings()!=frozen or row.is_empty() or not GP.needgod(p,source):return {"ok":false,"message":"先完成真实本机飞升且达到当前配置仙阶。原表NeedGod=1；官网历史地仙7阶模式还未开放。"}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true}
	var cc=Credit.config();var ledger=Credit.ledger(p)
	if cc.is_empty() or not cc.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"需实际本机师门贡献%d（当前%s），从实际普通胜场/已有合法账本获得；不赠。"%[n,str(Credit.balance(ledger)) if not ledger.is_empty() else "账本异常或缺源"]}
	return {"ok":true,"ledger":ledger,"credit_cfg":cc,"n":n}
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,sk:Dictionary)->void:
	var picks=[target]
	for uid in legal:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	for uid in picks:
		var v=sim.units[uid];var first=e.size()
		var raw=sim._damage(u,v,1.)
		sim._apply(e,u,v,ID,maxi(1,roundi(raw*float(sk.percent)*.01)))
		for i in range(first,e.size()):
			if e[i].skill==ID and e[i].actor==u.id and e[i].target==v.id and e[i].kind in ["damage","evade","defeat"]:
				e[i].merge({"learned_immortal":true,"rank":int(sk.rank),"source_body":str(u.source_appearance),"target_body":str(v.source_appearance)},true)
