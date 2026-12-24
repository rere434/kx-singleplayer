extends Window
signal changed(msg:String)
const A=preload("res://game/pet_skill_achievements.gd")
const Reader=preload("res://world/source_reader.gd")
var api=A.new();var p={};var key="";var l;var put:Callable;var token=0;var chosen="66"
var names={};var heading:Label;var who:Label;var desc:Label;var reward:Label;var status:Label;var level:Label;var go:Button;var art:TextureRect
var reader=Reader.new();var frame_index={};var native_bg=false;var native_icon=false
func place(c,n,x,y,w,h):
	c.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h);return n
func label(c,x,y,w,h,font:=14):
	var n=Label.new();n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",font);return place(c,n,x,y,w,h)
func close():api.cancel();hide();queue_free()
func original(sec:String,path:String):
	var f=str(frame_index.get(sec.to_lower(),""));return reader.texture(reader.locate(f)) if f==path else null
func open(profile:Dictionary,k:String,birth,root:String,writer:Callable):
	p=profile;key=k;l=birth;put=writer;title="幻兽成就";exclusive=true;transient=true;size=Vector2i(351,486)
	reader.open(root);frame_index=reader._ani("ani/control.ani");api.prepare(root)
	var c=Control.new();add_child(c);c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=original("Effort_EffortBG","data/interface/effort/effortbg.dds");native_bg=bg!=null
	if native_bg:
		var photo=TextureRect.new();photo.texture=bg;photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;photo.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(c,photo,5,4,339,434)
	else:
		var panel=Panel.new();panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(c,panel,5,4,339,434)
	heading=label(c,50,11,245,30,18);heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;heading.text="幻兽获得成就"
	who=label(c,19,52,313,31,15)
	art=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(c,art,20,122,54,54)
	var y=99;var i=0
	for id in A.WANT:
		var b=Button.new();b.text=A.WANT[id][2];b.name="PetAchievement"+id;place(c,b,83+(i%2)*122,y+floori(i/2.0)*40,119,38);b.pressed.connect(select.bind(id));names[id]=b;i+=1
	var cap=label(c,17,202,311,20,12);cap.text="按已选幻兽判断；不读取主人的等级替代。"
	level=label(c,23,228,304,26);desc=label(c,101,257,218,52);reward=label(c,101,316,218,55)
	var ds=label(c,17,257,76,30,12);ds.text="成就描述";var rw=label(c,17,316,76,30,12);rw.text="奖励描述"
	go=Button.new();go.name="SubmitPetAchievement";go.text="提交";place(c,go,49,395,97,31);go.pressed.connect(confirm)
	var end=Button.new();end.text="取消";place(c,end,205,395,78,31);end.pressed.connect(close)
	status=label(c,8,438,338,45,13);close_requested.connect(close);select(chosen);popup_centered(size)
func select(id:String):
	if id not in A.WANT:return
	api.cancel();token=0;chosen=id;var v=api.inspect(p,key,id,l);var pet=p.get("pets",{}).get(key,{})
	for k in names:names[k].disabled=(k==id)
	go.text="提交";go.disabled=not v.get("ready",false)
	who.text="幻兽名称："+str(v.get("name",pet.get("name","未核实")))
	level.text="幻兽等级：%d　需要：100"%int(pet.get("level",0))
	desc.text=str(v.get("row",{}).get("desc","未取得对应原成就数据。"))
	reward.text="本宠可分配点 +1\n已获得：%d 点"%int(v.get("points",0)) if v.get("ok",false) else "未核，不发点。"
	art.texture=original("Eud_Achieve8","data/efforticon/pet8ico.dds");native_icon=art.texture!=null
	status.text=("原底图。" if native_bg else "按原窗口坐标，样本缺底图。")+str(v.get("message",api.why))
func confirm():
	if token==0:
		var q=api.preview(p,key,chosen,l);status.text=q.message
		if q.ok:token=q.token;go.text="确认领取"
		return
	var r=api.submit(p,token,l,put);select(chosen);status.text=r.message
	if r.ok:changed.emit(r.message)
