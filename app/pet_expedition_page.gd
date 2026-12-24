extends VBoxContainer
## Original 2337/2338 five-row secret list + actual camp chooser, time and receipt.
const Secret=preload("res://game/pet_expedition.gd")
const Reader=preload("res://world/source_reader.gd")
const Star=preload("res://game/local_star_assessment.gd")
signal back_requested
var persist_profile:Callable
var logic=Secret.new()
var reader=Reader.new()
var profile:Dictionary
var allow_start=true
var mode="list"
var offset=0
var selected="1"
var keys=[]
var wrap:Control
var start_btn:Button
var note:Label
var confirm:ConfirmationDialog
var pending={}
var feedback=""
func now()->int:return int(Time.get_unix_time_from_system())
func box(bg:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=Color("#b77a4e");s.set_border_width_all(2);s.set_corner_radius_all(5);return s
func place(host:Control,n:Control,x:float,y:float,w:float,h:float)->void:host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,col:Color)->Panel:
	var n=Panel.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",box(col));place(host,n,x,y,w,h);return n
func text(host:Control,t:String,x:float,y:float,w:float,h:float,font:int=14)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#724527"));n.add_theme_font_size_override("font_size",font);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func button(host:Control,t:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var n=Button.new();n.text=t;n.add_theme_color_override("font_color",Color("#724527"));n.add_theme_color_override("font_hover_color",Color("#724527"));n.add_theme_stylebox_override("normal",box(Color("#ffdd9b")));n.add_theme_stylebox_override("hover",box(Color("#fff2bd")));n.add_theme_stylebox_override("pressed",box(Color("#efb975")));n.pressed.connect(cb);place(host,n,x,y,w,h);return n
func art(section:String,prefix:String)->Texture2D:
	var path=str(reader._ani("ani/control.ani").get(section.to_lower(),""))
	if not path.begins_with(prefix) or path.get_extension()!="dds":return null
	var f=reader.locate(path)
	if f.is_empty() or FileAccess.get_size(f)>8388608:return null
	return reader.texture(f)
func image_(host:Control,t:Texture2D,x:float,y:float,w:float,h:float,keep:=false)->void:
	if t==null:return
	var z=TextureRect.new();z.texture=t;z.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;z.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE;z.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,z,x,y,w,h)
func fmt(seconds:int)->String:
	return "%02d:%02d:%02d"%[int(seconds/3600),int(seconds/60)%60,seconds%60]
func setup(p:Dictionary,root:String,births=null,can_start:bool=true)->void:
	name="PetExpeditionPage";profile=p;allow_start=can_start;reader.open(root);logic=Secret.display_model(root,births)
	mode="list" if allow_start else "active"
	var sc=ScrollContainer.new();sc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(sc)
	var center=CenterContainer.new();center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;center.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.add_child(center)
	wrap=Control.new();wrap.custom_minimum_size=Vector2(940,530);center.add_child(wrap)
	confirm=ConfirmationDialog.new();confirm.title="秘境操作确认";confirm.ok_button_text="确定";confirm.cancel_button_text="取消";add_child(confirm);confirm.confirmed.connect(_commit);confirm.canceled.connect(func():pending={});confirm.close_requested.connect(func():pending={})
	rebuild()
func _tab(m:String)->void:mode=m;offset=0;pending={};feedback="";rebuild()
func rebuild()->void:
	for n in wrap.get_children():wrap.remove_child(n);n.queue_free()
	panel(wrap,0,0,940,530,Color("#ebbd94"));var bg=art("PetScenario_InsideBG","data/interface/petscenario/");image_(wrap,bg,0,0,940,530)
	var title=text(wrap,"秘境探索",12,9,920,31,21);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text(wrap,"本机仿原布局" if bg==null else "本机原底图",17,13,193,22,12)
	button(wrap,"×",901,9,30,30,func():back_requested.emit())
	var l=button(wrap,"原任务目录",13,43,135,32,_tab.bind("list"));l.disabled=not allow_start
	button(wrap,"正在探索",155,43,132,32,_tab.bind("active"))
	button(wrap,"奖励仓 / 乐园币",295,43,155,32,_tab.bind("rewards"))
	var d=logic.ledger(profile)
	if logic.error!="" or d.is_empty():text(wrap,"未核原秘境表或个体保管账本，不办理。"+logic.error,24,102,873,80);return
	text(wrap,"当前乐园币 %d　｜　已完成%d　放弃%d"%( [int(d.coins),int(d.completed),int(d.aborted)] ),465,48,453,29,15)
	if mode=="rewards":
		_rewards(d);return
	panel(wrap,12,86,576,404,Color("#f6d1a4"));panel(wrap,596,86,331,404,Color("#f0c6a0"))
	if mode=="active":
		_active(d);return
	var arr=logic.rows.keys();arr.sort_custom(func(a,b):return int(a)<int(b));offset=clampi(offset,0,maxi(0,ceili(float(arr.size())/5.)-1))
	var tile=art("PetScenario_SecretBG","data/interface/petscenario/")
	var j=0
	for id in arr.slice(offset*5,offset*5+5):
		var r=logic.rows[id];var y=94+j*71
		panel(wrap,18,y,563,67,Color("#eac18e"));image_(wrap,tile,18,y,563,67);image_(wrap,art("SecretArea_"+str(r.icon),"data/interface/summerevent/ico/"),24,y+5,55,55,true)
		text(wrap,"#"+id+" "+str(r.name),87,y+5,258,27,16)
		text(wrap,"原最多%d只 · 本机%s · 原基础率量纲%d"%[r.max_pets,fmt(Secret.duration(r,logic.settings)),r.base_chance_raw],87,y+33,390,29,13)
		var b=button(wrap,"选任务",478,y+13,91,39,_choose.bind(id));b.name="SecretTask"+id
		if selected==id:b.modulate=Color("#ffc183")
		j+=1
	button(wrap,"‹",200,458,51,28,func():offset-=1;rebuild())
	text(wrap,"%d/%d"%[offset+1,maxi(1,ceili(float(arr.size())/5.))],267,459,95,25)
	button(wrap,"›",373,458,51,28,func():offset+=1;rebuild())
	_selector(d)
	note=text(wrap,feedback,18,500,904,29,13)
func _choose(id:String)->void:selected=id;keys=[];feedback="";pending={};rebuild()
func _toggle(key:String)->void:
	if keys.has(key):keys.erase(key)
	elif keys.size()<int(logic.rows[selected].max_pets):keys.append(key)
	else:feedback="原任务最多允许%d只。"%logic.rows[selected].max_pets
	rebuild()
func _selector(d:Dictionary)->void:
	if not logic.rows.has(selected):return
	var r=logic.rows[selected]
	text(wrap,"#%s  %s · 本机选择探索"%[selected,r.name],609,91,303,28,17)
	text(wrap,r.description,608,120,303,42,13)
	var held=logic.camp.ledger(profile).stationed
	var busy={}
	for a in d.active.values():
		for q in a.party:busy[q.id]=true
	var sc=ScrollContainer.new();place(wrap,sc,611,167,300,115);var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(list)
	for key in held:
		var a=held[key];var b=CheckButton.new();b.text="%s  %d★  %s"%[a.pet.name,Star.effective(a.pet),"探索中" if busy.has(key) else a.family];b.name="SecretPet_"+str(key);b.button_pressed=key in keys;b.disabled=busy.has(key);b.toggled.connect(func(_v):_toggle(key));list.add_child(b)
	if held.is_empty():text(wrap,"尚未派驻兵营幻兽，请先在兵营存入。",614,172,297,45)
	var q=logic.preview(profile,selected,keys,now())
	var rate="请选真实驻营幻兽" if not q.ok else "本机成功率 %.2f%%"%(float(q.chance)/100.)
	var extra=[]
	for k in r.chance_parcels:extra.append(logic.items[k]+" ×"+str(r.chance_parcels[k]))
	text(wrap,"%s\n基本收获（本机可配）：%d币＋%d阶石×%d\n成功额外：原表%d币、%s。原星级额外包公式未证，暂不发。"%[rate,logic.settings.base_coins,logic.settings.base_stone_grade,logic.settings.base_stone_count,r.chance_coins,"；".join(extra)],608,288,305,127,13)
	start_btn=button(wrap,"开始探索",613,421,297,36,_start);start_btn.name="SecretDispatch";start_btn.disabled=not allow_start or not q.ok or not persist_profile.is_valid()
	text(wrap,"原任务290条；单机选择，不模拟服务器刷新。",608,462,307,24,12)
func _active(d:Dictionary)->void:
	var ids=d.active.keys();ids.sort();offset=clampi(offset,0,maxi(0,ceili(float(ids.size())/5.)-1));var j=0
	for id in ids.slice(offset*5,offset*5+5):
		var a=d.active[id];var r=logic.rows[a.task];var y=95+j*71;var left=maxi(0,int(a.end)-now())
		panel(wrap,19,y,561,67,Color("#eac18e"));image_(wrap,art("SecretArea_"+str(r.icon),"data/interface/summerevent/ico/"),24,y+5,55,55,true)
		text(wrap,r.name+" · "+("已完成" if left==0 else fmt(left)),82,y+5,390,25,16)
		var names=[]
		for q in a.party:names.append(logic.camp.ledger(profile).stationed[q.id].pet.name)
		text(wrap,"锁定："+", ".join(names)+"　｜　本机 %.2f%%"%[float(a.chance)/100.],82,y+31,388,31,13)
		var b=button(wrap,"领取" if left==0 else "终止",479,y+13,88,38,_settlement.bind(id,left>0));b.name="SecretSettle_"+id;j+=1
	if ids.is_empty():text(wrap,"没有正在探索的任务。",30,113,533,64,17)
	button(wrap,"‹",195,459,50,28,func():offset-=1;rebuild())
	text(wrap,"%d/%d"%[offset+1,maxi(1,ceili(float(ids.size())/5.))],261,459,97,25)
	button(wrap,"›",370,459,50,28,func():offset+=1;rebuild())
	text(wrap,"原秘境探索队不可从兵营取回，直至领取或终止。中途终止扣原表金币折算费用，无任何奖励。完成领取后的币、石与成功包进入独立账户，不扣出征资源。",609,98,306,154,16)
	button(wrap,"刷新倒计时",612,395,299,37,rebuild)
	note=text(wrap,feedback,18,500,904,29,13)
func _rewards(d:Dictionary)->void:
	panel(wrap,16,89,908,402,Color("#f4d2a5"));text(wrap,"乐园币：%d（实得%d，已支出%d）"%[int(d.coins),int(d.earned),int(d.spent)],31,102,869,31,19)
	var list=[]
	for k in d.stones:list.append("飞升石等级 "+str(k)+" ×"+str(int(d.stones[k])))
	text(wrap,"真实本机石账户："+("；".join(list) if not list.is_empty() else "尚未取得"),31,144,864,38,16)
	text(wrap,"原成功奖励：未拆包的真实原物品编号（独立秘境仓，不伪装已有普通背包消费者）",31,198,860,31,15)
	var sc=ScrollContainer.new();place(wrap,sc,31,241,864,192);var col=VBoxContainer.new();sc.add_child(col);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var eligible=logic.egg_availability(profile)
	for k in d.parcels:
		var line=HBoxContainer.new();col.add_child(line)
		var l=Label.new();l.text="#"+str(k)+"  "+str(logic.items[k])+" ×"+str(int(d.parcels[k]));l.add_theme_color_override("font_color",Color("#754421"));l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(l)
		if Secret.Eggs.SECRET_ROUTES.has(k):
			var b=Button.new();b.name="SecretOpenCroc" if k==Secret.Eggs.SECRET_PARCEL else "SecretOpen_"+k;b.text="开启一包（已核本机对应）";b.pressed.connect(_egg.bind(k));line.add_child(b);b.disabled=not eligible.get(k,false) or not persist_profile.is_valid()
	text(wrap,"十种已核本机对应蛋包可开；诸葛亮、其他包、原星级经验包及未知包仍待核；真实神石结晶到飞升台提炼/合成。币石独立，不混入人物金币。",31,446,858,37,13)
	note=text(wrap,feedback,18,500,904,29,13)
func _start()->void:
	if start_btn.disabled:return
	var q=logic.preview(profile,selected,keys,now())
	if not q.ok:feedback=q.message;rebuild();return
	pending={"op":"dispatch","q":q};confirm.dialog_text="派驻%d只本人营地幻兽，按当前单机配置计时%s。完成基础币/石，成功另发原表可核奖励进独立仓。不允许同宠重复派驻。"%[q.party.size(),fmt(q.duration)];confirm.popup_centered(Vector2i(467,169))
func _settlement(id:String,abort:bool)->void:
	var q=logic.settlement_quote(profile,id,abort,now())
	if not q.ok:feedback=q.message;rebuild();return
	pending={"op":"settle","q":q};confirm.dialog_text="终止原任务：实际扣%d银两，不发奖励，释放同一营地个体。"%q.fee if abort else "领取这次真正已完成的独立秘境账户奖励？同一任务不可重复领取。";confirm.popup_centered(Vector2i(446,148))
func _egg(parcel:String)->void:
	var q=logic.egg_quote(profile,parcel)
	if not q.ok:feedback=q.message;rebuild();return
	pending={"op":"egg","q":q};confirm.dialog_text="开启真实已获原%s %s一枚。完整原说明、旧同名同说明原礼包明确物种映射及本机原蛋外键共同复核；新秘境包装自身无原外键。获得原%s蛋一枚，无银/灵石费用，不直接赠出战宠。"%[q.parcel,logic.items[q.parcel],q.egg];confirm.popup_centered(Vector2i(489,205))
func _commit()->void:
	var q=pending;pending={}
	if q.is_empty():return
	var r=logic.egg_open(profile,q.q,now(),persist_profile) if q.op=="egg" else (logic.dispatch(profile,q.q,now(),persist_profile) if q.op=="dispatch" and allow_start else (logic.settle(profile,q.q,now(),persist_profile) if q.op=="settle" else Secret.no("未授权新派驻。")))
	feedback=str(r.message)
	if r.ok and q.op=="dispatch":mode="active";offset=0;keys=[]
	rebuild()
