extends Window
## Layout follows the historical two-column comparison and separately confirmed quick sale.
signal changed(message:String)
const Upgrade=preload("res://game/pet_book_upgrade.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Reader=preload("res://world/source_reader.gd")
var api=Upgrade.new();var shop=Mall.new();var reader=Reader.new()
var p={};var key="";var book="";var path="";var ledger;var writer:Callable
var view={};var intent="";var token=0;var model_ready=false
var caption:Label;var current:Label;var next_stage:Label;var odds:Label;var stock:Label;var output:Label
var buy:Button;var use:Button;var icon:TextureRect
func label(t:String,par)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;par.add_child(l);return l
func actions(btn:Button,id:String,par,cb:Callable):
	btn.name=id;par.add_child(btn);btn.pressed.connect(cb)
func discard():
	token=0;intent="";api.cancel();shop.cancel()
func close():
	discard();hide();queue_free()
func open(profile:Dictionary,k:String,bid:String,root_:String,birth,save:Callable):
	p=profile;key=k;book=bid;path=root_;ledger=birth;writer=save;reader.open(path)
	title="幻兽技能提升";exclusive=true;transient=true;size=Vector2i(455,425)
	var panel=PanelContainer.new();add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge=MarginContainer.new();panel.add_child(edge)
	for side in ["left","right","top","bottom"]:edge.add_theme_constant_override("margin_"+side,14)
	var col=VBoxContainer.new();edge.add_child(col);caption=label("",col)
	var pair=HBoxContainer.new();col.add_child(pair);current=label("",pair);current.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label("→",pair);next_stage=label("",pair);next_stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	odds=label("",col);odds.add_theme_color_override("font_color",Color("#f09b87"));odds.add_theme_font_size_override("font_size",23)
	var item=HBoxContainer.new();col.add_child(item);icon=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.custom_minimum_size=Vector2(46,46);item.add_child(icon);stock=label("",item);stock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	output=label("",col);output.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var bar=HBoxContainer.new();col.add_child(bar);buy=Button.new();actions(buy,"QuickBuyTome",bar,buy_tome);use=Button.new();actions(use,"UseUpgradeTome",bar,upgrade)
	var exit=Button.new();actions(exit,"CloseRanks",bar,close);exit.text="关闭"
	wire_native_button(buy,"skillmanage_quickbuybtn");wire_native_button(use,"skillmanage_uplevelbtn");wire_native_button(exit,"skillmanage_cancelbtn")
	close_requested.connect(close);refresh();popup_centered(size)
func refresh(msg=""):
	discard();view=api.inspect(p,key,book,path,ledger);buy.text="快捷购买";use.text="提升技能";buy.disabled=true;use.disabled=true
	if not view.ok:
		caption.text=view.message;current.text="";next_stage.text="";odds.text="";stock.text="";icon.texture=null;output.text=msg;return
	caption.text=view.name+" · "+view.skill
	current.text="当前 %d 级\n效果 +%d%%"%[view.rank,view.pct];next_stage.text="下级 %d 级\n效果 +%d%%"%[view.target,view.next_pct]
	odds.text="当前成功率  %.1f%%"%(view.chance/10.)
	var loc=str(reader._ani("ani/ItemMinIcon.Ani").get("item"+view.item,""))
	icon.texture=reader.texture(reader.locate(loc)) if loc!="" else null
	icon.tooltip_text=("原图标："+loc) if icon.texture!=null else ("本机缺原图，未借图："+loc)
	stock.text="%s　现有 %d 本\n原价 %d 普通灵石 / 本"%[view.title,view.count,view.price]
	buy.disabled=not view.enabled_tier;use.disabled=not view.available
	output.text=msg if msg!="" else ("当前本机上限已到，本宠已获等级保留。" if not view.enabled_tier else "失败也消耗一本；购买不自动升级。起始成功率为本机设置，非原服定值。")
	odds.tooltip_text="原表字段 usUpSucRate=%s；未据此推算服务器起始率或单位。"%view.raw_rate
func buy_tome():
	if buy.disabled:return
	if intent!="buy":
		discard()
		if not model_ready:model_ready=shop.prepare(path,true)
		var q=shop.quote(p,view.item) if model_ready else {"ok":false,"message":"无法核原商城货架。"}
		if not q.ok:refresh(str(q.message));return
		intent="buy";token=q.token;buy.text="确认购买";use.text="提升技能";output.text="用 %d 普通灵石购买 1 本%s？不尝试升阶。"%[q.price,q.name];return
	var result=shop.commit(p,token,writer);refresh(result.message)
	if result.ok:changed.emit(result.message)
func upgrade():
	if use.disabled:return
	if intent!="use":
		discard();var q=api.quote(p,key,book,path,ledger)
		if not q.ok:refresh(q.message);return
		intent="use";token=q.token;use.text="确认消耗";buy.text="快捷购买";output.text=q.message;return
	var res=api.commit(p,token,ledger,writer);refresh(res.message)
	if res.ok:changed.emit(res.message)

func wire_native_button(btn:Button,section:String):
	# Source GUI 1872: structural action references; labels remain visible during confirmation.
	var raw=reader._ani("ani/Control.ani");var rel=str(raw.get(section,""))
	if not rel.begins_with("data/interface/skillmanage/"):return
	var t=reader.texture(reader.locate(rel));btn.tooltip_text="原控件："+rel+("，本机无原DDS，使用文字。" if t==null else "")
	if t==null:return
	# Use the actual sign as an icon: do not stretch a source pressed/hover state over an invented window.
	btn.icon=t;btn.expand_icon=true;btn.add_theme_constant_override("icon_max_width",45)
