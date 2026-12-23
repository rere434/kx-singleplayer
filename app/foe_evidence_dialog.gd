extends AcceptDialog
const Proof=preload("res://game/wild_evidence.gd")
var query=Proof.new()
var content
func _ready():
	title="敌情来源 · 单机核对";exclusive=true;transient=true;get_ok_button().text="返回指令"
	content=TextEdit.new();content.editable=false;content.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;content.custom_minimum_size=Vector2(400,240);content.add_theme_font_size_override("font_size",15);add_child(content)
func inspect(root_path:String,units:Array):
	if root_path=="":return
	if query.source_path!=root_path:query.load_local(root_path)
	var sections=["原表确认物种、外观和部分技能关联；未确认本场实例的原服等级、生命、攻防速度与施法条件。显示的战斗数值来自当前单机对局。"]
	for u in units:
		if u.get("side","")=="enemy":sections.append(query.combat_report(u))
	content.text="\n\n".join(sections);content.scroll_vertical=0;popup_centered_ratio(.72)
