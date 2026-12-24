extends AcceptDialog
## Optional local reference. No purchase, pet selection or save callback. It deliberately
## does not replace the original 2011/5670 seal transaction window.
const Guide=preload("res://game/gear_seal_fieldguide.gd")
const Smith=preload("res://game/equipment_seal_smith.gd")
const STATUS={"verified":"原身份、模型、贴图和七动作已核","missing":"本地缺该外观目录","ambiguous":"编号相同的目录不止一个","partial":"仅部分外观可看，完整身份/动作未核","unusable":"原外观/动作未核通过","pending":"正在核对…","unverified":"未核实"}
var guide=Guide.new()
var p={};var births;var gear:="";var hi:SpinBox;var only:CheckButton;var text:RichTextLabel
var banner:Label;var stamp:=""
func open_for(profile:Dictionary,source,ledger,selected:String)->void:
	title="本机查阅 · 封印材料";exclusive=true;get_ok_button().text="回到装备封印"
	p=profile;births=ledger;gear=selected;guide.begin(source)
	var body=VBoxContainer.new();add_child(body)
	banner=Label.new();body.add_child(banner);banner.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bar=HBoxContainer.new();body.add_child(bar)
	var title_label=Label.new();bar.add_child(title_label);title_label.text="查原表星级"
	hi=SpinBox.new();bar.add_child(hi);hi.min_value=30;hi.max_value=150;hi.step=1;hi.value=30;hi.value_changed.connect(func(_n):paint())
	only=CheckButton.new();bar.add_child(only);only.text="仅当前装备的部位";only.disabled=gear=="";only.button_pressed=gear!="";only.toggled.connect(func(_v):paint())
	text=RichTextLabel.new();body.add_child(text);text.size_flags_vertical=Control.SIZE_EXPAND_FILL;text.selection_enabled=true
	get_ok_button().pressed.connect(queue_free);close_requested.connect(queue_free)
	popup_centered_clamped(Vector2i(725,490),.90);paint()
func _process(_delta):
	if guide==null or guide.done or text==null or not visible:return
	guide.step(4)
	var next=str(guide.done)+str(guide.scheduled)+str(guide.scan.checked.size() if guide.scan!=null else 0)
	if next!=stamp:stamp=next;paint()
func paint():
	if text==null:return
	var a=guide.inspect(p,births,gear if only.button_pressed else "",int(hi.value))
	banner.text="原封印表%d种 · 当前范围%d种 · 本机七动作齐%d种 · 名册持有%d种（%d只）。模型在盘上不等于能够捕获、孵化或已经拥有。" % [a.source_count,a.rows.size(),a.verified,a.owned,a.held_count]
	if a.issue!="":banner.text+=" 本地复核："+a.issue
	var lines=PackedStringArray()
	for r in a.rows:
		var own=PackedStringArray()
		for v in r.held:
			var status=PackedStringArray()
			if not v.verified_birth:status.append("出生未核")
			if not v.in_star_range:status.append("不在30–150星")
			if v.busy:status.append("需先撤出出征/候补")
			if v.last:status.append("随身最后一只")
			own.append("%d★（%s）"%[v.stars,"；".join(status) if not status.is_empty() else "个体条件符合，仍须实物、费用及确认"])
		lines.append("%s · %s　|　%d★ %s +%d　|　%s\n外观 %s：%s。%s。"%[r.name,r.id,r.stars,Smith.STAT_NAME[r.stat],r.amount,r.places,r.look,STATUS[r.model],"持有："+"，".join(own) if not own.is_empty() else "未在本人随身名册"])
	text.text="\n\n".join(lines) if not lines.is_empty() else "此选择没有登记的封印材料。取消部位过滤可查看其余种类。"
