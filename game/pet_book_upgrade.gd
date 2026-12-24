extends RefCounted
const G=preload("res://game/pet_book_ranks.gd")
const Study=preload("res://game/pet_book_study.gd")
var pending={};var bound={};var n=0
func cancel():pending={};bound={}
func inspect(p:Dictionary,key:String,bid:String,path:String,ledger)->Dictionary:
	var policy=G.settings();var s=Study.source(path);var who=Study.N.subject(p,key,ledger)
	if not who.ok:return who
	var other=bid!=G.SKU
	var family_policy=G.Family.settings() if other else {}
	if (other and (not G.Family.KEYS.has(bid) or not family_policy.get("enabled",false))) or policy.is_empty() or not policy.enabled:return G.no("本规则尚未开放该技能的原升阶。")
	var src=G.source(s);var stock=G.wallet(p,s);var learned=Study.learned(p,p.pets[key],s)
	if src.is_empty() or stock.is_empty() or not learned.get("ok"):return G.no("本机缺升阶原表或实物来源不一致，保留存档。")
	if not learned.rows.has(bid):return G.no("请选择这只幻兽实际学会的对应兽诀，不可用同名内丹代替。")
	var stages=src.stages if not other else G.Family.sources(s).get(bid,{})
	if not stages.has(1) or not stages.has(2):return G.no("本机缺少这项兽诀的精确等级、原说明或状态行。")
	var pr=G.progress(stock,who.uid,bid);var t=int(pr.rank);var skill=str(learned.rows[bid].title)
	if t>=9:return G.no(skill+"原九级已满。")
	var mat=G.book(t);var row=src.materials[mat];var count=int(p.inventory.get(mat,0));var booked=""
	var order=2147483647
	for id in stock.record.bought:
		var b=stock.record.bought[id]
		if b.sku==mat and not stock.used.has(id) and int(b.serial)<order:booked=id;order=int(b.serial)
	var base=int(policy.first_base if t==1 else policy.other_base);var step=200 if t==1 else int(policy.other_increment)
	var upper=int(policy.max_rank)
	if other:
		var field=str(G.Family.KEYS[bid]);base=int(family_policy[field+"_base"]);step=int(family_policy[field+"_increment"]);upper=2
	var chance=mini(1000,base+int(pr.fails)*step)
	return {"ok":true,"available":t<upper and booked!="","enabled_tier":t<upper,"uid":who.uid,"name":who.name,"rank":t,"target":t+1,"skill":skill,"raw_rate":stages[t].raw_rate,"pct":stages[t].value,"next_pct":stages.get(t+1,stages[t]).value,"stage_sig":stages[t].signature,"item":mat,"title":row.name,"price":row.price,"count":count,"ticket":booked,"learn":p.pets[key][Study.MARK][bid],"base":base,"step":step,"fails":pr.fails,"chance":chance,"policy":policy,"family_policy":family_policy}
func quote(p:Dictionary,key:String,bid:String,path:String,ledger)->Dictionary:
	cancel();var v=inspect(p,key,bid,path,ledger)
	if not v.ok:return v
	if not v.available:return G.no("该阶段当前未开放。" if not v.enabled_tier else "没有从本人原货架取得的"+v.title+"；不会自动扣灵石。")
	n+=1;bound=p;pending={"token":n,"v":v,"key":key,"bid":bid,"path":path,"before":p.duplicate(true)}
	return {"ok":true,"token":n,"message":"确认用一份%s提升%s的%s？当前成功率%.1f%%；失败也消耗实物，增加下一次成功率。"%[v.title,v.name,v.skill,v.chance/10.]}
func commit(p:Dictionary,token:int,ledger,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(p,bound) or pending.token!=token or not writer.is_valid():return G.no("请重新确认，未消耗宝典。")
	var q=pending;cancel();var s=Study.source(q.path)
	if s==null or G.source(s,true).is_empty() or p!=q.before or inspect(p,q.key,q.bid,q.path,ledger)!=q.v:return G.no("存档、目标、开关、来源或技能已变化，未消耗实物。")
	var v=q.v;var a=G.wallet(p,s);if a.is_empty() or not v.available:return G.no("实物或个体记录已改变。")
	var c=p.duplicate(true);var roll=G.draw(v.ticket,v.learn,int(v.rank),int(v.fails));var won=roll<int(v.chance)
	var attempt={"coupon":v.ticket,"learn":v.learn,"uid":v.uid,"rank":v.rank,"failures":v.fails,"stage_sig":v.stage_sig,"base":v.base,"step":v.step,"chance":v.chance,"draw":roll,"won":won}
	if q.bid!=G.SKU:attempt.book=q.bid
	a.record.used.append(attempt);c[G.KEY]=a.record
	if int(c.inventory[v.item])==1:c.inventory.erase(v.item)
	else:c.inventory[v.item]=int(c.inventory[v.item])-1
	if G.wallet(c,s).is_empty():return G.no("候选记录未守恒，不消费、不升阶。")
	var out=writer.call(c);if not out is Dictionary or not out.get("ok",false):return G.no("保存失败，本次尝试不扣实物。")
	p.assign(c)
	return {"ok":true,"won":won,"rank":v.target if won else v.rank,"attempt":attempt,"message":"成功升至%d级，%s原效果为%d%%。"%[v.target,v.skill,v.next_pct] if won else "本次失败，已扣一本；下次概率提高%.1f个百分点（不超过100%%）。"%(v.step/10.)}
