extends RefCounted
## The first two historical actual screenshots name several original
## star actors. Adjacent source rows are candidates only, not wave IDs.
## Use exact available original bodies as optional local trial entrants.
const Raw=preload("res://game/disaster_source.gd")
const Pool=preload("res://game/source_encounters.gd")
const Safe=preload("res://runtime/local_path.gd")
const GROUPS={
	"early":[["24432","护星灵兽·赤炎","816600","2045",true],["24433","天鼠星·无牙","816700","2036",true],["24435","天牛星·运粮","816800","2039",true],["24438","天虎星·山君","816900","2033",false],["24442","天兔星·捣药","817000","2040",true],["24443","持国天王","807600","576",true],["24431","二郎神·杨戬","818200","447",false],["24455","增广天王","807700","577",false]],
	"mid":[["24456","护星神兽·红莲","817700","2046",true],["24457","天龙星·四圣之首","817800","2041",true],["24459","天蛇星·食鹿","817900","2034",false],["24462","天马星·踏雪","818000","250",false],["24470","天羊星·叱石","818100","2035",true],["24471","广目天王","807500","575",true],["24483","多闻天王","807400","573",false],["24495","托塔天王李靖","807800","574",false]],
	"upper":[["24584","护星神兵·天火","818700","2047",false],["24585","天猴星·献果","818800","2037",false],["24587","天鸡星·司晨","818900","2043",false],["24590","天狗星·迎客","819000","2044",false],["24594","天猪星·黑面","819100","2038",false],["24595","巨灵神","819200","611",false],["24607","二郎神·杨戬","818200","447",false],["24619","托塔天王·李靖","807800","574",false]]
}
var root=""
var approved={}
var report=[]
var pins={}
func prepare(base:String):
	root=base;approved={};report=[];pins={}
	var source=Raw.new();source.root_path=base;source._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var ids=[];var types=[]
	for k in GROUPS:
		for a in GROUPS[k]:ids.append(a[0]);types.append(a[2])
	var mons=source._records("ini/monstertype.ini",ids," ",4*1024*1024)
	var eud=source._records("ini/EudemonType.ini",types,"\t",4*1024*1024)
	var verifier=Pool.new();verifier.root_path=base;verifier._codec.root_path=base;verifier._codec._cp=source._codec._cp
	for k in GROUPS:
		approved[k]=[]
		for a in GROUPS[k]:
			var m=mons.get(a[0],[]);var e=eud.get(a[2],[])
			var matched=m.size()>=3 and m[1]==a[1] and m[2]==a[2] and e.size()>=81 and e[79]==a[3] and e[80]==a[3]
			var valid=matched and verifier._check_model(a[3]).ok
			var temp={}
			if valid:
				for leaf in Raw.MODEL_FILES:
					var rel="c3/monster/"+a[3]+"/"+leaf;var path=Safe.file(base,rel)
					if path=="":valid=false;break
					var hash=FileAccess.get_sha256(path)
					if hash.length()!=64:valid=false;break
					temp[rel]=[path,hash]
			if valid:
				pins.merge(temp,true)
				approved[k].append({"monster_id":a[0],"name":a[1],"type_id":a[2],"look":a[3],"avatar":"monster_"+a[3],"trial_candidate":true})
			report.append({"group":k,"id":a[0],"name":a[1],"type":a[2],"look":a[3],"raw_match":matched,"model_ok":valid,"evidence":"visible_named_historical_example" if a[4] else "adjacent_source_candidate_only"})
func current()->bool:
	for rel in pins:
		var q=pins[rel];var path=Safe.file(root,rel)
		if path!=q[0] or FileAccess.get_sha256(path)!=q[1]:return false
	return true
func mix(target:int,base:Array)->Array:
	var key="early" if target<=13 else "mid" if target<=16 else "upper"
	var pool=approved.get(key,[])
	var out=base.duplicate(true)
	for i in mini(pool.size(),out.size()):
		var a=pool[(i+target-12)%pool.size()]
		out[i]=a.duplicate(true)
	return out
