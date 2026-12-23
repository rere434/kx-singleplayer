extends ConfirmationDialog
var host;var hud;var choice:OptionButton;var policy_help:Label;var quote="";var keys=[]
func setup(h,pan)->void:
	host=h;hud=pan;title="召唤 · 选择副将或第一梯队";ok_button_text="召唤选中幻兽";cancel_button_text="取消"
	dialog_text=""
	var box=VBoxContainer.new();box.name="ReliefContents";box.add_theme_constant_override("separation",8);add_child(box)
	var n=Label.new();n.name="IndividualRetention";n.text="仅主战位替换；HP、法力和异常均跟随个体。";n.autowrap_mode=TextServer.AUTOWRAP_OFF;box.add_child(n)
	policy_help=Label.new();policy_help.name="TurnPolicy";policy_help.autowrap_mode=TextServer.AUTOWRAP_OFF;box.add_child(policy_help)
	choice=OptionButton.new();box.add_child(choice);confirmed.connect(_confirm);canceled.connect(_cancel);close_requested.connect(_cancel)
func available()->bool:
	return host!=null and host.screen=="battle" and host.sim!=null and host.sim.relief!=null and not host.automated and not host.battle_presentation_blocked() and not hud.cast_lock and host.sim.relief.ready(host.sim)
func open():
	if not available() or visible:return
	var s=host.sim;choice.clear();keys=[];quote=s.relief.ticket(s)
	for a in s.relief.options(s):keys.append(a.key);choice.add_item("%s · %s　生命 %d/%d　法力 %d"%[a.group,a.name,a.hp,a.max_hp,a.mp])
	policy_help.text="消耗主人本次行动；新宠下回合行动。" if s.relief.policy.consume_owner_turn else "不占主人行动，每回合限一次；新宠下回合行动。"
	popup_centered(Vector2i(485,202))
func _cancel()->void:
	quote="";keys=[]
func _confirm()->void:
	if quote=="" or not available() or choice.selected<0 or choice.selected>=keys.size():return
	var q=quote;quote="";host.handle_turn(host.sim.relief.manual(host.sim,keys[choice.selected],q))
