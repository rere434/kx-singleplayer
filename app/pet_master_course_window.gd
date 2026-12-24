extends Window
const C=preload("res://game/pet_master_course.gd")
const Icons=preload("res://runtime/native_item_frame0.gd")
var api=C.new();var p={};var sink:Callable;var box:VBoxContainer;var title_:Label;var info:Label;var next_:Button;var history:Label
var graphic:TextureRect;var art={};var conf:ConfirmationDialog;var q={};var stage_seen=-1
func line(t:String,size_:int)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",size_);box.add_child(l);return l
func setup(profile_:Dictionary,root_:String,writer:Callable):
	name="HanyunziCare";title="寒云子 · 小椰子熊照料";size=Vector2i(530,425);min_size=Vector2i(420,360);wrap_controls=false;exclusive=true;p=profile_;sink=writer
	api.setup(root_);art=Icons.read_exact(root_,C.IDS.slice(1,6)+[C.CRYSTAL])
	var scroll=ScrollContainer.new();scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(scroll)
	var margin=MarginContainer.new();margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(margin);for side in ["margin_left","margin_right","margin_top","margin_bottom"]:margin.add_theme_constant_override(side,14)
	box=VBoxContainer.new();margin.add_child(box);title_=line("寒云子与小椰子熊",21)
	var original=line("原任务道具和导航线索｜可选的本机课程，不等于原服任务",15);original.modulate=Color("#e6bb83")
	graphic=TextureRect.new();graphic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;graphic.custom_minimum_size=Vector2(52,52);box.add_child(graphic)
	info=line("",15);next_=Button.new();next_.pressed.connect(ask);box.add_child(next_);history=line("",14)
	var close=Button.new();close.text="返回修行";close.pressed.connect(dismiss);box.add_child(close)
	conf=ConfirmationDialog.new();conf.title="核对本次照料";add_child(conf);conf.confirmed.connect(apply);conf.canceled.connect(func():q={};api.cancel())
	close_requested.connect(dismiss);refresh();popup_centered()
func refresh():
	var d=api.data(p);next_.disabled=true
	if not d.ok:info.text=d.message;return
	var s=d.state;var k=int(s.phase);var names=["接下照料","为它沐浴","训练跟随与停步","喂第一颗魔晶","喂第二颗魔晶","将吃饱的小熊交还"]
	title_.text="小椰子熊 · "+("未领" if k==0 else ("已交还" if k==6 else C.NAMES[k]))
	var tex=art.get(str(s.held),{}).get("texture");graphic.texture=tex;graphic.visible=tex!=null
	var loc="本地导航证：寒云子 11273（64,50）；道童小梅子（27,47）。" if not api.anchors.is_empty() else "本机未核到一致的两处导航资料。"
	info.text=loc+"\n"+("本机目录中有该 DMap；未证明出入或原NPC对白。" if d.have_map else "所选样本缺原浓雾森林完整地图，不伪装现场。")+"\n照料与自己的宠物分开，任务熊不进名册。原图道具缺失时只显示名称。\n"
	info.text+="小熊已吃 %d/2；持有1800点圣兽魔晶 %s。这里选用固定能量晶是本机方案，不是原任务限定物号。"%[s.paid,str(d.stock)]
	if not api.source_ok:info.text+="\n五种原任务道具或魔晶原表不齐，不能操作。"
	if not d.cfg.get("allow_local_course",false):info.text+="\n原授职脚本未核，试行默认关闭。可在调参工作台开启 pet_master_course / allow_local_course。"
	if k==6:next_.text="照料结束，没有自动授职或发奖";return
	next_.text=names[k]
	var can=api.preview(p,C.STEPS[k]);next_.disabled=not can.ok
	if not can.ok:
		next_.tooltip_text=can.message
		if k in [3,4] and d.cfg.get("allow_local_course",false) and d.stock==0:info.text+="\n缺一颗才能继续。通过捕兽与出征 → 选中自家幻兽 → 喂食魔晶可查看补给来源。"
	elif k in [3,4]:next_.tooltip_text="确认后实扣一颗，不可退还。"
	else:next_.tooltip_text=""
func ask():
	var s=C.record(p);if s.is_empty() or s.phase>=6:return
	q=api.quote(p,C.STEPS[int(s.phase)]);if not q.ok:history.text=q.message;refresh();return
	conf.dialog_text=q.message;conf.ok_button_text="确认照料";conf.cancel_button_text="暂不";conf.popup_centered()
func apply():
	var r=api.commit(p,int(q.get("nonce",-1)),sink);q={};history.text=str(r.message);refresh()
func dismiss():
	api.cancel();hide();queue_free()
