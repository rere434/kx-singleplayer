extends VBoxContainer
signal back_requested
const Service=preload("res://game/crystal_refinery.gd")
var system=Service.new();var chrome=preload("res://app/npc_dialog_art.gd").new()
var profile:Dictionary;var persist_profile:=Callable();var ids=[];var selected=""
var advanced:CheckButton
var chosen_uid=0
var items:OptionButton;var describe:Label;var commit_btn:Button;var check_btn:Button;var token=0;var onsite=false
func setup(p:Dictionary,base:String,b)->void:
	profile=p;system.setup(base,b);chrome.setup(base)
	var panel=PanelContainer.new();add_child(panel);var texture=chrome.tex("bg",1)
	if texture!=null:
		var skin=StyleBoxTexture.new();skin.texture=texture
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_texture_margin(side,18);skin.set_content_margin(side,20)
		panel.add_theme_stylebox_override("panel",skin)
	else:
		var fallback=StyleBoxFlat.new();fallback.bg_color=Color("#f2e1c4");fallback.set_content_margin_all(16);panel.add_theme_stylebox_override("panel",fallback)
	var col=VBoxContainer.new();panel.add_child(col)
	var title=Label.new();col.add_child(title);title.add_theme_color_override("font_color",Color("#823f28"));title.text="花儿 · 圣兽魔晶提炼" if onsite else "圣兽魔晶提炼 · 行囊代办（本机）"
	var lbl=Label.new();col.add_child(lbl);lbl.add_theme_color_override("font_color",Color("#67422c"));lbl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;lbl.text="未穿的无标记装备，可炼成一颗魔晶。良品100、上品300、精品1800能量。如需分解强化实物，须单独开启、点选实物号，再确认销毁。"
	advanced=CheckButton.new();advanced.text="显示可分解的强化或仙品实物（永久销毁）";col.add_child(advanced);advanced.toggled.connect(change_mode)
	items=OptionButton.new();col.add_child(items);items.item_selected.connect(pick)
	describe=Label.new();col.add_child(describe);describe.add_theme_color_override("font_color",Color("#67422c"));describe.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=HBoxContainer.new();col.add_child(row);check_btn=Button.new();check_btn.text="我要提炼圣兽魔晶";check_btn.icon=chrome.tex("choice");check_btn.add_theme_constant_override("icon_max_width",20);row.add_child(check_btn);check_btn.pressed.connect(quote)
	commit_btn=Button.new();commit_btn.text="确认销毁装备并提炼";row.add_child(commit_btn);commit_btn.pressed.connect(commit)
	var cancel=Button.new();row.add_child(cancel);cancel.text="取消";cancel.pressed.connect(func():drop();refresh())
	var back=Button.new();row.add_child(back);back.text="离开";back.pressed.connect(func():drop();back_requested.emit())
	refresh()
func drop()->void:system.cancel();token=0
func change_mode(_on:bool)->void:
	drop();selected="";chosen_uid=0;refresh()
func refresh(msg:="")->void:
	items.clear();var hard=advanced.button_pressed
	ids=(system.marked_candidates(profile) if hard else system.candidates(profile)) if system.batch.sha!="" else []
	if hard:items.add_item("请点选要永久销毁的实物号")
	for id in ids:
		var tag=""
		if hard:
			var proposed=system.Add.record(profile,id).is_empty()
			tag=(" · 仙品独件 "+id+"，待确认登记" if proposed else " · 实物#%d · %s"%[system.selection_uid(profile,id),id])
		items.add_item(system.source.label(id)+(tag if hard else " ×"+str(int(profile.inventory[id]))))
	if selected not in ids or (hard and chosen_uid!=system.selection_uid(profile,selected)):selected=ids[0] if not hard and not ids.is_empty() else "";chosen_uid=0
	if selected!="":items.select(ids.find(selected)+(1 if hard else 0))
	var q=system.preview(profile,selected,chosen_uid) if (not hard or chosen_uid>0) else {"ok":false,"message":"须点选具体实物；未选不会提炼。"}
	items.disabled=ids.is_empty();check_btn.disabled=not q.ok or token!=0;commit_btn.disabled=token==0
	describe.text=msg if msg!="" else (q.message if not ids.is_empty() else "暂无符合条件的实物，或本机原资料未核。")
func pick(i:int)->void:
	drop();var hard=advanced.button_pressed;var n=i-(1 if hard else 0)
	selected=ids[n] if n>=0 and n<ids.size() else "";chosen_uid=system.selection_uid(profile,selected) if hard else 0;refresh()
func quote()->void:
	if advanced.button_pressed and chosen_uid<=0:return
	var q=system.quote(profile,selected,chosen_uid);token=q.get("token",0);refresh(q.message)
func commit()->void:
	var r=system.commit(profile,token,persist_profile);token=0;refresh(r.message)
