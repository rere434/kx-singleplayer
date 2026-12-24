extends SceneTree
const Store=preload("res://app/persistence.gd")
const Model=preload("res://game/stone_xp_exchange.gd")
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var src=Store.unpack_slot(Store.read_json(a[0]).value);var dst=Store.unpack_slot(Store.read_json(a[1]).value)
	var old=src.profile;var p=dst.profile;var q=p[Model.KEY];var eq=preload("res://quests/bamboo_trial/trial.gd")
	var t=[int(old.wins)==28 and int(p.wins)==28,int(old.gold)==123 and int(p.gold)==75,int(old.level)==144 and int(p.level)==144,int(old.xp)==50 and int(p.xp)==75,int(old.inventory[Model.BLOOD])==1 and int(p.inventory[Model.BLOOD])==2,int(q.blood)==1 and int(q.white)==0 and Model.Feed.valid_day(q.date),Model.Yuan.owner_matches(q.owner,Model.Yuan.owner(p)),dst.world.logical_arrival=="1000" and int(dst.world.cell[0])==277 and int(dst.world.cell[1])==218]
	var c=old.duplicate(true);c.inventory[Model.BLOOD]=2;c.gold=75;c.xp=75;c[Model.KEY]=q;c[Model.State.KEY][Model.State.SUPPLY].stock[Model.BLOOD]=2
	t.append(eq.same_data(p,c))
	print("STONE_XP_COLD ",JSON.stringify(t));quit(0 if false not in t else 1)
