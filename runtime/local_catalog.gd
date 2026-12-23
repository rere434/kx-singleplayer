extends RefCounted
# Read-only live index. External files are data, never loaded as Godot Resource/Script.
# scan() can be run on a worker Thread; do not call once per frame.
const SCHEMA := "kx-local-runtime/1.2"
const DOMAINS := ["ani", "map", "c3", "ini", "data", "music", "sound", "ec"]
const KINDS := {
 "image": ["dds", "tga", "png", "jpeg", "jpg", "webp"],
 "audio": ["wav", "ogg"], "model": ["c3"], "table": ["ani", "ini", "csv", "tsv", "json"],
 "map": ["dmap", "bmap", "pul", "scene", "rgn"]
}

static func _kind(basename: String) -> String:
 var rel := basename.replace("\\","/").to_lower()
 if rel.begins_with("ec/") and rel.count("/")==1 and rel.ends_with(".ec"):return "camera"
 var ext := basename.get_extension().to_lower()
 for group: String in KINDS:
  if ext in KINDS[group]:
   return group
 return "opaque"

static func _version(root: String) -> String:
 var d := DirAccess.open(root)
 if d == null or d.is_link("version.dat") or not d.file_exists("version.dat"):
  return ""
 var f := FileAccess.open(root.path_join("version.dat"), FileAccess.READ)
 if f == null or f.get_length() > 64:
  return ""
 var v := f.get_buffer(f.get_length()).get_string_from_ascii().strip_edges()
 if v.length() > 48:
  return ""
 for code in v.to_ascii_buffer():
  if not ((code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code in [46, 45, 95]):
   return ""
 return v

static func scan(path: String, cancelled:Callable=Callable()) -> Dictionary:
 var root := path.strip_edges().replace("\\","/").simplify_path()
 var r := {"ok":false, "status":"missing_root", "schema":SCHEMA,"root_id":root.sha256_text(),"version":"", "counts":{"files":0,"categories":{},"parsing":"not_checked","dependencies":"not_checked","preview_verified":0,"gameplay_verified":0,"world_candidates":0},"sample_paths":{},"paths":{},"collisions":{},"diagnostics":[]}
 if root.is_empty() or not root.is_absolute_path():
  return r
 var top := DirAccess.open(root)
 if top == null:
  if DirAccess.dir_exists_absolute(root):
   r.status = "unreadable_root"
  return r
 # Resolved values always remain relative to the user's chosen root. Skip filesystem links.
 r.version = _version(root)
 var tops := top.get_directories()
 var stack: Array[String] = []
 var domains: Array[String] = []
 for folder in tops:
  if folder.to_lower() in DOMAINS:
   if top.is_link(folder):
    r.diagnostics.append({"code":"link_not_followed","path":folder})
   else:
    domains.append(folder.to_lower())
    stack.append(folder)
 var recognized: Dictionary = {}
 var checked:=0
 while not stack.is_empty():
  if cancelled.is_valid() and cancelled.call():return {"ok":false,"status":"cancelled"}
  var rel: String = stack.pop_back()
  if rel.count("/") > 64:
   r.diagnostics.append({"code":"depth_limit","path":rel})
   continue
  var d := DirAccess.open(root.path_join(rel))
  if d == null:
   r.diagnostics.append({"code":"unreadable","path":rel})
   continue
  d.include_hidden = false
  if d.list_dir_begin() != OK:
   r.diagnostics.append({"code":"unreadable","path":rel})
   continue
  var name := d.get_next()
  while name != "":
   checked+=1
   if checked%256==0 and cancelled.is_valid() and cancelled.call():
    d.list_dir_end();return {"ok":false,"status":"cancelled"}
   var sub := rel.path_join(name)
   if d.is_link(name):
    r.diagnostics.append({"code":"link_not_followed","path":sub})
   elif d.current_is_dir():
    stack.append(sub)
   else:
    var k := _kind(sub)
    var low := sub.to_lower()
    if r.paths.has(low):
     if not r.collisions.has(low):
      r.collisions[low] = [r.paths[low]]
     r.collisions[low].append(sub)
    else:
     r.paths[low] = sub
    r.counts.files += 1
    r.counts.categories[k] = r.counts.categories.get(k,0)+1
    if k not in ["opaque","camera"]:
     recognized[k] = true
    if not r.sample_paths.has(k):
     r.sample_paths[k] = []
    if r.sample_paths[k].size() < 8:
     r.sample_paths[k].append(sub)
   name = d.get_next()
  d.list_dir_end()
 for low in r.paths:
  checked+=1
  if checked%256==0 and cancelled.is_valid() and cancelled.call():return {"ok":false,"status":"cancelled"}
  if low.begins_with("map/map/") and low.count("/")==2 and low.ends_with(".dmap") and not r.collisions.has(low):
   r.counts.world_candidates+=1
 for low in r.collisions:
  r.diagnostics.append({"code":"case_collision","paths":r.collisions[low]})
 if r.counts.files == 0 and (not domains.is_empty() or (tops.is_empty() and top.get_files().is_empty())):
  r.status = "empty_root"
 elif domains.size() < 2 or not ("map" in domains or "c3" in domains or "ani" in domains) or recognized.size() < 2:
  r.status = "wrong_root"
 else:
  r.status = "ok"
  r.ok = true
 return r

# Return an actual path only for an unambiguous, already catalogued, currently existing file.
static func resolve_relative(root: String, relative: String, report: Dictionary) -> String:
 var rel := relative.replace("\\","/")
 if report.get("root_id","") != root.strip_edges().replace("\\","/").simplify_path().sha256_text():
  return ""
 if _kind(rel) == "opaque" or not report.get("ok",false) or rel.is_absolute_path() or rel.contains(":") or ".." in rel.split("/"):
  return ""
 var low := rel.simplify_path().to_lower()
 if report.get("collisions",{}).has(low) or not report.get("paths",{}).has(low):
  return ""
 var real: String = report.paths[low]
 var p := root.replace("\\","/").simplify_path()
 for part in real.split("/"):
  var d := DirAccess.open(p)
  if d == null or d.is_link(part):
   return ""
  p = p.path_join(part)
 return p if FileAccess.file_exists(p) else ""
