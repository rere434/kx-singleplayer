extends SceneTree
const Fee=preload("res://game/altar_spirit_grass.gd")
const Shop=preload("res://game/local_spirit_shop.gd")
const PG=preload("res://game/progression.gd")
const RB=preload("res://rules/rule_book.gd")
var count=0
var bad=[]
func ck(x:bool,s:String):
	count+=1
	if not x:bad.append(s);push_error(s)
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var root_=args[0];var seed=args[1];var root_sig=FileAccess.get_sha256(seed)
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var original=p.duplicate(true)
	var b=RB.new();ck(b.setup().ok,"rules");var g=PG.new().setup(b)
	ck(g.initials.open(root_).ok,"actual local individual source")
	ck(Fee.enabled() and Fee.source_signature(root_).length()==64 and Fee.source_signature("")=="","source/seven original strings plus real unique item and 5670")
	var main="hatched_10";var donor="hatched_7"
	var req=g.fusion_preview(p,main,donor)
	ck(req.code=="grass" and req.daily_used==6 and req.grass_cost==1 and req.grass_available==0,"real original grass spent on sixth, next is also subject to fee")
	var q=g.fusion_preview(p,main,donor,"",true,true)
	ck(q.ok and q.get("basis")=="individual6" and q.get("altar_spirit",{}).get("before")==48,"real two owned reserve UIDs, earned 48 ordinary spirit; not earned immortal or tutorial")
	if not q.ok:print("QUOTE_BLOCK ",q);quit(1);return
	var ticket=q.altar_spirit
	ck(ticket.ordinal==7 and ticket.cost==10 and ticket.after==38 and ticket.main==p.pets[main].birth6.uid and ticket.aux==[p.pets[donor].birth6.uid],"bound explicit quote for seventh only")
	ck(p.pets[main].total_stars==0 and q.total_stars>=5 and p.pets[main].level==51 and p.pets[donor].level==51,"earned LOCAL assessed stars only; no native ordinary stars invented")
	ck(not g.fuse(p,main,donor).ok and p==original,"ordinary confirm never silently spends money")
	var altered=ticket.duplicate(true);altered.cost=1
	ck(not g.fuse(p,main,donor,"",true,altered).ok and p==original,"stale/wrong fee can never commit")
	var x=p.duplicate(true);x.fusion_grass=1
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok and g.fusion_preview(x,main,donor).ok,"hold real/legacy material goes solely to old method")
	x=p.duplicate(true);x.inventory["8000020"]=1
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok,"unexplained physical material is not no grass")
	x=p.duplicate(true);x.pets[main].fusion_daily.used=4
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok and g.fusion_preview(x,main,donor).grass_cost==0,"fifth/free path cannot spend")
	x=p.duplicate(true);x[Shop.KEY].balance=9;x[Shop.KEY].earned=9;x[Shop.KEY].daily=9
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok,"nine ordinary spirits cannot borrow other currencies")
	x=p.duplicate(true);x.pets[donor].deployed=true
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok and g.fusion_preview(x,main,donor).code=="deployed","real source deployed flag not overridden")
	ck(not g.fusion_preview(p,main,main,"",true,true).ok and not g.fusion_preview(p,main,[donor,donor],"",true,true).ok,"main/duplicate cannot be offered")
	ck(not g.fusion_preview(p,main,"starter","",true,true).ok and not g.fusion_preview(p,main,"hatched_8","",true,true).ok,"wrong species and underlevel locked")
	x=p.duplicate(true);x[Fee.Key]={"v":-1}
	ck(not g.fusion_preview(x,main,donor,"",true,true).ok,"corrupt receipt does not open fallback")
	ck(not g.fusion_preview(p,main,donor,"2099-12-31",true,true).ok,"never pay from a bypassed daily calendar")
	ck(original==p and root_sig==FileAccess.get_sha256(seed),"real seed byte exact after read-only guards")
	print("ALTAR_SPIRIT_GUARD ",JSON.stringify({"checks":count,"failed":bad,"earned":ticket.before,"day":ticket.day,"original_stars":p.pets[main].total_stars,"local_effective":q.total_stars,"ordinal":ticket.ordinal}));quit(0 if bad.is_empty() else 1)
