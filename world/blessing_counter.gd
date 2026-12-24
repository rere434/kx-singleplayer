extends VBoxContainer
## No private NPC ledger: the original M49 source & claim state, including potion exclusions, are reused.
signal back_requested
const M=preload("res://game/blessing_experience.gd")
var role_profile:Dictionary
var model
var at_site:Callable
var write:Callable
var claim:Button
var confirm:Button
var cancel:Button
var status:Label
var policy:Label
var prior={}
var prior_day=-1
func setup(p:Dictionary,source:String,at:Callable,save:Callable):
	role_profile=p;at_site=at;write=save;model=M.cached(source);name="NativeBlessingCounter"
	policy=Label.new();add_child(policy);policy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	policy.text="神祝双倍经验 · 仙隐城赐福圣使\n原导航说明每日免费领取1小时。这里只领取已持祝福的权益，不售物、不接任务，与原有经验入口不重复。"
	status=Label.new();add_child(status);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	claim=button("领取今日双倍",ask);confirm=button("确认领取",pay);cancel=button("取消",clear);button("离开",func():back_requested.emit())
	refresh("")
func button(t:String,cb:Callable)->Button:
	var b=Button.new();add_child(b);b.text=t;b.pressed.connect(cb);return b
func here()->bool:return at_site.is_valid() and at_site.call() and write.is_valid()
func refresh(note:String):
	var t=M.Rest.now()
	var r=model.available(role_profile,t) if model!=null else {"ok":false,"message":"原经验、祝福或本机规则待核。"}
	if not prior.is_empty() and (role_profile!=prior or prior_day!=int(t/86400) or not r.ok):prior={};prior_day=-1
	claim.disabled=not r.ok or not prior.is_empty() or not here()
	confirm.visible=not prior.is_empty();cancel.visible=confirm.visible
	status.text=note if note!="" else str(r.message)
func clear():prior={};prior_day=-1;refresh("已取消；未用今日额度。")
func ask():
	if not here() or model==null or not prior.is_empty():return
	var now=M.Rest.now();var r=model.available(role_profile,now,true)
	if not r.ok:refresh(r.message);return
	prior=role_profile.duplicate(true);prior_day=int(now/86400);refresh("确认领取%d秒？不消耗物品或货币，今天不能从别的入口再领。"%int(model.cfg.daily_duration_seconds))
func pay():
	if prior.is_empty():return
	var valid=prior==role_profile and prior_day==int(M.Rest.now()/86400)
	prior={};prior_day=-1
	if not valid or not here() or model==null:refresh("在场、角色或日期已变化，未领取。");return
	var q=model.grant(role_profile,M.Rest.now())
	if not q.ok:refresh(q.message);return
	var wr=write.call(q.profile)
	if not wr.get("ok",false):refresh("未能写入当前角色，今日额度未用。");return
	role_profile.clear();role_profile.merge(q.profile,true);refresh(q.message)
