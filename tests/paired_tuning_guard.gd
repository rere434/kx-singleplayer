extends SceneTree
const Pair=preload("res://game/paired_reserve.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Book=preload("res://rules/rule_book.gd")
var checks=0
var errs=[]
func ck(v:bool,s:String):
	checks+=1
	if not v:errs.append(s)
	print("TWIN_TUNING ",v," ",s)
func override(data:Dictionary):
	var w=FileAccess.open(Pair.LOCAL,FileAccess.WRITE);w.store_string(JSON.stringify(data));w.close()
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME");var src=OS.get_environment("KX_SOURCE")
	if not home.get_file().begins_with("kx-pair-tuning-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or FileAccess.file_exists(Pair.LOCAL) or not src.is_absolute_path():quit(2);return
	var file=OS.get_environment("KX_M66_USERDIR").path_join("slot-01.json")
	if not FileAccess.file_exists(file):quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(file)).profile
	var b=Book.new();b.setup();b.catalog={"items":Gear.read_external(src).items}
	if not b.wear_source.load_local(src) or p.wins!=22 or Pair.inspect(p).slots!={"ring":"7","ear":"8"}:quit(3);return
	var original=Pair.inspect(p).duplicate(true)
	override({"enabled":false,"capacity":2})
	ck(Pair.inspect(p)==original and Pair.active(p).size()==2,"关后真实已穿两件属性位置均不删")
	var q=Pair.prepare(p,b,"rest","","8");ck(q.ok,"关闭仍可卸下真实#8")
	if not q.ok:quit(4);return
	var off=q.candidate
	ck(Pair.inspect(off).pieces.size()==2 and not Pair.prepare(off,b,"wear","","8").ok,"关闭阻止重新佩戴，但仍保留所有UID")
	q=Pair.prepare(off,b,"return","","8");ck(q.ok and q.candidate.inventory.get("150020")==1 and Pair.Add.record(q.candidate,"150020").uid==8,"关闭仍可将原UID及耐久转回普通库存")
	override({"capacity":3})
	# Only this overflow fixture supplies one synthetic spare in memory. No player save or original table is written.
	off.inventory["150030"]=1
	q=Pair.prepare(off,b,"take","150030")
	ck(q.ok,"容量3处于两个原有登记件时可再登记第三件")
	if not q.ok:quit(4);return
	var three=q.candidate;var key=q.uid;var snap=Pair.inspect(three).duplicate(true)
	override({"capacity":2})
	ck(Pair.inspect(three)==snap and Pair.inspect(three).pieces.size()==3 and Pair.active(three).size()==2,"缩容2仍完整保留已有3个UID和两处装备")
	q=Pair.prepare(three,b,"rest","",key)
	ck(q.ok and Pair.inspect(q.candidate).pieces.size()==3,"超额时仍能正常卸下而不删去新件")
	if not q.ok:quit(4);return
	var resting=q.candidate
	resting.inventory["150030"]=1
	ck(not Pair.prepare(resting,b,"take","150030").ok and Pair.prepare(resting,b,"wear","",key).ok,"缩容后不再新登记，但仍能操作原已登记件")
	override({"capacity":2.5})
	ck(Pair.cfg().is_empty() and Pair.inspect(resting).pieces.size()==3 and not Pair.prepare(resting,b,"take","150030").ok,"非法覆盖不暗回退、不写盘或删现有物品")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Pair.LOCAL))
	ck(Pair.cfg().enabled and Pair.cfg().capacity==32 and Pair.inspect(three)==snap and Pair.inspect(p)==original,"移除覆盖返回真实默认，物品与槽数未变")
	print("TWIN_TUNING_CHECKS ",JSON.stringify({"checks":checks,"errors":errs}));quit(0 if errs.is_empty() else 1)
