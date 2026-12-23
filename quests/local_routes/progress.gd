extends RefCounted
## No authority over original quest flags, money, experience, or inventories. Writes local route receipts only.
const KEY="npc_route_rehearsals_v1"
const RULE_PATH="user://npc_routes.local.json"
var policy={"enabled":true,"require_original_level":false}
var policy_error=""
func load_policy(file:String=RULE_PATH)->void:
	policy={"enabled":true,"require_original_level":false};policy_error=""
	if not FileAccess.file_exists(file):return
	var f=FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()>4096:policy_error="本地试玩配置不可读";return
	var j=JSON.parse_string(f.get_as_text())
	if not j is Dictionary:policy_error="本地试玩配置不是对象";return
	for k in j:
		if not policy.has(k) or not j[k] is bool:policy_error="不支持的试玩规则";return
	policy.merge(j,true)
func phase(p:Dictionary,r:Dictionary)->int:
	if not p.has(KEY):return 0
	var entries=p[KEY]
	if not entries is Dictionary:return -2
	if not entries.has(r.id):return 0
	var s=entries[r.id]
	if not s is Dictionary or not s.get("stamp") is String or s.get("mode")!="walkthrough" or not s.get("phase") in ["accepted","visited"]:return -2
	if s.stamp!=r.get("stamp",""):return -1
	return 1 if s.phase=="accepted" else 2
func at(r:Dictionary,phase_:int,w:Dictionary,source:String,origin:Dictionary)->bool:
	if str(r.get("status",""))!="practice" or phase_ not in [0,1]:return false
	var dest:Dictionary=r.start if phase_==0 else r.end
	if origin!=dest or w.get("external")!=true or w.get("source")!=source or w.get("map")!=r.physical or w.get("engaged")!=false or w.get("steps_left")!=0:return false
	if w.get("poi_npc_id")!=dest.id or w.get("poi_domain")!=dest.map or w.get("poi_cell")!=dest.cell:return false
	var c=w.get("cell",[])
	return c is Array and c.size()==2 and absf(c[0]-dest.cell[0])<=1 and absf(c[1]-dest.cell[1])<=1
func advance(p:Dictionary,r:Dictionary,wm:Dictionary,source:String,origin:Dictionary,expected:int,opt_in:bool,save:Callable)->String:
	if not policy_error.is_empty() or not policy.enabled or not opt_in:return "仅供查阅；请先明确选择本地试玩。"
	if phase(p,r)!=expected or not at(r,expected,wm,source,origin):return "已完成、资料已变，或尚未本人到达正确NPC；状态未动。"
	if policy.require_original_level:
		var lv=p.get("level")
		if not (lv is int or lv is float) or not is_finite(float(lv)) or lv!=floor(lv) or lv<int(r.min) or lv>int(r.max):return "当前试玩规则要求达到原表等级，未记录。"
	if not save.is_valid():return "不能写入本机存档。"
	var changed=p.duplicate(true)
	if not changed.has(KEY):changed[KEY]={}
	if changed[KEY].size()>=10000 and not changed[KEY].has(r.id):return "本机路线收据已满。"
	changed[KEY][r.id]={"stamp":r.stamp,"phase":"accepted" if expected==0 else "visited","mode":"walkthrough"}
	var out=save.call(changed)
	if not out is Dictionary or out.get("ok")!=true:return "存档写入失败，进度保持不变。"
	p[KEY]=changed[KEY];return "已当面接到口信，去找"+str(r.end.name)+"。" if expected==0 else "已当面传到，本地路线记一次；未领取原服奖励。"
