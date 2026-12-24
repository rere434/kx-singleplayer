extends AcceptDialog
## Read-only report. Only native icon is borrowed as a control decoration; the
## report window itself is an explicitly local diagnostic, not a recreated
## original modal or a fake enabled 渡劫 / 飞升 action.
const Ready=preload("res://game/disaster_readiness.gd")
const Source=preload("res://game/disaster_source.gd")
var profile:Dictionary
var source:String
var result:Dictionary={}
var eligibility:Dictionary={}
var report:TextEdit
var explain:Label
var check_btn:Button

func setup(p:Dictionary,base:String):
	profile=p;source=base
	name="DisasterReadinessReport";title="天劫准备 · 单机核验";ok_button_text="返回元婴"
	var wrap=VBoxContainer.new();wrap.custom_minimum_size=Vector2(655,440);add_child(wrap)
	var lab=Label.new();lab.text="渡劫资格 / 本机原件";lab.add_theme_font_size_override("font_size",20);wrap.add_child(lab)
	explain=Label.new();explain.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;wrap.add_child(explain)
	var actions=HBoxContainer.new();wrap.add_child(actions)
	check_btn=Button.new();check_btn.text="核验本机天劫原件";check_btn.name="InspectDisasterSource";actions.add_child(check_btn);check_btn.pressed.connect(refresh)
	var locked=Button.new();locked.text="原版直接渡劫（资料未齐）";locked.name="DisasterBeginDisabled";locked.disabled=true;actions.add_child(locked)
	locked.tooltip_text="未接入全部修真链、真实天劫场景、九战结算；不会消费原版唯一机会。"
	report=TextEdit.new();report.name="DisasterReportText";report.editable=false;report.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;report.size_flags_vertical=Control.SIZE_EXPAND_FILL;wrap.add_child(report)
	refresh_levels()
	report.text="点击核验，可定位当前根目录的DMAP、模型动作、原窗贴图、任务前置链。\n缺文件或未支持，不会借别的地图或怪物启动天劫。另可从资源台进入明确无奖的九战预演，并非真正渡劫。"

func refresh_levels():
	eligibility=Ready.status(profile)
	if not eligibility.ok:
		explain.text=eligibility.message;return
	var q=eligibility
	explain.text="人物 Lv.%d / 130　 元婴 Lv.%d / 130　｜　原双等级：%s\n本机预修 %d/%d 场（元婴存活真实胜战）　｜　原完整修真链及场景未证"%[q.hero_level,q.yuan_level,"已满足" if q.official_levels_met else "未满足",q.practice_count,q.practice_goal]
	if q.adjusted_levels:explain.text+="\n本机准备门槛已调整为 %d/%d，不是原作等级要求。"%q.local_level_targets
	explain.text+="\n本机准备："+("完成" if q.local_ready else "未完成")+"；不等于通过原作天劫。"

func refresh():
	refresh_levels();result=Source.new().inspect(source)
	if not result.ok:
		report.text=result.message;return
	var q=result;var lines:PackedStringArray=[]
	lines.append("原指南：单次机会，9场连续战斗，成功仅获待飞升；失败另走任务。\n原服完整天劫本体仍缺证，不登记虚构的尝试。真实本机晋升有独立资格和持久凭据；九战无奖预演与正式本机资格不同。此原件详情不开始挑战。")
	lines.append("\n【原九道天雷与敌方数量】")
	for i in 9:
		var king="" if Source.KINGS[i]==0 else " + %d天王(%d★)"%[Source.KINGS[i],Source.KING_STARS[i]]
		lines.append("%d. 总生命%d%%雷击；%d天兵(5★)%s%s"%[i+1,Source.LIGHTNING[i],Source.SOLDIERS[i],king," + 托塔天王" if i==8 else ""])
	lines.append("\n【原表前置链：核到%d/%d条天劫前任务（并非已完成）】"%[q.quest_rows.size(),q.quest_expected])
	for row in q.quest_rows:
		lines.append("%d %s · 前置%d / Lv.%d · %s → %s"%[row.id,row.title,row.predecessor,row.level,row.from,row.to])
	lines.append("\n【原地图及主图块表】")
	for m in q.maps:
		lines.append("地图%s · %s · %s%s"%[m.id,m.path,m.state," / "+m.pul if m.pul!="" else ""])
	lines.append("\n【原怪物候选类型→外形，尚未验证实际波次ID及多部件动作渲染】")
	for e in q.enemies:
		lines.append("%s %s → %s / %s　%s"%[e.id,e.name,e.type,e.look,"%d/%d个基础文件已定位"%[e.present,e.need] if e.matched else "原行不匹配"])
		if not e.missing.is_empty():lines.append("　缺："+", ".join(e.missing))
	lines.append("\n【原UI ANI路径及实际文件】")
	for art in q.ui:lines.append("%s　%s"%[art.path,art.state])
	lines.append("\n"+q.reason)
	report.text="\n".join(lines);report.scroll_vertical=0
