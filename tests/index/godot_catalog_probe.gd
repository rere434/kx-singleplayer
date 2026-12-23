extends SceneTree
const Catalog = preload("res://runtime/local_catalog.gd")
func _initialize() -> void:
 var args := OS.get_cmdline_user_args()
 if args.size() == 0:
  quit(2)
  return
 var root: String = args[0]
 var r := Catalog.scan(root)
 var answer := {"status":r.status, "ok":r.ok, "version":r.version, "files":r.counts.files, "counts":r.counts.categories, "collision_keys":r.collisions.keys(), "diagnostics":r.diagnostics.size(), "resolved":false,"unsafe_resolved":false,"stale_resolved":false}
 if args.size() > 1:
  answer.resolved = not Catalog.resolve_relative(root,args[1],r).is_empty()
  answer.unsafe_resolved = not Catalog.resolve_relative(root,"../not-allowed.png",r).is_empty()
  answer.stale_resolved = not Catalog.resolve_relative(root.path_join("another root"),args[1],r).is_empty()
 print("CATALOG_RESULT ",JSON.stringify(answer))
 quit()
