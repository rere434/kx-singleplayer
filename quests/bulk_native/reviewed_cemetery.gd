extends RefCounted
## Exact reviewed 5670 cemetery extensions only. Reusable typed field
## contracts; no execution of source server scripts or unsupported items.
const DOMAIN="2120"
const MAP="cemetery"
const HEART="2011659"
const TOOL="2011332"
const CHAIN=["6597","6598","6599","6600","6601","6602","10083","6605","6606","6607","6608","6609","6610","6611","6612","10084","6615","6616"]
const HEART_IDS=["6602","6612"]
const ALT_IDS=["10083","10084"]
const FIELD_IDS=["6601","6605","6607","6608"]
const REVIEWED=["6601","6602","10083","6605","6607","6608","6612","10084"]
const SPEC={
	"6601":{"prev":"6600","tool":TOOL,"goals":[["前往","有宝之地",52,113,"收集神武道袍","2011333","神武道袍"],["前往","落宝之地",104,112,"收集六星环","2011334","六星环"],["前往","栖宝之地",115,148,"收集《仙源道法》残卷","2011335","《仙源道法》残卷"]]},
	"6605":{"prev":"10083","tool":"","goals":[["前往","中部栈道",114,138,"探察一下","2011337","青云布靴"]]},
	"6607":{"prev":"6606","tool":"","goals":[["再去","中段栈道",117,146,"探索一番","2011338","玄阴道袍"]]},
	"6608":{"prev":"6607","tool":"","goals":[["前往","中部栈道",121,161,"再找找","2011339","一块破布"]]}
}
static func field(id:String,q:Dictionary)->Dictionary:
	if not SPEC.has(id):return {}
	var s=SPEC[id]
	if q.get("prequest")!=s.prev or q.get("useitem","")!=s.tool or q.get("intentamount")!=str(s.goals.size()):return {}
	var goals=[]
	for i in s.goals.size():
		var g=s.goals[i];var text="%s[map %s %s %d %d]%s[chk_item 1 %s 1]"%[g[0],g[1],DOMAIN,g[2],g[3],g[4],g[5]]
		if q.get("intention%d"%i)!=text:return {}
		goals.append({"name":g[1],"physical":MAP,"domain":DOMAIN,"id":"","cell":[g[2],g[3]],"item":g[5],"item_name":g[6]})
	return {"kind":"field","goals":goals,"tool":s.tool,"heart":false,"flag":""}
static func manual_alt(id:String,q:Dictionary,end:String)->Dictionary:
	var required="6602" if id=="10083" else "6612" if id=="10084" else ""
	if required=="" or q.get("prequest")!=required or q.get("intention0")!="与[npc %s]对话[chk_quest 10078 0 1 1]"%end:return {}
	return {"kind":"dialogue","goals":[],"tool":"","heart":false,"flag":"10078"}
static func heart(id:String,q:Dictionary)->Dictionary:
	var required="6601" if id=="6602" else "6611" if id=="6612" else ""
	if required=="" or q.get("prequest")!=required or q.get("prize")!="经验:2000000 元婴经验:480000 金币:30000\\n[item 2011659 0 0 0]":return {}
	return {"kind":"dialogue","goals":[],"tool":"","heart":true,"flag":"4979"}
static func item_ok(it:Dictionary,label:String,action:String="0")->bool:
	return not it.is_empty() and it.get("szName")==label and it.get("strTypeDesc")=="任务物品" and it.get("uPrice")=="0" and it.get("uIDAction")==action and it.get("uAmountLimit")=="1" and it.get("ucUseRule")=="0"
static func spec_goal_ids(id:String)->Array:
	var out=[]
	if SPEC.has(id):
		for g in SPEC[id].goals:out.append(g[5])
	return out
static func point_uid(uid:String,item:String)->String:return ("kx.bulk.field/1/"+uid+"/"+item).sha256_text()
static func detail(id:String)->String:
	if id in HEART_IDS:return "原蛋宠之心奖项存在，数量语义未证；配置化本机单份，真实独立签发UID和共享钱包守恒。"
	if id in ALT_IDS:return "原chk_quest 10078服务器触发未证；明确本机实际到场手工对话替代。"
	if id in FIELD_IDS:return "原站点→本人实际行走并点击探查/持铲挖掘；本机独立任务袋，非原动作脚本。"
	return ""
