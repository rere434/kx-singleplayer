extends VBoxContainer
## Source-informed local dialogue/points page. Existing screenshot references
## are NPC conversations; missing original complete special panel is not copied.
signal back_requested
signal refresh_requested
const Facts=preload("res://game/active_practice_facts.gd")
const Rec=preload("res://game/active_practice_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const TIERS={"earth":"地仙","heaven":"天仙","golden":"金仙"}
const REWARDS={"free":"自由点","special":"特殊属性点","potential":"潜力点"}
var model
var profile:Dictionary
var writer:Callable
var confirm:ConfirmationDialog
var status:Label
var pending={}
var controls=[]
func label_(parent:Node,t:String,sz:int=15)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func button_(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=36;b.pressed.connect(cb);parent.add_child(b);return b
func note_box(parent:Node)->VBoxContainer:
	var pc=PanelContainer.new();var skin=StyleBoxFlat.new();skin.bg_color=Color("#f5dbb3");skin.border_color=Color("#c58c76");skin.set_border_width_all(2);skin.set_corner_radius_all(8)
	skin.content_margin_left=12;skin.content_margin_right=12;skin.content_margin_top=10;skin.content_margin_bottom=10;pc.add_theme_stylebox_override("panel",skin);parent.add_child(pc)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",6);pc.add_child(v);return v
func dialogue_(parent:Node,t:String,sz:int=16)->Label:
	var l=label_(parent,t,sz);l.add_theme_color_override("font_color",Color("#784329"));return l
func setup(m,p:Dictionary,w:Callable):
	name="ActivePracticePage";model=m;profile=p;writer=w;controls=[];add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"主动历练 · 独立特属性及旧自由点",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回资源台",func():back_requested.emit())
	status=label_(self,"各等级原历练每日1次，未证原场景、完整转世机制保持严格锁。")
	confirm=ConfirmationDialog.new();confirm.name="ActivePracticeConfirm";add_child(confirm);confirm.confirmed.connect(_commit)
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;add_child(sc)
	var area=VBoxContainer.new();area.size_flags_horizontal=SIZE_EXPAND_FILL;area.add_theme_constant_override("separation",8);sc.add_child(area)
	var c=model.context(p)
	if not c.ok:status.text=c.message;return
	var st=c.status;var wallet=Credit.ledger(p)
	label_(area,"真实%s（原%d） · 实际师门贡献%d　｜　旧飞升自由历练%d/9　｜　特殊已赚%d/100、已配%d　｜　金仙潜力%d/15"%[c.rank.source.name,c.rank.rank,Credit.balance(wallet),st.free,st.special,st.allocated_total,st.potential],18)
	var d=note_box(area)
	dialogue_(d,"哪吒／托塔李天王 · 历练本机等价说明",19)
	dialogue_(d,"原乾元珠50、雪魄冰晶70、三花金丹70是官网师门兑换。按真实原仙阶，各自每日只完成一次。原11张独立地图已在目标树查明；当前源实物%d/11，完整原任务编队与转世限制仍未核。此页不冒充原场景，不自动回到1级。"%int(c.original_map_count))
	if not c.clock_matches:status.text="历史日界配置与当前不符；保留真实账号与法宝。恢复原已记录本机日界。"
	elif c.daily_closed:status.text="今天真实历练已经完成，或本机时间倒退；不再领、不再扣。"
	elif not c.local_allowed:status.text="严格默认锁。需在开发参数 active_practice 明确允许本机等价；已得点仍可分配。"
	else:status.text="当前可选择真师门兑换路线；先实际原物，再确认独立本机化劫。"
	if c.account.active.is_empty():
		for tier in Facts.MATERIALS:
			var row=Facts.MATERIALS[tier];var options=c.routes.get(tier,[]);var q=model.preview_buy(p,tier)
			var opts="、".join(PackedStringArray(options.map(func(k):return REWARDS.get(k,k)))) if not options.is_empty() else "原分期尚不满足"
			label_(area,"%s历练 · %s（原物%s） • 真实师门价%d贡献 • 可领：%s"%[TIERS[tier],row.name,row.id,row.price,opts],16)
			var b=button_(area,"师门兑换%s（%d贡献）"%[row.name,row.price],func():ask("buy",tier,"从实际已有师门贡献扣%d，购买唯一原%s。尚未化劫、不会发任何点。此入口为本机明确替代。"%[row.price,row.name]));b.name="PracticeBuy_"+tier;b.disabled=not q.ok;b.tooltip_text=str(q.get("message",""))
	else:
		var pay=c.account.active;var row=Facts.MATERIALS[pay.tier]
		label_(area,"当前唯一真付费原%s，已扣%d贡献。尚未发点。"%[row.name,pay.price],16)
		for choice in Rec.options(str(pay.tier),int(pay.rank),st.free,st.special,st.allocated_total,st.potential,bool(pay.catchup)):
			var q=model.preview_claim(p,choice);var caption="确认化劫 · 领取1"+REWARDS[choice]
			var b=button_(area,caption,func():ask("claim",choice,"消耗本轮实际已购%s一枚，真实领取1%s，并记录本机当日一次。此为明确本机等价化劫确认，未证原被动回1/全限制，不改变现有人物等级及旧真实全部仙阶。"%[row.name,REWARDS[choice]]));b.name="PracticeClaim_"+choice;b.disabled=not q.ok;b.tooltip_text=str(q.get("message",""))
	label_(area,"原20项特殊属性（每项最多10），当前实际未分配%d。"%st.reserve,20)
	label_(area,"只有悟性、定力、洞察力、反应、专注各真实分配1点可增加成菜评分1；总评分及其他15项用途未证。此二十项布局是本机可读表达，并非未见过的原整窗。")
	var grid=GridContainer.new();grid.columns=3;area.add_child(grid)
	for i in 20:
		label_(grid,Facts.TYPES[i]+(" · 烹饪" if i in Facts.COOK_IDS else ""));label_(grid,"%d/10"%int(st.allocated[i]));var spin=SpinBox.new();spin.min_value=0;spin.max_value=mini(int(st.reserve),10-int(st.allocated[i]));spin.step=1;spin.name="PracticeSpecial"+str(i);grid.add_child(spin);controls.append(spin)
	var allocation=button_(area,"确认真实特殊属性分配",func():
		var delta=[]
		for x in controls:delta.append(int(x.value))
		ask("allocate",delta,"只分配实际已经赚得的特殊属性点。与基础五维、自由9、金仙潜力完全独立。"));allocation.name="PracticeAllocate";allocation.disabled=st.reserve<=0 or not model.cfg.enabled
func ask(op:String,arg,word:String):
	pending={"op":op,"arg":arg,"before":profile.duplicate(true)};confirm.title="本机真实历练确认";confirm.dialog_text=word;confirm.ok_button_text="确认";confirm.popup_centered(Vector2i(440,240))
func _commit():
	if pending.is_empty() or profile!=pending.before or not writer.is_valid():pending={};status.text="当前确认已失效，不写。";return
	var q=pending;pending={};var r={}
	match q.op:
		"buy":r=model.buy(profile,str(q.arg))
		"claim":r=model.claim(profile,str(q.arg))
		"allocate":r=model.allocate(profile,q.arg)
	if not r.get("ok",false):status.text=str(r.get("message","真实原资料不符，未写。"));return
	var ack=writer.call(r.profile)
	if not ack is Dictionary or not ack.get("ok",false):status.text="真实存档写入不成功，实际账、法宝及旧点不变。";return
	profile.clear();profile.merge(r.profile,true);status.text=r.message;refresh_requested.emit()
