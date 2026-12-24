extends RefCounted
const B=preload("res://game/pet_book_study.gd")
const A=preload("res://game/pet_book_archive.gd")
const G=preload("res://game/pet_book_ranks.gd")
var gen=0;var q={};var bound={}
func cancel():q={};bound={}
func inspect(p:Dictionary,k:String,bid:String,ledger,path:String)->Dictionary:
	var cf=A.cfg();if not cf.get("enabled",false):return B.no("本机遗忘关闭或配置无效。")
	var who=B.N.subject(p,k,ledger);if not who.ok:return who
	var s=B.source(path);if s==null or not s.facts.has(bid):return B.no("缺少原技能或物品外键。")
	var pet=p.pets[k];var stock=B.wallet(p);var active=B.learned(p,pet,s)
	if stock.is_empty() or not active.get("ok") or not active.rows.has(bid):return B.no("只能遗忘这只宠确实曾经消耗兽诀学到的技能。")
	var coupon=pet[B.MARK][bid];var idx=A.index(p,stock.tickets)
	if idx.is_empty() or idx.by.has(coupon) or idx.rows.size()>=4096:return B.no("遗忘档案无效或已达上限。")
	var stage={"rank":1,"fails":0}
	if p.has(G.KEY):
		var g=G.wallet(p,s);if g.is_empty():return B.no("原升阶票据不能完整核对，不允许遗忘。")
		stage=G.progress(g,who.uid,bid)
	if int(stage.rank)!=1:return B.no("只开放一级遗忘；高阶如何继承未证，原有升阶和材料不会被清除。")
	if not B.Role._exact_int(p.get("gold"),0,2000000000) or int(p.gold)<int(cf.gold_fee):return B.no("本机银两不足或记录不合法，未遗忘。")
	return {"ok":true,"uid":who.uid,"name":who.name,"type":who.type,"book":bid,"skill":s.facts[bid].skill,"title":s.facts[bid].title,"ticket":coupon,"fee":int(cf.gold_fee),"fails":int(stage.fails),"serial":idx.rows.size()+1,"others":active.rows.size()-1}
func quote(p:Dictionary,k:String,bid:String,ledger,path:String)->Dictionary:
	cancel();var v=inspect(p,k,bid,ledger,path);if not v.ok:return v
	gen+=1;bound=p;q={"n":gen,"before":p.duplicate(true),"view":v,"k":k,"bid":bid,"path":path}
	return {"ok":true,"token":gen,"view":v,"message":"确定让%s忘记一级「%s」？不退书、不退购书灵石；重新学习需要另一份原书。失败加成不继承。本次本机费用：%d 银两（原费未证）。"%[v.name,v.title,v.fee]}
func commit(p:Dictionary,token:int,ledger,save:Callable)->Dictionary:
	if q.is_empty() or q.n!=token or not is_same(bound,p) or not save.is_valid():return B.no("请重新确认，未遗忘。")
	var pending=q;cancel();var v=pending.view;var s=B.source(pending.path)
	if p!=pending.before or s==null or not s.current(true) or v!=inspect(p,pending.k,pending.bid,ledger,pending.path):return B.no("角色、来源、报价或宠物已变，未遗忘。")
	var a=p.duplicate(true);var d=B.wallet(a);var idx=A.index(a,d.tickets);var pet=a.pets[pending.k]
	A.retire(a,v.ticket,v.book,v.uid,v.fee,v.fails,idx);a.gold=int(a.gold)-int(v.fee);pet[B.MARK].erase(v.book)
	if pet[B.MARK].is_empty():pet.erase(B.MARK)
	var live=B.learned(a,pet,s)
	if B.wallet(a).is_empty() or not live.ok or live.rows.has(v.book) or live.rows.size()!=v.others or (a.has(G.KEY) and G.wallet(a,s).is_empty()):return B.no("候选学习或宝典账本不一致，未更改。")
	var result=save.call(a);if not result is Dictionary or not result.get("ok",false):return B.no("保存失败，没有遗忘、退书或扣费。")
	p.assign(a);return {"ok":true,"message":"%s已忘记%s，空出1格；旧购书收据已保留。"%[v.name,v.title]}
