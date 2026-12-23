extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Source=preload("res://game/source_encounters.gd")
const Picker=preload("res://app/source_arena_picker.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
var count:=0;var failures:Array=[];var emitted:Array=[]
func ck(b:bool,t:String):
	count+=1
	if not b:failures.append(t);push_error(t)
func _initialize():run.call_deferred()
func end(r:Dictionary={}):
	r.merge({"tests":count,"failures":failures});print("SOURCE_ENCOUNTER "+JSON.stringify(r));quit(1 if failures.size() else 0)
func run():
	var rootdir:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):rootdir=arg.trim_prefix("--asset-root=")
	var source=Source.new();var blank=Source.new()
	ck(not blank.load_local("").ok and blank.options().is_empty(),"无原件不放行")
	var page=Picker.new();page.setup(blank);root.add_child(page)
	await process_frame
	ck(page.launch.disabled,"空源禁用开战");page.free()
	if rootdir=="":end({"no_source":true});return
	var load=source.load_local(rootdir)
	ck(load.ok,"存在原物种/怪物/可渲染模型："+str(load)+str(source.skipped))
	if not load.ok:end();return
	var roster=source.options();ck(roster.size()==9,"已验证9个原物种；不猜第十外观")
	var book=Book.new();ck(book.setup().ok,"根规则加载")
	var g=Growth.new().setup(book);var p=g.new_profile();var userdata=p.duplicate(true);var base=book.encounter.duplicate(true)
	for bad in [[],["100110"],["100110","100110"],["999999","100110"],["../100110","401800"],[100110,"401800"],["300110","422900","211300","100110","401800","300800","412600","200110","311700","300110","100110"]]:
		ck(not source.make_battle(book,p,bad).ok,"拒绝非法选择"+str(bad))
	var src=source.rows
	for trio in [["100110","海狮","400"],["401800","酋长","480"],["211300","孙悟空","443"],["200110","火云老道","101"],["311700","BOSS树妖","146"],["300800","骨将军","469"],["412600","凤凰","470"],["300110","小死神","404"],["422900","晶天使","429"]]:
		var t:Dictionary=src.get(trio[0],{})
		ck(not t.is_empty() and t.name==trio[1] and t.look==trio[2],"外观映射 "+str(trio))
		if t.is_empty():continue
		ck(t.actions.size()==7 and t.missing.is_empty() and t.bones>0 and t.vertices>0 and t.texture_px.x>0 and t.texture_px.y>0,"有纹理和七段骨骼动画 "+trio[1])
	ck("幽冥妖魂" in src["300110"].aliases and "护宝冰妖" in src["422900"].aliases,"怪物别名与物种区别")
	ck(src["100110"].practice_skill=="6101360" and src["401800"].practice_skill=="6101360" and src["300110"].practice_skill=="","仅采用有源关联且本机支持的技能")
	ck(not str(roster).contains("monster_100\""),"不猜多物种高歧义的100号外观")
	var b=source.make_battle(book,p,["100110","401800"],731)
	ck(b.ok and b.mode=="sparring" and not b.rewards,"创建本地演武")
	if not b.ok:end();return
	ck(b.sim.units.enemy1.name=="海狮" and b.sim.units.enemy1.source_type=="100110" and b.avatars.enemy1=="monster_400","敌一为自选真外观")
	ck(b.sim.units.enemy2.name=="酋长" and b.sim.units.enemy2.source_type=="401800" and b.avatars.enemy2=="monster_480","敌二为自选真外观")
	ck(b.sim.units.enemy1.skills==["6101360"] and b.sim.units.enemy2.skills==["6101360"],"采用本地支持、源表同号技能")
	ck(b.sim.units.enemy1.hp==1200 and b.sim.units.enemy2.hp==1080,"独立演武数值")
	var casts={};var turns=0
	for i in 200:
		if b.sim.result!="":break
		var turn=b.sim.auto_step();turns+=1
		ck(turn.ok,"演武第"+str(turns)+"步")
		for ev in turn.events:
			if ev.actor in ["enemy1","enemy2"] and ev.kind=="cast":casts[ev.skill]=true
	ck(b.sim.result=="win" and turns>3 and casts.has("6101360"),"真实打完；原物种实际使用关联技能")
	ck(b.sim.snapshot().battle_id=="" and not g.claim_reward(p,b.sim.snapshot()).ok,"即使误把演武结果传结算也拒绝发放")
	var custom=source.make_battle(book,p,["300110","422900"],731)
	ck(custom.ok and custom.sim.units.enemy1.skills.is_empty() and custom.sim.units.enemy2.skills.is_empty(),"无对应技能的演武对手仅普攻")
	var normal=Sim.new().setup(book);normal.start(p,731)
	ck(normal.units.enemy1.source_appearance==base.units[4].source_appearance and normal.units.enemy2.source_appearance==base.units[5].source_appearance and book.encounter==base,"普通地图遭遇不污染")
	ck(userdata==p,"存档完全相同：物种、储备/经验、装备/银两、任务均未改变")
	var ui=Picker.new();ui.setup(source);root.add_child(ui);await process_frame
	ui.start_requested.connect(func(ids):emitted.append(ids))
	ck(ui.cards.size()==2 and not ui.launch.disabled and ui._ids()==["100110","401800"],"界面由两个不同真单位开局")
	for t in roster:
		var z=ui.cards[0];var box:OptionButton=z.select;var ix=roster.find(t);box.select(ix);box.item_selected.emit(ix)
		ck(z.ready and z.native.unit_id==t.avatar,"实际加载原模型："+t.name)
		if z.ready:
			for act in t.actions:
				var avatar=z.native
				var valid:bool=avatar.set_action(act)
				if valid:
					var part=avatar._parts[0];var frames:int=avatar.info().frames
					var resting:PackedVector3Array;var moved=false
					for n in [0,maxi(1,frames/4),maxi(1,frames/2),maxi(1,3*frames/4),frames-1]:
						avatar.inspect_frame(n);var pts:PackedVector3Array=part.posed
						if n==0:resting=pts;continue
						for j in range(0,pts.size(),5):
							if pts[j].distance_squared_to(resting[j])>0.000001:moved=true;break
						if moved:break
					valid=moved
				ck(valid,"真动作顶点位移："+t.name+"/"+act)
			z.attack.pressed.emit();ck(z.native.action=="attack" and z.native.info().get("frames",0)>1,"试动作："+t.name)
			z.reset.pressed.emit();ck(z.native.action=="idle","切回待机："+t.name)
	ck(not ui.launch.disabled,"不同物种可开战");ui.launch.pressed.emit()
	ck(emitted.size()==1 and emitted[0]==["412600","401800"],"发出真实选中ID")
	ui.cards[0].select.select(1);ui.cards[0].select.item_selected.emit(1)
	ck(ui.launch.disabled,"相同物种不可开战");ui._go();ck(emitted.size()==1,"不能直接重复相同ID请求")
	ui.free()
	var report={}
	for id in src:report[id]=[src[id].name,src[id].look,src[id].bones,src[id].actions.size()]
	end({"types":report,"scan_ms":source.elapsed_ms,"turns":turns,"result":b.sim.result,"enemy_casts":casts.keys()})
