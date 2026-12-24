extends RefCounted
## Exact original Dragon Gate (2080 / newdesert) contracts. These source
## strings identify a local interactive proxy, never an original script.
const DOMAIN="2080"
const MAP="newdesert"
const IDS=["6556","6557","6579","6580"]
const CHAINS=[["6556","6557","6558","6559"],["6578","6579","6580"]]
const PRIOR={"6556":"0","6557":"6556","6579":"6578","6580":"6579"}
const ITEMS={"6556":["2011305","破损的酒桶"],"6557":["2011306","破损的酒桶"],"6579":["2011317","佛香灰"],"6580":["2011318","佛香饼"]}
const ENDPOINTS={
	"6556":["[伙计·金不换 4183 2080 94 148]","[伙计·金不换 4183 2080 94 148]"],
	"6557":["[伙计·金不换 4183 2080 94 148]","[金镶玉 4086 2080 75 66]"],
	"6579":["[隐和尚 4088 2080 129 48]","[仙人掌怪 4080 2080 128 138]"],
	"6580":["[仙人掌怪 4080 2080 128 138]","[蝎子王 4081 2080 149 95]"]
}
# Both literal source prose hashes, not a name-only guess that the NPC
# supplies an item. Exact action and exact endpoint are checked separately.
const EVIDENCE={
	"6556":["6f5947c13e8a08f261f84b199c627bbdd2f7e2d2851c543ad2da060a7d52b0bd","70c0cf47843b0f13aea4320a20f567732d17baee2750ca5cf92c1541f6c8b1a7"],
	"6557":["9cff1ce2be9a36e9beda00bb232b650e55f59eac5d32539d74904d44e88e3c88","46fb5b9f0ac0244c0dc1f661298db9e4cbfdd395422ec5c29ebe156f5be9e4f0"],
	"6579":["e8162a593d9b24a7f2ce8ea9032228245a384ef6925149f3790e83f043cdbcd3","95af23f04207bf456e149c859300726c351b11a4551f9adaa05e03f69e1f5237"],
	"6580":["ef04a58ae1cc3d3e197bc641d1d0ada9697a7d0b6fc85e073295a29016bd25a3","97f853b05767a332ded76fc22c1d1da167e5f81f146914733baa89124e26f56d"]
}
static func describe(id:String,q:Dictionary)->Dictionary:
	if id not in IDS or q.get("type")!="31" or q.get("prequest")!=PRIOR[id] or q.get("intentamount")!="1" or q.get("beginnpcid")!=ENDPOINTS[id][0] or q.get("finishnpcid")!=ENDPOINTS[id][1] or str(q.get("content","")).sha256_text()!=EVIDENCE[id][0] or str(q.get("intentiondesp","")).sha256_text()!=EVIDENCE[id][1]:return {}
	var item=ITEMS[id]
	if id=="6556":
		if q.get("intention0")!="已探索周围并发现[map 破损的酒桶 2080 109 137][chk_item 1 2011305 1]":return {}
		return {"kind":"field","goals":[{"name":"破损的酒桶","physical":MAP,"domain":DOMAIN,"id":"","cell":[109,137],"item":item[0],"item_name":item[1]}],"tool":"","heart":false,"flag":"","region":"dragon_gate"}
	if q.get("intention0")!="已获得%s[chk_item 1 %s 1]"%[item[1],item[0]]:return {}
	return {"kind":"handoff","goals":[],"tool":"","heart":false,"flag":"","region":"dragon_gate","supply":{"item":item[0],"name":item[1],"source":"exact_begin_npc_literal"}}
static func goal_ids(id:String)->Array:return ["2011305"] if id=="6556" else []
static func detail(id:String)->String:
	if id=="6556":return "原破损酒桶#2011305：实际走原格(109,137)，本人明确探查后才进独立任务袋。"
	if id=="6557":return "原正文明确金不换给另一个同名任务酒桶#2011306；前#6556真实交付，本次实际原NPC接取，不将#2011305冒作同一ID。"
	if id=="6579":return "原隐和尚正文/意图证给一包佛香灰#2011317；实际本人当面接取，独立任务物。"
	if id=="6580":return "原仙人掌正文/意图证给佛香饼#2011318；不是旧佛香灰，也不提前开启蝎子王战。"
	return ""
