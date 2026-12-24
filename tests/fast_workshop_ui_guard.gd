extends "res://tests/golden_purse_guard.gd"
const Bk=preload("res://rules/rule_book.gd")
const A=Mall.State
const Action=preload("res://app/workshop_interactions.gd")
const Inter=preload("res://app/interaction_policy.gd")
var writes=0;var deny=false
func write(_v):
	writes+=1
	return {"ok":not deny}
func done():print("FAST_WORKSHOP_GUARD ",JSON.stringify({"checks":count,"errors":errors,"isolated_writes":writes,"real_slot_writes":0}));quit(0 if errors.is_empty() else 1)
func choose(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=int(i/40);pg.refresh();pg.cells[i%40].pressed.emit();return pg.chosen==id
func tier(pg,n:int)->bool:
	for i in pg.material_picker.item_count:
		if int(pg.material_picker.get_item_metadata(i))==n:
			pg.material_picker.select(i);pg.material_picker.item_selected.emit(i);return pg.material_rank==n
	return false
func evidence(pg,id:String,key:String)->String:
	var i=pg.ids.find(id)
	if i<0:return ""
	for row in pg.cells[i%40].detail_snapshot().get("rows",[]):
		if row.get("label")==key:return str(row.get("value"))
	return ""
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-fast-workshop-guard-"):quit(3);return
	var src=args[0];var sha=FileAccess.get_sha256(args[1]);var orig=Disk.unpack_slot(Disk.read_json(args[1]).value).profile;var p=orig.duplicate(true)
	var item="110013";var mark=A.record(p,item)
	if not ck(mark.uid==1 and mark.rank==8 and mark.wear==10 and p.gold==288 and A.inspect(p).stones==1,"actual prior +8 original paid pendant with real wear and one old +1 stone"):done();return
	var b=Bk.new();b.setup();b.load_accessories(src);b.load_quality(src);b.armor.load_local(src,b.quality_source.armor_grade);b.load_sockets(src);b.load_durability(src);b.load_additions(src)
	root.size=Vector2i(1280,800)
	var rp=preload("res://app/repair_page.gd").new();rp.ordinary_shop=true;rp.persist_profile=write;root.add_child(rp);rp.setup(p,src);await process_frame
	if not ck(choose(rp,item),"actual existing ordinary repair window and source item"):done();return
	var quote=rp.system.preview(p,"normal",item)
	if not ck(quote.ok and quote.cost>0 and quote.cost<5000 and evidence(rp,item,"独立实物")=="#1" and evidence(rp,item,"剩余耐久").contains("/") and writes==0,"native UID and real wear facts in the shared read-only repair tooltip"):done();return
	var initial=p.duplicate(true);deny=true;rp.normal_button.pressed.emit();deny=false
	ck(writes==1 and p==initial and rp.token==0,"normal low fee direct existing callback with denied writer, no ghost charge")
	rp.normal_button.pressed.emit()
	if not ck(writes==2 and p.gold==initial.gold-quote.cost and A.record(p,item).uid==1 and A.record(p,item).rank==8 and A.record(p,item).wear==0 and not rp.confirm.visible,"normal repair immediately consumes exact original fee, no gear replacement or rank change"):done();return
	rp.confirm.pressed.emit();ck(writes==2,"hidden old confirmation signal cannot repeat the normal payment")
	rp.free();await process_frame
	var add=preload("res://app/addition_page.gd").new();add.persist_profile=write;root.add_child(add);add.setup(p,src,b.addition_source);await process_frame
	if not ck(tier(add,1),"actual normal +1 material selector"):done();return
	var start=p.duplicate(true);var buy=add.system.preview(p,"buy","",1)
	add.buy_button.pressed.emit()
	if not ck(writes==3 and p.gold==start.gold-buy.fee and A.material_quantity(A.inspect(p),"packs",1)==1 and not add.confirm.visible,"real normal one-pack purchase uses existing exact quote fee and ranked ledger"):done();return
	add.open_button.pressed.emit()
	ck(writes==4 and A.material_quantity(A.inspect(p),"packs",1)==0 and A.material_quantity(A.inspect(p),"stones",1)==2 and not add.confirm.visible and p.gold==start.gold-buy.fee,"deterministic low +1 package opens exactly once without another charge")
	if not ck(choose(add,item),"actual same already-upgraded pendant selectable"):done();return
	var saved=p.duplicate(true)
	add.add_button.pressed.emit()
	ck(add.token>0 and add.confirm.visible and p==saved and writes==4,"ordinary +1 is still a permanent real enhancement; one explicit confirm and no auto consume")
	add.cancel.pressed.emit()
	# Controlled sufficient balance, no saved money. Verify high-grade +8
	# material purchase/open still explicitly confirm even if local price below
	# generic threshold; do not consume or write it.
	p.gold=5000;add.refresh()
	if not ck(tier(add,8),"actual original +8 source rank present"):done();return
	var hi=p.duplicate(true);add.buy_button.pressed.emit()
	ck(add.confirm.visible and add.token>0 and p==hi and writes==4,"high actual graded +8 purchase requires one explicit confirmation")
	add.cancel.pressed.emit()
	var state=A.inspect(p);A.material_set(state,"packs",8,1);p[A.KEY]=state;p.inventory["2010037"]=1;hi=p.duplicate(true);add.refresh()
	add.open_button.pressed.emit()
	ck(add.confirm.visible and add.token>0 and p==hi and writes==4,"valuable +8 package open retains one confirmation, no automatic stone change")
	add.cancel.pressed.emit();p.assign(saved.duplicate(true));add.free();await process_frame
	var qp=preload("res://app/quality_page.gd").new();qp.persist_profile=write;root.add_child(qp);qp.setup(p,src,b.quality_source,b.socket_source,b);await process_frame
	if not ck(choose(qp,item),"actual grade3 original item in quality page"):done();return
	var q0=qp.system.preview(p,"buy",item);var gold0=int(p.gold)
	qp.buy_btn.pressed.emit()
	if not ck(q0.ok and writes==5 and p.gold==gold0-q0.fee and p.inventory.get("8003013")==1 and not qp.confirm.visible,"normal quality material purchase direct at actual local fee"):done();return
	saved=p.duplicate(true);qp.mend_btn.pressed.emit()
	ck(qp.token>0 and qp.confirm.visible and p==saved and writes==5,"actual improvement remains an explicit irreversible confirmation")
	qp.cancel.pressed.emit();qp.free();await process_frame
	var sp=preload("res://app/socket_page.gd").new();sp.persist_profile=write;root.add_child(sp);sp.setup(p,src,b.socket_source);await process_frame
	if not ck(choose(sp,item),"real original marked accessory in socket window"):done();return
	var d=sp.system.preview(p,"buy_drill",item,sp.chosen_gem,1);gold0=int(p.gold)
	sp.drill_button.pressed.emit()
	if not ck(d.ok and writes==6 and p.gold==gold0-d.cost and p.inventory.get(A.DRILL)==1 and not sp.confirm.visible,"ordinary drill material directly procured through actual quote and source"):done();return
	saved=p.duplicate(true);sp.open_button.pressed.emit()
	ck(sp.token>0 and sp.confirm.visible and p==saved and writes==6,"actual opening of a gear hole remains a clear confirmation")
	sp.cancel.pressed.emit()
	var blood=sp.system.preview(p,"buy_blood3",item,sp.chosen_gem,1);gold0=int(p.gold)
	sp.request("buy_blood3")
	if not ck(blood.ok and writes==7 and p.gold==gold0-blood.cost and p.inventory.get(A.BLOOD3)==1 and not sp.confirm.visible,"ordinary three-blood pack purchase charged exact actual fee"):done();return
	sp.request("open_blood3")
	ck(writes==8 and not p.inventory.has(A.BLOOD3) and p.inventory.get(A.BLOOD)==3 and p.gold==gold0-blood.cost and not sp.confirm.visible,"deterministic known three-stone open does not duplicate/payment")
	sp.free()
	var policy=Inter.settings()
	ck(Action.direct("forge",{"ok":true,"token":1,"op":"buy_stone","fee":40}) and Action.direct("refine",{"ok":true,"token":1,"op":"buy","fee":54}) and Action.direct("attach",{"ok":true,"token":1,"op":"buy","cost":30}) and Action.direct("gem_fusion",{"ok":true,"token":1,"op":"buy_fusion_input","cost":24}),"safe explicit domains classify known low-price supply quotes")
	ck(not Action.direct("forge",{"ok":true,"token":1,"op":"forge","fee":0}) and not Action.direct("refine",{"ok":true,"token":1,"op":"refine","fee":0}) and not Action.direct("attach",{"ok":true,"token":1,"op":"roll","cost":0}) and not Action.direct("repair",{"ok":true,"token":1,"op":"special","cost":0}) and not Action.direct("socket",{"ok":true,"token":1,"op":"replace","cost":0}) and not Action.direct("gem_fusion",{"ok":true,"token":1,"op":"fuse","cost":0}),"unknown/actual random or irreversible operations never auto-confirm")
	policy.confirm_ordinary=true
	ck(not Action.direct("repair",{"ok":true,"token":1,"op":"normal","cost":1},policy) and not Action.direct("quality",{"ok":true,"token":1,"op":"buy","fee":5000}) and not Action.direct("quality",{"ok":true,"token":1,"op":"buy","fee":-2}) and not Action.direct("quality",{"ok":true,"op":"buy","fee":2}),"explicit UI opt-in, threshold, invalid fee and missing quote all preserve review/no auto-submit")
	ck(FileAccess.get_sha256(args[1])==sha,"actual historical slot byte-identical throughout")
	done()
