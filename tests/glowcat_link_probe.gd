extends SceneTree
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:printerr("pass exactly one original sample root");quit(2);return
	var r=Reader.new();r.open(args[0])
	var t=Terrain.new();t.begin(r,"5topure05-01");while t.phase=="checking":t.step(1024,100000)
	var points=[];var anchor=Vector2i(34,11);var h=Vector2i(41,28);var c=Vector2i(52,42)
	if t.phase=="ready":
		for dy in range(-4,5):
			for dx in range(-4,5):
				var p=anchor+Vector2i(dx,dy);var a=Travel.path(t.raw,h,p);var b=Travel.path(t.raw,c,p)
				if not a.is_empty() and not b.is_empty():
					var core=Travel.new();var proof={};var cache={}
					var ok=core._leg_visible(t.raw,r,a,cache,proof) and core._leg_visible(t.raw,r,b,cache,proof)
					if ok:points.append([p.x,p.y,a.size(),b.size()])
	print(JSON.stringify({"phase":t.phase,"points":points}));quit()
