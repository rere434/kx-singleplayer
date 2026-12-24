extends SceneTree
const Proof=preload("res://world/shop_proof.gd")
const R=preload("res://game/equipment_refine_smith.gd")
const A=preload("res://game/equipment_attach_smith.gd")
const RS=preload("res://game/equipment_refine_source.gd")
const AttachSource=preload("res://game/equipment_attach_source.gd")
var n=0;var errors=[]
func ck(q,m):
	n+=1;if not q:errors.append(m);printerr("FAIL ",m)
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path():quit(3);return
	var proof=Proof.new();proof.load_facts(args[0]);var rec=proof.records.get("11964",{});var lu=proof.records.get("2910",{})
	ck(rec.get("cell")==[231,274] and rec.get("domain")=="1000" and rec.get("nickname")=="仙器灵光仙","dual native service location")
	ck(rec.get("kind")=="temper_site" and rec.get("quest")=="","not a merchant/quest")
	ck(lu.get("map_pin")==rec.get("cell") and lu.get("cell")==[224,269] and not rec.has("map_pin"),"same physical square as different NPC flag, not that shop")
	ck(proof.current(true,"temper_site"),"raw nav+NPC+domain source matches, no fabricated flag/quest")
	var names=proof._rows(proof._text(proof._load("NpcID.dat")));var allrows=proof._rows(proof._text(proof._load("MapDestination.ini")));var rows=[]
	for r in allrows:
		if r.sect in Proof.TEMPER_ROUTES:rows.append(r)
	ck(rows.size()==2 and not proof.temper_record(names,rows).is_empty(),"both actions required, neither replaces other")
	ck(proof.temper_record(names,rows.slice(0,1)).is_empty(),"partial route rejected")
	for key in ["npcid","type","mapid","pos","mark"]:
		var copy=rows.duplicate(true);copy[0][key]="invalid";ck(proof.temper_record(names,copy).is_empty(),"inexact "+key)
	var dup=rows.duplicate(true);dup.append(rows[1]);ck(proof.temper_record(names,dup).is_empty(),"ambiguous duplicate rejected")
	ck(proof.temper_record([],rows).is_empty(),"nameless route denied")
	var refine=RS.new();var attach=AttachSource.new()
	ck(refine.load_local(args[0]) and refine.CHANCE_BP==6500 and refine.rows.size()==121 and refine.effect(32,"atk",3).value==396 and refine.effect(33,"atk",3).value==409,"original 0-120, 65%, same official skill-screen anchor columns")
	ck(attach.load_local(args[0]) and attach.rows.size()==6 and attach.layout.size()==10,"all six source materials plus ten native layout entries")
	var a=A.new();a.onsite=true;var r=R.new();r.onsite=true
	ck(a.preview({},"buy").code=="site" and not a.quote({},"buy").ok and a.pending.is_empty(),"attach has no purchase even direct calls")
	ck(r.preview({},"buy").code=="site" and not r.quote({},"buy").ok and r.pending.is_empty(),"refine has no purchase even direct calls")
	var h=preload("res://world/merchant_host.gd").new();ck(not h.verified_marker("1000","11964",Vector2i(231,274)),"navigation only; no made-up map icon");h.free()
	print("TEMPERING_COUNTER_GUARD ",JSON.stringify({"checks":n,"errors":errors,"original_city_present":proof.installed}));quit(0 if errors.is_empty() else 1)
