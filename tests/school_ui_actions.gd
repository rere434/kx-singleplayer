extends RefCounted
## Shared host automation follows actual current buttons/modal. No test-only UI or direct model learning.
const Page=preload("res://app/school_training_page.gd")
static func page(ui):
	if not is_instance_valid(ui):return null
	for n in ui.body.find_children("*","Control",true,false):
		if n is Page and n.is_visible_in_tree():return n
	return null
static func can_buy(ui)->bool:
	var n=page(ui)
	return n!=null and is_instance_valid(n.btn) and n.btn.name=="LearnNextGrade" and n.btn.is_visible_in_tree() and not n.btn.disabled
static func risk_open(ui)->bool:
	var n=page(ui)
	return n!=null and is_instance_valid(n.confirmation) and n.confirmation.visible and n.token>0
static func inspect(ui)->bool:
	var n=page(ui)
	if not can_buy(ui) or risk_open(ui) or n.token!=0:return false
	var before=n.p.duplicate(true);var q=n.shown_quote.duplicate(true);var b=n.tabs.get(n.pick)
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled or not q.get("ok",false) or not n.btn.text.contains(str(q.fee)+"银"):return false
	# Re-selecting the displayed original course is the now-read-only inspection path.
	b.pressed.emit()
	return n.p==before and n.shown_quote==q and n.token==0 and not risk_open(ui)
static func open_risk(ui)->bool:
	var n=page(ui)
	if not can_buy(ui) or not n.shown_quote.get("risk",{}).get("confirm",false):return false
	n.btn.pressed.emit()
	return risk_open(ui)
static func cancel_risk(ui)->bool:
	if not risk_open(ui):return false
	var n=page(ui);n.confirmation.get_cancel_button().pressed.emit()
	return n.token==0 and not risk_open(ui)
static func confirm_risk(ui)->bool:
	if not risk_open(ui):return false
	var n=page(ui);n.confirmation.get_ok_button().pressed.emit()
	return n.token==0
static func pay(ui)->bool:
	var n=page(ui)
	if not can_buy(ui):return false
	n.btn.pressed.emit()
	if risk_open(ui):return confirm_risk(ui)
	return n.token==0
