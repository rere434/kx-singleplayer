extends SceneTree
const DB=preload("res://app/persistence.gd")
const Smith=preload("res://game/socket_smith.gd")
const State=preload("res://game/addition_state.gd")
const Terms=preload("res://game/gem_operation_terms.gd")
const Policy=Smith.LOCAL
var errors=[];var n=0;var captured={}
func check(ok,msg):
	n+=1;if not ok:errors.append(msg);printerr("FAIL ",msg)
func accept(c):captured=c.duplicate(true);return {"ok":true}
func same(a,b):return preload("res://quests/bamboo_trial/trial.gd").same_data(a,b)
func opt(d):
	var f=FileAccess.open(Policy,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if args.size()!=2 or not home.get_file().begins_with("kx-gem-terms-") or not ProjectSettings.globalize_path(Policy).begins_with(home+"/") or FileAccess.file_exists(Policy):quit(3);return
	var src=args[0];var original=DB.unpack_slot(DB.read_json(args[1]).value).profile;var p=original.duplicate(true);var id="140030";var svc=Smith.new();var t=Terms.new()
	check(t.load_local(src) and t.current(true) and t.FEE==10000,"native shop terms, discard confirmation and four source button frames")
	if not svc.setup(src) or not check_seed(p):quit(4);return
	check(svc.policy.allow_gem_removal and svc.policy.inlay_fee_mode=="local" and svc.policy.inlay_silver==0 and svc.policy.gem_removal_silver==0,"default legacy fees remain intact")
	for i in [0,3]:check(not svc.preview(p,"remove_gem",id,"",i).ok,"nonexistent socket rejected")
	for pair in [[1,"8001016"],[2,"8001010"]]:
		var first=svc.preview(p,"remove_gem",id,"",pair[0]);check(first.ok and first.material==pair[1] and first.consume==0 and first.cost==0 and first.piece.uid==7 and first.piece.socket.holes==2,"correct actual socket ID / UID / zero loose inventory consumption")
	check(same(original,p),"preview changes nothing")
	var q=svc.quote(p,"remove_gem",id,"",2);var token=q.token;svc.cancel();check(not svc.commit(p,token,accept).ok and captured.is_empty() and same(original,p),"cancellation and stale token harmless")
	q=svc.quote(p,"remove_gem",id,"",2);check(not svc.commit(p,q.token,func(_c):return {"ok":false}).ok and same(original,p),"failed write keeps original stone")
	q=svc.quote(p,"remove_gem",id,"",2);opt({"allow_gem_removal":false});check(not svc.commit(p,q.token,accept).ok and captured.is_empty() and same(original,p),"config switch revokes prior quote")
	svc.policy=Smith.settings();check(not svc.preview(p,"remove_gem",id,"",2).ok,"closed mode no destructive action")
	opt({"inlay_fee_mode":"original","gem_removal_silver":7});svc.policy=Smith.settings()
	q=svc.quote(p,"remove_gem",id,"",2);check(q.ok and q.cost==7 and q.material=="8001010","custom discard price is independent of 10000 and 12")
	if not q.ok or not svc.commit(p,q.token,accept).ok:quit(5);return
	var piece=State.record(p,id);var expected=State.record(original,id).duplicate(true);expected.socket.gem2=""
	check(same(piece,expected) and p.gold==9019 and same(p.inventory,original.inventory) and same(p.local_paired_jewelry_v1,original.local_paired_jewelry_v1),"in-memory verified candidate modifies only selected socket and isolated test fee; no bag stone/no twin changes")
	check(not svc.preview(p,"remove_gem",id,"",2).ok,"empty socket cannot pay twice")
	check(svc.preview(p,"inlay",id,"8001010",2).code=="funds","original-mode inlay quotes 10000 before missing stock, not 7")
	opt({"inlay_fee_mode":"local","inlay_silver":2,"gem_removal_silver":3});svc.policy=Smith.settings()
	check(svc.preview(p,"inlay",id,"8001010",2).code=="gem","local inlay still requires a real loose stone; removed stone was not returned")
	check(svc.preview(p,"remove_gem",id,"",1).cost==3,"other socket still independently eligible")
	opt({"inlay_fee_mode":"bad"});check(Smith.settings().is_empty(),"unknown amount mode rejected")
	opt({"gem_removal_silver":-1});check(Smith.settings().is_empty(),"negative removal fee not accepted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Policy))
	check(same(DB.unpack_slot(DB.read_json(args[1]).value).profile,original),"input save remained read only")
	print("GEM_OPERATION_TERMS_GUARD ",JSON.stringify({"checks":n,"fail":errors,"transactions":"memory only"}));quit(0 if errors.is_empty() else 1)
func check_seed(p):return p.wins==35 and p.gold==9026 and State.record(p,"140030").uid==7 and State.record(p,"140030").socket.gem2=="8001010" and p.has("local_paired_jewelry_v1")
