extends RefCounted
## Readonly 5670: seller ID, box→species and species→egg are distinct namespaces.
const STOCK=["2001213","2001215","2014662"]
const ROUTES={"2001213":["101400","10101400","波塞冬","411","3000235"],"2001215":["400400","10400400","阿鲁迪巴","406","3000237"]}
static func definitions(syn:String,buy:String)->Dictionary:
	var out={}
	for box in ROUTES:
		var q=ROUTES[box];var sid=q[0];var egg=q[1];var links=[];var matches=[]
		for l in syn.split("\n",false):
			var a=l.strip_edges().split("\t",true)
			if a.size()>0 and (a[0]==sid or (a.size()>3 and a[3]==egg)):links.append(Array(a))
		for l in buy.split("\n",false):
			var a=l.strip_edges().replace("\t"," ").split(" ",false)
			if a.size()>1 and a[1]==egg:matches.append(Array(a))
		if links.size()!=1 or links[0].size()!=4 or links[0][0]!=sid or links[0][3]!=egg or links[0][1] not in ["1","2"] or links[0][2]!="150" or matches!=[[q[2],egg,"0"]]:continue
		out[egg]={"name":q[2],"type":sid,"look":q[3],"raw_emoney":"0","raw_silver":"50000","box":box}
	return out
static func source_rows(mapping:Dictionary,dups:Dictionary,rows:Dictionary,bad:Dictionary,facts:Dictionary)->Dictionary:
	var out={}
	for box in ROUTES:
		var q=ROUTES[box];var sid=q[0];var egg=q[1];var name_=q[2];var f=facts.get(egg,{});var r=rows.get(box,{})
		if bad.has(box) or dups.has(box) or not mapping.has(box) or Array(mapping[box])!=[box,"1",sid] or f.get("type_id")!=sid or f.get("name")!=name_ or f.get("look")!=q[3] or r.get("szName")!=name_+"蛋宠礼包" or r.get("strTypeDesc")!=r.get("szName"):continue
		if r.get("uIDAction")!=q[4] or r.get("uPrice")!="50000" or r.get("uAmountLimit")!="1" or not str(r.get("strDesc","")).contains("打开后获得一只"+name_+"幻兽蛋") or not str(r.get("strDesc","")).contains("孵化器"):continue
		var good=true
		for k in ["uEmoneyPrice","uGodBillPrice","ucPackNumLimit","unMonopoly","ucUseRule","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice"]:
			if str(r.get(k,""))!="0":good=false;break
		var families=[];for cat in ["海洋系","野鬼系","灵兽系","人形系"]:
			if str(r.strDesc).contains(cat+"攻血幻兽"):families.append(cat)
		if good:out[box]={"family":families[0] if families.size()==1 else "","id":box,"egg":egg,"species":sid,"name":r.szName,"price":50000,"binding":JSON.stringify([box,Array(mapping[box]),r,f.fingerprint]).sha256_text()}
	return out
