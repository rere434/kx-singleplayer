extends Window
signal changed(msg:String)
const N=preload("res://game/pet_nickname.gd")
const Reader=preload("res://world/source_reader.gd")
const SOURCE={"bg":["Eud_Rename_RenameBG","data/interface/eudemon/rename/renamebg.dds"],"edit":["Eud_Rename_RenameEditBG","data/interface/eudemon/rename/renameeditbg.dds"],"entry":["Eud_Name_RenameBtn","data/interface/eudemon/name/renamebtnnormal.dds"]}
var who={};var api=N.new();var ledger;var writer:Callable;var key="";var p={};var entry:LineEdit;var confirm:Button;var reset:Button;var status:Label;var source_state={};var ticket={};var reader=Reader.new()
static func original(reader_,what:String)->Texture2D:
	if not SOURCE.has(what):return null
	var row=SOURCE[what];var a=reader_._ani("ani/control.ani")
	var path=str(a.get(str(row[0]).to_lower(),""))
	return reader_.texture(reader_.locate(path)) if path==row[1] else null
func at(parent,node,x,y,w,h):
	parent.add_child(node);node.position=Vector2(x,y);node.size=Vector2(w,h);return node
func close():
	api.cancel();hide();queue_free()
func open(profile:Dictionary,id:String,birth,root:String,store:Callable):
	p=profile;key=id;ledger=birth;writer=store;who=N.subject(p,key,ledger);reader.open(root)
	title="幻兽改名";exclusive=true;transient=true;size=Vector2i(358,225)
	var c=Control.new();add_child(c);c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=original(reader,"bg");var field=original(reader,"edit")
	source_state={"bg":bg!=null,"edit":field!=null,"size":[205,138]}
	var pad:=Vector2(76,3)
	if bg!=null:
		var back=TextureRect.new();back.texture=bg;back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;back.mouse_filter=Control.MOUSE_FILTER_IGNORE;at(c,back,pad.x,pad.y,205,138)
	else:
		var back=Panel.new();back.mouse_filter=Control.MOUSE_FILTER_IGNORE;at(c,back,pad.x,pad.y,205,138)
	var title_=Label.new();title_.text="原种："+str(who.get("species","未核"));title_.tooltip_text=str(who.get("uid",""));at(c,title_,pad.x+25,pad.y+18,170,25)
	if field!=null:
		var ed=TextureRect.new();ed.texture=field;ed.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;ed.mouse_filter=Control.MOUSE_FILTER_IGNORE;at(c,ed,pad.x+40,pad.y+52,110,16)
	entry=LineEdit.new();entry.name="PetNameInput";entry.placeholder_text="输入昵称";entry.text=str(who.get("old",""));entry.max_length=int(N.settings().get("max_characters",32));at(c,entry,pad.x+33,pad.y+45,139,30)
	confirm=Button.new();confirm.name="ConfirmRename";confirm.text="确定";at(c,confirm,pad.x+18,pad.y+100,75,28)
	var cancel=Button.new();cancel.text="取消";at(c,cancel,pad.x+110,pad.y+100,75,28);cancel.pressed.connect(close)
	reset=Button.new();reset.name="RestorePetName";reset.text="恢复原名";at(c,reset,5,145,92,28)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;at(c,status,6,176,346,47)
	status.text=("真实原底图。" if bg!=null else "本机样本缺原更名底图，按原控件位置显示。")+" 每次确认"+str(int(N.settings().get("ordinary_fee",0)))+"普通币（本机配置）。"
	if not who.ok:status.text=who.message
	confirm.disabled=not who.ok;reset.disabled=not who.ok or who.get("old","")==""
	entry.text_changed.connect(func(_v):if not ticket.is_empty():unquote())
	confirm.pressed.connect(func():request(false));reset.pressed.connect(func():request(true));close_requested.connect(close);popup_centered(size);entry.grab_focus()
func unquote():
	api.cancel();ticket={};confirm.text="确定";reset.text="恢复原名"
func request(restoring:bool):
	if not who.ok:return
	if not ticket.is_empty() and ticket.get("reset",false)==restoring and (restoring or ticket.get("entered","") == entry.text):
		var r=api.commit(p,int(ticket.token),ledger,writer);unquote()
		if r.ok:changed.emit(r.message);close()
		else:status.text=r.message
		return
	unquote();var q=api.quote(p,key,"" if restoring else entry.text,restoring,ledger)
	status.text=q.message
	if q.ok:
		ticket={"token":q.token,"reset":restoring,"entered":entry.text}
		if restoring:reset.text="确认恢复"
		else:confirm.text="确认更名"
