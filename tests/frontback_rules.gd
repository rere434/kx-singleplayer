extends SceneTree
const F=preload("res://game/frontback.gd")
const G=preload("res://game/trap_grid.gd")
const A=preload("res://game/school_immortal_arrays.gd")
var good=0;var fails=[]
func ck(x:bool,why:String):
	if x:good+=1
	else:fails.append(why)
class Toy:
	var units={"hero1":{"id":"hero1","side":"ally","hp":90,"mp":18,"name":"hero","source_appearance":"actor_0003"},"pet1":{"id":"pet1","side":"ally","hp":61,"mp":25,"name":"pet","source_appearance":"monster_001","assist_uid":"born","source_type":"123","source_pet_id":"p1"},"enemy1":{"id":"enemy1","side":"enemy","hp":88}}
	var frontback_opts={"enabled":true,"cost":"consume_turn","rows":"paired_after_command"};var frontback_owned={"p1":{"type":"123","uid":"born"}}
	var frontback_at=-1;var actor="hero1";var round_no=1;var result="";var yuan_active="hero";var advanced=0;var last_message=""
	func finish_ground_action(e:Array,_u:Dictionary,msg:String):
		advanced+=1;last_message=msg;actor="pet1";return {"ok":true,"events":e}
func _initialize():
	var s=Toy.new();var a=s.units.hero1;var b=s.units.pet1;var base=JSON.parse_string(FileAccess.get_file_as_string(F.BASE))
	ck(F.parse(base,{}).rows=="paired_after_command" and F.parse(base,{}).cost=="consume_turn","declared defaults")
	ck(F.parse(base,{"cost":"free_once_per_round","rows":"legacy_diagonal"}).size()==3,"auditable local choices")
	for invalid in [{"enabled":1},{"cost":"grant_extra_actor"},{"rows":"guess"},{"fake":1},[]]:ck(F.parse(base,invalid).is_empty(),"reject bad field "+str(invalid))
	ck(F.key("[SYSTEM]\nKey=Alt,S\n[SWITCH_POS]\n Key=Alt,S\nExTip=x")=="ALT,S","independent combat section, not same-key system")
	ck(F.key("[SYSTEM]\nKey=Alt,S").is_empty() and F.key("[SWITCH_POS]\nKey=Alt,S\n[SWITCH_POS]\nKey=Alt,S").is_empty(),"missing/duplicate combat section refused")
	var before=G.occupied(s.units);var path1=G.path(s.units,"enemy1","hero1");var path2=G.path(s.units,"enemy1","pet1")
	ck(F.row(a)=="front" and F.row(b)=="front","unchanged legacy diagonal for unswapped uses")
	s.frontback_owned={};ck(not F.can(s),"no birth registration/borrowed trial");s.frontback_owned={"p1":{"type":"123","uid":"wrong"}};ck(not F.can(s),"impostor same species")
	s.frontback_owned.p1.uid="born";b.assist_uid="";ck(not F.can(s),"field body lacking all UID evidence refused");b.birth_source_uid="born";ck(F.can(s),"intrinsic true birth accepted even when no separate star response");s.actor="pet1";ck(not F.can(s),"other actor");s.actor="hero1";s.yuan_active="yuan";ck(not F.can(s),"not owner body");s.yuan_active="hero";b.hp=0;ck(not F.can(s),"no dead pet swap");b.hp=61
	var hist={"target":"pet1","old_effect":7};b.old_array=hist.duplicate();var r=F.install(s);var after=G.occupied(s.units)
	ck(r.ok and r.events[0].pet_uid=="born" and s.advanced==1 and not F.can(s),"one valid action and source identity")
	ck(is_same(a,s.units.hero1) and is_same(b,s.units.pet1) and [a.hp,b.hp,a.mp,b.mp]==[90,61,18,25] and b.old_array==hist,"same bodies and old buff snapshot untouched")
	ck(after.hero1==before.pet1 and after.pet1==before.hero1 and after.enemy1==before.enemy1,"actual occupancy reversed")
	ck(G.path(s.units,"enemy1","hero1")==path2 and G.path(s.units,"enemy1","pet1")==path1,"two true melee paths switch; not cosmetic")
	ck(F.row(a)=="front" and F.row(b)=="rear","confirmed pair direction after swap")
	var fs=A.scope("100025",1,"hero1",F.row(a));var rs=A.scope("100025",1,"pet1",F.row(b));ck(fs.speed_pct>0 and fs.in_pct==0 and rs.in_pct<0 and rs.speed_pct==0,"new actual immortal row gains differ")
	var cold={"id":"pet1","hp":77,"source_pet_id":"next"};F.inherit_position(b,cold);ck(F.slot(cold)=="hero1" and not b.has(F.ROLE) and F.row(cold)=="rear","reserve retains no slot, incoming body inherits field position")
	F.inherit_position(cold,b);s.actor="hero1";ck(not F.can(s),"no repeated command inside same round")
	s.round_no=2;s.frontback_opts.cost="free_once_per_round";ck(F.install(s).ok and s.advanced==1 and s.actor=="hero1" and not F.can(s),"configured free consumes round mark not second free action")
	ck(G.occupied(s.units)==before and F.row(a)=="rear" and F.row(b)=="front","restored actual cells after second command, explicit paired inference")
	b.physical_slot="hero1";ck(not F.can(s) and G.occupied(s.units).is_empty(),"invalid duplicate slot rejected");b.physical_slot="pet1"
	s.round_no=3;s.frontback_opts.rows="legacy_diagonal";F.install(s);ck(F.row(a)=="front" and F.row(b)=="front","opt-in prior row algorithm, genuine physical cells still exchange")
	print("FRONTBACK_RULES ",JSON.stringify({"passed":good,"failed":fails}));quit(0 if fails.is_empty() else 1)
