extends SceneTree
const Rules=preload("res://rules/rule_book.gd")
const Prog=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
var failed:Array=[]
var checks:=0
func ck(x:bool,s:String):checks+=1;if not x:failed.append(s);push_error(s)
func _initialize():
	var rb=Rules.new()
	ck(rb.setup().ok,"资源可加载")
	if rb.values.is_empty():quit(1);return
	ck(rb.setup(JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"))).ok,"JSON 默认可重放")
	ck(rb.values.fusion_rate==.75,"比例默认75%")
	for bad in [{"fusion_rate":-1},{"mystery":12},{"fusion_rate":"0.75"},{"hp_wave_min":1001},{"fusion_consume":1},{"reward_gold":1.5},{"fusion_formula":"exec"}]:
		ck(not rb.setup(bad).ok,"拒绝非法字段/值"+str(bad))
	ck(rb.values.fusion_rate==.75 and rb.values.hp_wave_min==100,"拒绝不改旧值")
	var pg=Prog.new().setup(rb);var p=pg.new_profile()
	var preview=pg.fusion_preview(p);ck(preview.ok and preview.gains=={"hp":30,"atk":15,"def":0,"spd":0},"只吸更高值的75%，不减属性")
	ck(p.pets.pet1.attrs.atk==196 and p.pets.has("feed1"),"预览不写入")
	ck(not pg.fuse(p,"pet1","pet1").ok and not pg.fuse(p,"pet1","pet2").ok,"不能吃自己/出阵伙伴")
	ck(pg.fuse(p).ok and p.pets.pet1.attrs.atk==211 and not p.pets.has("feed1"),"确认融合并消耗")
	ck(not pg.fuse(p).ok,"不能重复消耗")
	ck(rb.setup({"fusion_rounding":"ceil","fusion_consume":false,"fusion_rate":.61,"fusion_formula":"diminishing"}).ok,"变更规则")
	var p2=pg.new_profile("quick");var v2=pg.fuse(p2)
	ck(v2.ok and v2.gains.atk==11 and p2.pets.has("feed1"),"可换曲线/舍入/消耗")
	ck(rb.setup().ok,"还原")
	var sample={}
	var covered={}
	for id in rb.catalog.skills:
		var b=Sim.new().setup(rb);b.start(p,123)
		for k in 12:
			var u=b.units[b.actor]
			if id in u.skills:
				var legal=b.targets(id)
				var before:int=u.mp
				var r=b.act(id,legal[0])
				ck(r.ok and not r.events.is_empty() and r.events[0].kind=="cast","成功执行"+id)
				ck(before-int(u.mp)==int(rb.catalog.skills[id].cost),"源耗蓝"+id)
				if id=="100003":
					var hits=0
					for ev in r.events:
						if ev.kind=="damage" and ev.skill==id:hits+=1
					ck(hits==3,"御剑术三段")
				if id=="760023":ck(rb.catalog.skills[id].source.strIntoneEffect=="100knife1_conjure" and rb.catalog.skills[id].source.strIntoneSound=="sound/Skill-ltzr.wav","音画有来源")
				covered[id]=1;break
			b.act("defend",b.actor)
	ck(covered.size()==12,"12技能得到测试")
	var b=Sim.new().setup(rb);var start_rows=b.start(p,401)
	ck(start_rows.units.size()==6 and b.order.size()==6,"2角色2宠对2敌")
	var same=b.snapshot()
	ck(not b.act("100003","unknown").ok and b.snapshot()==same,"非法动作不推进")
	var trace:Array=[]
	for i in 500:
		if b.result!="":break
		trace.append(b.auto_step().events)
	ck(b.result=="win","正常通关可打赢")
	sample=b.snapshot()
	var again=Sim.new().setup(rb);again.start(p,401);var second:Array=[]
	for i in 500:
		if again.result!="":break
		second.append(again.auto_step().events)
	ck(trace==second,"固定种子可重放相同结果")
	ck(not pg.equip(p,"110010").ok,"不能穿未拥有装备")
	ck(pg.claim_reward(p,sample).ok and p.gold==72 and p.inventory.has("110010") and p.pets.has("feed1"),"胜利奖励")
	ck(not pg.claim_reward(p,sample).ok,"同一战斗不能二次领奖")
	ck(pg.equip(p,"110010").ok,"穿上水纹佩符")
	var s2=b.start(p,2)
	var hero:Dictionary=b.units.hero1
	ck(hero.max_mp>1360 and hero.max_hp==1580,"装备属性接入战斗")
	ck(rb.setup({"max_rounds":1}).ok,"败局配置")
	b.start(p,42)
	for i in 20:
		if b.result!="":break
		b.act("defend",b.actor)
	ck(b.result=="lose" and not pg.claim_reward(p,b.snapshot()).ok,"超时败北无奖励")
	ck(rb.setup({"max_rounds":100}).ok,"还原")
	b.start(p,7)
	for i in 900:
		if b.result!="":break
		if b.units[b.actor].side=="ally":b.act("defend",b.actor)
		else:b.auto_step()
	ck(b.result=="lose" and b.round_no<100,"全队倒下败北")
	print(JSON.stringify({"passed":checks-failed.size(),"total":checks,"failures":failed,"skill_ids":covered.keys(),"sample_round":sample.round,"sample_actions":trace.size(),"loss_round":b.round_no}))
	quit(1 if not failed.is_empty() else 0)
