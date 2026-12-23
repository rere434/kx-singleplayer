extends CenterContainer
signal back_requested
const Yuan=preload("res://game/yuan_ying.gd")
var profile:Dictionary
var source:String
var writer:Callable
var panel:Control
var status_label:Label
var detail:Label
var values:Label
var awaken:Button
var confirm:ConfirmationDialog
var offer:Dictionary={}
var native_skin=false
func put(c:Control,p:Vector2,s:Vector2)->Control:
	panel.add_child(c);c.position=p;c.size=s;return c
func text_(txt:String,p:Vector2,s:Vector2,fs:int=15,dark:bool=false)->Label:
	var l=Label.new();l.text=txt;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",Color("#6c3c20") if dark else Color("#fff0bd"));put(l,p,s);return l
func btn(txt:String,p:Vector2,s:Vector2,fn:Callable)->Button:
	var b=Button.new();b.text=txt;put(b,p,s);b.pressed.connect(fn);return b
func art(rel:String,p:Vector2,s:Vector2)->TextureRect:
	var r=TextureRect.new();r.texture=Yuan.texture(source,rel,true);r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;r.mouse_filter=Control.MOUSE_FILTER_IGNORE;put(r,p,s);return r
func setup(p:Dictionary,root_path:String,save:Callable):
	profile=p;source=root_path;writer=save
	panel=Control.new();panel.custom_minimum_size=Vector2(434,502);add_child(panel)
	var bg=art("data/interface/equip/infantequipbg.dds",Vector2(28,0),Vector2(399,500));native_skin=bg.texture!=null
	art("data/interface/equip/newbornequiptitle.dds",Vector2(166,6),Vector2(124,30))
	btn("人物",Vector2(0,48),Vector2(36,54),func():back_requested.emit())
	var tab=btn("元婴",Vector2(0,109),Vector2(36,54),func():pass);tab.disabled=true
	art("data/playerface/92.dds",Vector2(118,91),Vector2(120,120))
	text_("原元婴头像\n3D体型待取证",Vector2(116,206),Vector2(128,38),12,true)
	text_("独立装备槽\n尚未开启配置",Vector2(267,232),Vector2(147,36),12,true)
	detail=text_("",Vector2(74,243),Vector2(315,48),13,true)
	status_label=text_("",Vector2(75,284),Vector2(309,30),13,true)
	values=text_("",Vector2(150,306),Vector2(227,118),15,true)
	awaken=btn("凝结元婴",Vector2(260,442),Vector2(136,35),preview)
	btn("返回人物",Vector2(70,442),Vector2(100,35),func():back_requested.emit())
	confirm=ConfirmationDialog.new();confirm.title="凝结元婴";confirm.ok_button_text="确认凝结";confirm.cancel_button_text="取消";add_child(confirm);confirm.confirmed.connect(commit)
	refresh()
func refresh():
	var st=Yuan.status(profile);var cfg=Yuan.policy();var q=Yuan.quote(profile,source)
	awaken.disabled=not q.ok
	if st.ok and st.get("exists",false):
		var r=st.data;status_label.text="人物%d级　元婴%d级　经验%d/%d"%[int(profile.level),r.level,r.xp,r.basis]
		detail.text="元婴期｜普通斗法：辅助→元婴参战\n人物和元婴独立，不共用装备。"
		if cfg.is_empty() or not cfg.enabled or not Yuan.source_ok(source):
			detail.text="本机规则或原件暂不可用；原记录保存。";values.text="—\n—\n—\n—\n—\n—"
		else:
			var stat=Yuan.stats(r,cfg)
			values.text="%d\n%d\n%d\n%d\n%d\n—"%[stat.hp,stat.mp,stat.atk,stat.def,stat.spd]
		awaken.text="已凝结"
	else:
		status_label.text="人物%d级 ｜ 元婴尚未形成"%int(profile.level)
		detail.text=q.message
		values.text="—\n—\n—\n—\n—\n—"
func preview():
	offer=Yuan.quote(profile,source)
	if not offer.ok:return
	confirm.dialog_text=offer.message+"\n只授予独立等级和原头像，不绑定尚未证实的3D形态。"
	confirm.popup_centered(Vector2i(430,160))
func commit():
	var q=offer;offer={};var result=Yuan.commit(profile,source,q,writer)
	refresh()
	if not result.ok:detail.text=result.message
