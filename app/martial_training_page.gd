extends "res://app/school_training_page.gd"
## Reuses the checked character/confirmation widgets but never assumes an original node
## position when local table coordinates are absent/outside the visible background.
const Extra=preload("res://game/martial_school.gd")
const Birth=preload("res://game/role_creation.gd")
var faction=0
var illustrations:Dictionary={}
var prerequisite_line:Label
var auxiliary_line:Label
func setup(profile:Dictionary,asset_root:String)->Dictionary:
	p=profile;var a=Birth.get_role(p);faction=int(a.get("school_id",0))
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);var head=label(top,"门 派 心 法　/　"+str(Extra.SCHOOL_NAMES.get(faction,"未接入")),23,Color("#ffddad"));head.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button(top,"返回背包",func():model.cancel();back_requested.emit())
	if not faction in Extra.COURSES:label(self,"没有可用的本门课程。",18);return {"ok":false,"message":"门派不符"}
	model=Extra.new().setup_school(faction);var ok=model.load_source(asset_root)
	if not ok.ok:label(self,ok.message,18);return ok
	var ids=model.course_ids();pick=ids[0];var key="Skill_%d-1BG"%faction
	for d in [["Control.Ani",[key]],["Magic.Ani",ids]]:
		var fp=model.db._safe_file(["ani",d[0]]);var f=FileAccess.open(fp,FileAccess.READ) if fp!="" else null
		if f and f.get_length()<3*1024*1024:ini_layers.merge(model.sections(f.get_buffer(f.get_length()).get_string_from_ascii(),d[1]))
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var stack=VBoxContainer.new();stack.size_flags_horizontal=SIZE_EXPAND_FILL;sc.add_child(stack)
	who=label(stack,"",16,Color("#deceb1"))
	var body=HBoxContainer.new();body.add_theme_constant_override("separation",12);stack.add_child(body)
	var left=panel(body,"#26384a");var center=CenterContainer.new();left.add_child(center)
	board=TextureRect.new();board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;board.custom_minimum_size=Vector2(228,242);board.texture=skin_for(key);center.add_child(board)
	label(left,"原术树底板　·　入门课程另列",12,Color("#d7c9ad"))
	if not board.texture:label(left,"本机缺本门底板，不借用别派图。",12)
	for i in ids:
		var b=button(left,model.rows[i].name,lesson.bind(i));b.icon=skin_for(i);b.add_theme_constant_override("icon_max_width",32);tabs[i]=b
	var right=panel(body,"#38303a");right.get_parent().size_flags_horizontal=SIZE_EXPAND_FILL
	title=label(right,"",24,Color("#ffe6ab"));desc=label(right,"",17);prerequisite_line=label(right,"",15,Color("#f6d589"));auxiliary_line=label(right,"",14,Color("#d0c7b3"));source_line=label(right,"",13,Color("#c6c7bd"));status=label(right,"",15,Color("#c1e4ec"))
	var actions=HBoxContainer.new();right.add_child(actions);btn=button(actions,"预览修习",preview);yes=button(actions,"确认修习",commit);no=button(actions,"取消",cancel)
	label(stack,"本机开放两项一级术法。原树位号仅作查证；部分原坐标在图外，列表没有冒充原树点位。",12)
	lesson(pick);return ok
func refresh():
	var r=model.rows[pick];var v=model.read(p);var known=v.ok and v.known.has(pick)
	who.text="%s　·　%s门人　｜　Lv.%d　｜　银两 %d"%[p.created_role.name,Extra.SCHOOL_NAMES[faction],p.level,p.gold]
	title.text=r.name+"　Ⅰ　"+("已习得" if known else "未习得")
	desc.text="学习等级 %d　·　耗法 %d\n%s"%[r.level,r.cost,r.description]
	prerequisite_line.text="无前置课程" if r.prerequisite=="" else "前置："+str(model.rows[r.prerequisite].name)+" I"+("（已学）" if v.ok and v.known.has(r.prerequisite) else "（未学）")
	auxiliary_line.text="" if pick!="600008" else "本机算法：扣%s生命的10%%；休整时所受直接伤害额外+%d%%。"%["当前" if model.cfg.life_basis=="current" else "最大",model.cfg.fatigue_extra_pct]
	source_line.text="传习费：本机银两 %d（非原价）。\n原树记录 Money %d / EMoney %d / NeedExp %d，不据此扣费。"%[model.cfg.fees[pick],r.source_costs[0],r.source_costs[1],r.source_costs[2]]
	btn.visible=token==0;yes.visible=token!=0;no.visible=token!=0
	var q=model.check(p,pick);btn.disabled=not q.ok
	if not q.ok:status.text=q.message
