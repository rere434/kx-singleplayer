extends SceneTree
# Run this external probe using a real Godot 4.6 Linux binary with the Windows export PCK mounted.
func _initialize() -> void:
 var args := OS.get_cmdline_user_args()
 var needed: Array = []
 if args.size() >= 1:
  var f := FileAccess.open(args[0],FileAccess.READ)
  if f != null:
   needed = JSON.parse_string(f.get_as_text())
 var misses := []
 var hits := []
 for name in needed:
  var path := "res://" + str(name)
  if path.ends_with(".json"):
   if not FileAccess.file_exists(path):
    misses.append(path)
    continue
   var j := JSON.new()
   if j.parse(FileAccess.get_file_as_string(path)) != OK:
    misses.append(path)
    continue
  else:
   if not ResourceLoader.exists(path) or ResourceLoader.load(path) == null:
    misses.append(path)
    continue
  hits.append(name)
 if args.size() == 2:
  var notices := FileAccess.open(args[1],FileAccess.WRITE)
  if notices == null:
   quit(2)
   return
  notices.store_line("Godot Engine 4.6 — MIT license and bundled components")
  notices.store_line("https://godotengine.org/license/")
  notices.store_line(Engine.get_license_text())
  notices.store_line("\n=== Component attribution ===")
  notices.store_line(JSON.stringify(Engine.get_copyright_info(),"  "))
  notices.store_line("\n=== Full license texts ===")
  var licenses := Engine.get_license_info()
  var labels := licenses.keys()
  labels.sort()
  for label in labels:
   notices.store_line("\n"+str(label)+"\n"+str(licenses[label]))
  notices.close()
 print("PCK_PROBE ",JSON.stringify({"resource_count":hits.size(),"loaded":hits,"missing":misses}))
 quit(0 if not needed.is_empty() and misses.is_empty() else 2)
