extends ConfirmationDialog
var host;var hud;var choice:OptionButton;var policy_help:Label;var quote="";var keys=[]
func setup(h,pan)->void:
	host=h;hud=pan;title="召唤 · 选择副将或第一梯队";ok_button_text="召唤选中幻兽";cancel_button_text="取消"
	dialog_text=""
	var box=VBoxContainer.new();box.name="ReliefContents";box.add_theme_constant_override("separation",8);add_child(box)
	var n=Label.new();n.name="IndividualRetention";n.text="仅主战位替换；HP、法力和异常均跟随个体。";n.autowrap_mode=TextServer.AUTOWRAP_OFF;box.add_child(n)
	policy_help=Label.new();policy_help.name="TurnPolicy";policy_help.autowrap_mode=TextServer.AUTOWRAP_OFF;box.add_child(policy_help)
	choice=OptionButton.new();box.add_child(choice);choice.item_selected.connect(_show_cost);confirmed.connect(_confirm);canceled.connect(_cancel);close_requested.connect(_cancel)
func available()->bool:
	return host!=null and host.screen=="battle" and host.sim!=null and host.sim.relief!=null and not host.automated and not host.battle_presentation_blocked() and not hud.cast_lock and host.sim.relief.ready(host.sim)
func open():
	if not available() or visible:return
	var s=host.sim;choice.clear();keys=[];quote=s.relief.ticket(s)
	for a in s.relief.options(s):keys.append(a.key);choice.add_item("%s · %s　生命 %d/%d　法力 %d"%[a.group,a.name,a.hp,a.max_hp,a.mp])
	_show_cost(choice.selected)
	popup_centered(Vector2i(485,202))
func _show_cost(i:int)->void:
	if i<0 or i>=keys.size() or host==null or host.sim==null or host.sim.relief==null:policy_help.text="请选择在册个体。";return
	var q=host.sim.relief.turn_quote(keys[i])
	if q.is_empty():policy_help.text="梯队未确认，不能召唤。";return
	var who="副将" if q.group=="deputy" else ("第一梯队" if q.group=="first" else "召回原主将")
	policy_help.text="%s：%s；本回合不可再召。"%[who,"占用主人行动" if q.owner_turn_spent else "不占主人行动"]
	policy_help.tooltip_text=("2009 年战斗操作资料；新宠本机约定下回合出手。" if q.evidence=="historical_2009" else "本机可配规则，不声称原服同样扣除；新宠下回合出手。")
func _cancel()->void:
	quote="";keys=[]
func _confirm()->void:
	if quote=="" or not available() or choice.selected<0 or choice.selected>=keys.size():return
	var q=quote;quote="";host.handle_turn(host.sim.relief.manual(host.sim,keys[choice.selected],q))
