extends SceneTree
## Read-only, -- --asset-root=/... --verified-slot=/... --final-slot=/...
const P=preload("res://game/pet_soul_pact.gd")
var got=0;var failed=[]
func ck(x:bool,s:String):got+=1;if not x:failed.append(s)
func _initialize():
	var args={}
	for a in OS.get_cmdline_user_args():
		var pos=a.find("=");if pos>2:args[a.left(pos)]=a.substr(pos+1)
	var old=str(args.get("--verified-slot",""));var new_=str(args.get("--final-slot",""));var root_=str(args.get("--asset-root",""))
	if old==new_ or not FileAccess.file_exists(old) or not FileAccess.file_exists(new_):quit(2);return
	var dig=[FileAccess.get_sha256(old),FileAccess.get_sha256(new_)];var b=JSON.parse_string(FileAccess.get_file_as_string(old)).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(new_)).profile
	var h=P.ledger(p);var birth=b.pets.hatched_7.birth6.uid;var serial=P.source_sig(root_)
	ck(b.gold==576 and p.gold==536 and p.wins==10,"real 10 wins, 576 minus three goods")
	ck(p.pets==b.pets and p.inventory==b.inventory and p.xp==b.xp and p.fusion_grass==b.fusion_grass,"all ten individuals, attributes, stock and experience unchanged")
	ck(h.get("data",{}).get("events",[]).size()==6,"six valid signed scope receipts")
	if h.get("data",{}).get("events",[]).size()==6:
		var ops=[];var fees=[];var ids=[]
		for e in h.data.events:
			ops.append(e.op);fees.append(int(e.cost));ids.append(e.item)
			ck(e.src==serial and (e.uid=="" if e.op=="buy" else e.uid==birth and e.type=="402700"),"real source and immutable target: "+e.op)
		ck(ops==["buy","sign","buy","release","buy","renew"] and fees==[10,0,20,0,10,0] and ids==[P.SIGN,P.SIGN,P.BOOK,P.BOOK,P.SIGN,P.SIGN],"only exact priced material used once in order")
		ck(h.states[birth].state=="bound" and P.next_due(p)==0 and P.matured(p,int(h.last)+P.WAIT).is_empty(),"renewal stopped the deadline")
		var wait=p.duplicate(true);wait[P.KEY].events=wait[P.KEY].events.slice(0,4)
		var t=int(wait[P.KEY].events[-1].t);var due=t+P.WAIT
		ck(P.next_due(wait)==due and P.matured(wait,due-1).is_empty(),"read-only snapshot of actual waiting receipt stays bound until exactly five days")
		var terminal=P.matured(wait,due)
		ck(not terminal.is_empty() and P.protection(terminal,terminal.pets.hatched_7)=="" and P.matured(terminal,t).is_empty(),"pure replay at exact boundary releases; rollback cannot revive")
		same(live_reason(p,"hatched_7")!="" and live_reason(p,"hatched_10")=="" ,"same species different owner-owned UID protection")
	ck(dig==[FileAccess.get_sha256(old),FileAccess.get_sha256(new_)],"no input modified")
	print("PET_PACT_COLD ",JSON.stringify({"checks":got,"fail":failed,"seed":dig[0],"final":dig[1]}));quit(int(not failed.is_empty()))
func live_reason(p:Dictionary,k:String)->String:return P.protection(p,p.pets[k])
func same(x:bool,s:String):ck(x,s)
