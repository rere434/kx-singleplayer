extends SceneTree
const I=preload("res://game/cooking_market_guide.gd")
const UI=preload("res://app/cooking_market_guide.gd")
var n=0
var bad=[]
func ck(v,msg):n+=1;if not v:bad.append(msg);printerr("FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var m=I.new();var t=Time.get_ticks_msec();ck(m.open(a[0]),"open verified full 5670 source index: "+m.why)
	if not bad.is_empty():quit(1);return
	var ms=Time.get_ticks_msec()-t
	ck(m.towns.size()==15 and m.sellers.size()==225 and m.items.size()==314 and m.inputs.size()==304,"actual 15 city domains / 225 shelves /314 native goods /304 positive recipe inputs")
	var totals={};var aliases=0;var miss=0
	for id in m.sellers:
		var s=m.sellers[id];totals[s.domain]=int(totals.get(s.domain,0))+1
		if s.marker!=s.title:aliases+=1
	for id in m.inputs:
		if m.for_item(id).is_empty():miss+=1
	ck(totals.values().count(15)==15 and miss==0 and aliases==218,"all inputs covered; numeric join, not 218 differing displayed names")
	ck(m.towns["100101"]=={"id":"100101","name":"福州","path":"map/map/cb-fuzhou.dmap","physical":"cb-fuzhou"} and m.towns["100102"].name=="厦门","discriminate original city domains")
	ck(m.sellers["6977"].stock==["4222010","4222030"] and m.sellers["6977"].cell==[537,549] and m.sellers["6977"].domain=="100101" and m.sellers["6977"].title=="米商","Fuzhou rice seller")
	ck(m.items["4222010"].name=="小麦" and m.items["4222010"].price==250 and m.items["4222030"].price==250 and m.items["4240020"].price==500,"raw prices from original item table, not cooking co-pay")
	ck("6989" in m.for_item("4240020") and not "6977" in m.for_item("4240020") and not m.inputs.has("4135103") and not m.items.has("4251020"),"same-item seller lookup excludes wheat counter/finished dishes/herbs")
	var unready=0
	for domain in m.towns:
		if m.terrain_label(domain).begins_with("本机未"):unready+=1
	ck(unready==15,"all original cooked-goods town maps absent in provided cloud sample")
	t=Time.get_ticks_msec();var reused=I.new();ck(reused.open(a[0]) and reused.current(true) and reused.sellers==m.sellers,"warm reopen with strict byte checks");var ms2=Time.get_ticks_msec()-t
	var ui=UI.new();root.add_child(ui);ui.open_for(a[0],{"name":"面粉","ingredients":{"4222010":1}});await process_frame
	ck(ui.mats.item_count==1 and ui.merchants.item_count>=15 and ui.rows.has("6977") and ui.mats.get_item_text(0).contains("250"),"open actual guide, render original ingredient, source price and choices")
	ui._detail(ui.rows.find("6977"));ck(ui.info.text.contains("100101") and ui.info.text.contains("6977") and ui.info.text.contains("未导入"),"select Fuzhou source shelf/locked missing map")
	print("FOOD_MARKET_GUIDE ",JSON.stringify({"checks":n,"errors":bad,"first_ms":ms,"warm_deep_twice_ms":ms2}));ui.queue_free();await process_frame;quit(0 if bad.is_empty() else 1)
