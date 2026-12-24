extends SceneTree
## Read-only, source/identity/pose preflight. No world, battle, skill writer,
## mount state, registration, save migration, reward or source modification.
const Local=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Disk=preload("res://app/persistence.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Journal=preload("res://game/pet_journal.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Addition=preload("res://game/addition_state.gd")
const Scope=preload("res://game/reviewed_amount1_egg.gd")
const Native=preload("res://units/native_model_variants.gd")
const MAX=8*1024*1024
const REVIEW="res://rules/reviewed_amount1_egg_links.json"
const DEER="413100"
var source=""
var opts={}
var codec=Codec.new()

func _initialize():run.call_deferred()
func numeric(s:String,hi:int=99999999)->bool:
	if s.is_empty() or s.length()>10:return false
	for n in s.to_ascii_buffer():
		if n<48 or n>57:return false
	return int(s)>=0 and int(s)<=hi
func safe_absolute(path:String,kind:String)->String:
	# Only explicit local paths; reject links at each component. No recursive
	# user-space search, no automatic selection of a user's real save.
	var p=path.replace("\\","/").strip_edges()
	if not p.is_absolute_path() or p.begins_with("//") or p.split("/").has(".."):return ""
	p=p.simplify_path()
	if kind=="file":
		if not FileAccess.file_exists(p):return ""
	elif not DirAccess.dir_exists_absolute(p):return ""
	var q=p
	for _i in 100:
		var parent=q.get_base_dir()
		if parent==q or parent.is_empty():break
		var d=DirAccess.open(parent)
		if d==null or d.is_link(q.get_file()):return ""
		q=parent
	return p
func bytes(p:String,cap:int)->PackedByteArray:
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>cap:return PackedByteArray()
	return f.get_buffer(f.get_length())
func raw(rel:String,cap:int=MAX)->String:
	var b=bytes(Local.file(source,rel),cap)
	if b.is_empty() or b.has(0):return ""
	return codec._decode(b,codec._utf8_probe(b))
func rows_of(text:String)->Array:
	var rows=[]
	for l in text.split("\n",false):
		var line=l.strip_edges()
		if line.is_empty() or line.begins_with(";") or line.begins_with("#"):continue
		rows.append(line)
	return rows
func numbers(line:String)->PackedStringArray:return line.replace("\t"," ").split(" ",false)
func table_types(text:String)->Dictionary:
	var all_rows={};var dup={}
	for l in rows_of(text):
		var a=l.split("\t",true)
		if a.size()<86 or not numeric(a[0]):continue
		var id=str(int(a[0]))
		if all_rows.has(id):dup[id]=true
		all_rows[id]=a
	var out={}
	for id in all_rows:
		var a=all_rows[id]
		if dup.has(id) or a[1].is_empty() or not numeric(a[84],999999) or int(a[84])==0:continue
		if not numeric(a[79],9999) or a[79]!=a[80] or int(a[79])==0:continue
		out[id]={"type":id,"name":a[1],"look":str(int(a[79])),"mount":str(int(a[84])),"initial_attack_max":int(a[9]) if numeric(a[9],100000) else null}
	return out
func curve(text:String)->Dictionary:
	var by={};var dup=false;var other={1:0,2:0,4:0}
	for l in rows_of(text):
		var a=numbers(l)
		if a.size()<1 or a[0]!="4":
			if a.size()==6 and a[0] in ["1","2"]:other[int(a[0])]+=1
			continue
		if a.size()!=6 or not Array(a).all(func(n):return numeric(n,3000000000)):
			dup=true;continue
		var lev=int(a[1])
		if by.has(lev) or lev<1 or lev>250 or int(a[2])<1 or int(a[3])<1 or int(a[4])<1 or int(a[5])<1:
			dup=true;continue
		by[lev]={"level":lev,"upgrade_xp":int(a[2]),"battle_xp_field":int(a[3]),"battle_correction_field":int(a[4]),"minimum_mount_stars":int(a[5])}
		other[4]+=1
	var result=[]
	if not dup and by.size()==250:
		for i in range(1,251):result.append(by[i])
	return {"ok":not result.is_empty(),"source":"ini/DblCultivationType.ini","rows_by_type":other,"type4":result}
func scale_rows(t:String,valid:Dictionary)->Dictionary:
	var out={}
	for l in rows_of(t):
		var a=l.split("=",true)
		if a.size()!=2:continue
		var k=a[0].split(".",true)
		if k.size()!=2 or not valid.has(k[1]):continue
		var q=numbers(a[1])
		if q.size()!=2:continue
		if not out.has(k[1]):out[k[1]]={}
		out[k[1]][k[0]]=[float(q[0]),float(q[1])]
	return out
func head_groups(t:String)->Dictionary:
	var all={};var dup={};var section=""
	for l in rows_of(t):
		if l.begins_with("[") and l.ends_with("]"):
			section=l.substr(1,l.length()-2)
			if not numeric(section,999999):section="";continue
			section=str(int(section))
			if all.has(section):dup[section]=true
			all[section]={}
		elif section!="":
			var a=l.split("=",true)
			if a.size()!=2 or a[0] not in ["x","y"] or not a[1].is_valid_int() or abs(int(a[1]))>10000 or all[section].has(a[0]):
				dup[section]=true;continue
			all[section][a[0]]=int(a[1])
	var out={}
	for g in all:
		if not dup.has(g) and all[g].size()==2:out[g]=all[g]
	return out
func req_groups(t:String)->Dictionary:
	var by={};var region={};var bad={};var region_bad={};var section=""
	for l in rows_of(t):
		if l.begins_with("[") and l.ends_with("]"):section=l.substr(1,l.length()-2);continue
		var a=numbers(l)
		if section=="RegionStarReq":
			if a.size()==2 and numeric(a[0]) and numeric(a[1],10000):
				var k=str(int(a[0]))
				if region.has(k):region_bad[k]=true
				region[k]=int(a[1])
		elif section=="MountRideOnMotion" and a.size()==4 and Array(a).all(func(n):return numeric(n,999999)):
			var g=str(int(a[0]));var actor=str(int(a[1]))
			if not by.has(g):by[g]={}
			if by[g].has(actor):bad[g]=true
			by[g][actor]={"mount_on_action":int(a[2]),"rider_pose":int(a[3])}
	for k in bad:by.erase(k)
	for k in region_bad:region.erase(k)
	return {"groups":by,"region_minimum_stars":region}
func folder_map()->Dictionary:
	var out={}
	for f in Native.mount_folders(source):out[str(int(f))]=f
	return out
func manifest_index()->Dictionary:
	var selected=str(opts.get("--manifest",""))
	var path=safe_absolute(selected,"file") if selected!="" else Local.file(source,"_manifest/manifest_full.tsv.gz")
	if path=="":return {"ok":false,"state":"not_supplied_or_unreadable","groups":{}}
	var b=bytes(path,16*1024*1024)
	if path.to_lower().ends_with(".gz"):b=b.decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP)
	if b.is_empty():return {"ok":false,"state":"bad_or_oversized_manifest","groups":{}}
	var end=b.find(10)
	if end<0 or not b.slice(0,end).get_string_from_ascii().begins_with("path\tsize_bytes\t"):return {"ok":false,"state":"unrecognized_manifest","groups":{}}
	var groups={};var paths={};var pos=end+1
	# Some original manifest meta cells contain NUL. Scan just the path
	# cell as bytes; never parse or execute arbitrary metadata.
	while pos<b.size():
		end=b.find(10,pos)
		if end<0:end=b.size()
		var stop=b.find(9,pos)
		if end-pos>=10 and stop>=pos+10 and stop<end and stop-pos<=512:
			var prefix=b.slice(pos,pos+9).get_string_from_ascii().to_lower().replace("\\","/")
			if prefix=="c3/mount/":
				var l=b.slice(pos,stop).get_string_from_ascii().to_lower().replace("\\","/")
				var a=l.split("/",true)
				if a.size()>=4 and numeric(a[2],999999) and int(a[2])>0 and not a.has("..") and not a.has(".") and not a.has("") and not paths.has(l):
					paths[l]=true
					var g=str(int(a[2]));groups[g]=int(groups.get(g,0))+1
		pos=end+1
	return {"ok":true,"state":"path_index_only_not_decoded","groups":groups}
func preflight_save(path:String,types:Dictionary)->Dictionary:
	var p=safe_absolute(path,"file") if path!="" else ""
	if p=="":return {"status":"not_selected" if path=="" else "unreadable_or_unsafe","owned":[],"other_storage":[]}
	var original=bytes(p,16*1024*1024)
	var obj=JSON.parse_string(original.get_string_from_utf8())
	var disk=Disk.unpack_slot(obj) if obj is Dictionary and obj.get("format") is String and Role._exact_int(obj.get("format_version"),Disk.VERSION,Disk.VERSION) and obj.get("profile") is Dictionary and Role._exact_int(obj.profile.get("version"),1,1) else {"ok":false}
	if not disk.ok or Role.get_role(disk.get("profile",{})).is_empty():return {"status":"invalid_or_not_formal_slot","owned":[],"other_storage":[]}
	var profile=disk.profile
	# Birth validates saved identity against current source fingerprint. Journal
	# proof plus no duplicate/foreign containers required; this is consistency,
	# not anti-tamper attestation of an editable offline save.
	var ledger=Birth.new()
	var codex_path=str(opts.get("--codex",""))
	if codex_path!="":codex_path=safe_absolute(codex_path,"file")
	var loaded=ledger.open(source,codex_path if codex_path!="" else "res://rules/__mount_no_codex__.json")
	var owned=[];var others=[]
	for key in profile.pets:
		var pet=profile.pets[key]
		if not pet is Dictionary or not types.has(pet.get("type_id")):continue
		var t=types[pet.type_id]
		var a=ledger.inspect(pet) if loaded.get("ok",false) else {}
		var uid=str(a.get("uid",""))
		var proof=Journal.proof(pet)
		var why=Custody.conflict(profile,str(key),uid,"roster",str(key)) if uid!="" else "缺经核验出生记录"
		var j=profile.get(Journal.KEY,{})
		var stored=j.get("individuals",{}).get(uid,{}) if j is Dictionary and j.get("individuals") is Dictionary else {}
		var journal_match=Journal.valid(j) and not stored.is_empty() and stored.get("type")==t.type and stored.get("acq")==proof and stored.get("born")==a.get("born") and pet.get("birth6",{}) is Dictionary and stored.get("fp")==pet.get("birth6",{}).get("row_sha256","")
		var verified=a.get("ok",false) and not proof.is_empty() and why=="" and pet.get("name")==t.name and pet.get("avatar")=="monster_"+t.look
		owned.append({"type":t.type,"name":t.name,"mount":t.mount,"location":"roster","receipt_route":str(proof.get("route","")) if verified else "unverified","birth_source_consistent":verified,"uid_summary":uid.sha256_text().left(12) if verified else "", "journal_corroborated":journal_match if verified else false,"star_gate_status":"occupation_level_unavailable","stars":int(pet.total_stars) if Role._exact_int(pet.get("total_stars"),0,1000000) else null,"deployed":pet.get("deployed",false)==true,"status":"owned_source_consistent_not_ride_admitted" if verified else "record_unverified"})
	# Archived sightings and pending egg slots are never carried ownership.
	# Report typed records in other custody only as unavailable to mount now.
	var bins={"home":["singleplayer_home","pets"],"city":["local_city_pet_keeper_v1","pets"],"cage":["capture","cages"],"classroom":["local_pet_classroom_v1","active"],"barracks":["local_pet_barracks_v1","stationed"]}
	for label in bins:
		var container=profile.get(bins[label][0],{})
		var entries=container.get(bins[label][1],{}) if container is Dictionary else {}
		if not entries is Dictionary or entries.size()>10000:continue
		for key in entries:
			var pet=entries[key]
			if label in ["cage","classroom","barracks"]:pet=pet.get("pet",{}) if pet is Dictionary else {}
			if pet is Dictionary and types.has(pet.get("type_id")):
				others.append({"type":pet.type_id,"location":label,"status":"stored_record_not_ride_admitted"})
	var marks=Addition.inspect(profile)
	for v in marks.get("pieces",{}).values():
		var seal=v.get("seal",{})
		var pet=seal.get("pet",{}) if seal is Dictionary else {}
		if pet is Dictionary and types.has(pet.get("type_id")):others.append({"type":pet.type_id,"location":"sealed","status":"stored_record_not_ride_admitted"})
	var checked_after=bytes(p,16*1024*1024)==original
	return {"status":"formal_slot_read_only","unchanged_during_read":checked_after,"owned":owned if checked_after else [],"other_storage":others if checked_after else [],"rider_occupation":"not_implemented_no_enrollment","role_avatar":Role.get_role(profile).avatar,"slot_written":false}
func media(folder:String)->Dictionary:
	if folder=="":return {"status":"no_exact_physical_directory","probe":"not_run"}
	var m=Native.inspect(source,folder,"1","mount")
	# Only emit numeric evidence; do not expose absolute source paths or raw data.
	return {"status":"actual_decoded_default_pair" if m.get("ok",false) else "default_pair_invalid_or_missing","probe":"actual_native_model_variants.inspect","default_stem":"1","bones":m.get("bones",0),"named_anchor":not m.get("anchor_bind",{}).is_empty(),"verified_actions":m.get("actions",{}),"knows_formal_rider_pose":false}

func run():
	for a in OS.get_cmdline_user_args():
		var i=a.find("=")
		if i<=0 or opts.has(a.left(i)) or a.left(i) not in ["--source","--save","--manifest","--codex","--type","--detail"]:print("MOUNT_PREFLIGHT_USAGE --source=... [--save=...] [--manifest=...] [--codex=...] [--type=...] [--detail=summary|full]");quit(2);return
		opts[a.left(i)]=a.substr(i+1)
	if str(opts.get("--detail","summary")) not in ["summary","full"]:print(JSON.stringify({"schema":"kx.mount-readiness/1","status":"bad_detail_option","read_only":true}));quit(2);return
	var detail_full=opts.get("--detail","summary")=="full"
	source=safe_absolute(str(opts.get("--source","")),"directory")
	if source=="":print(JSON.stringify({"schema":"kx.mount-readiness/1","status":"unusable_source","read_only":true}));quit(2);return
	codec.root_path=source;codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var ver=raw("version.dat",256).strip_edges()
	if ver!="5670":print(JSON.stringify({"schema":"kx.mount-readiness/1","status":"unreviewed_source_version","read_only":true}));quit(2);return
	var types=table_types(raw("ini/EudemonType.ini"))
	var raw_scale=raw("ini/MountScale.ini");var scale=Scope.riding_groups(raw_scale);var scale_values=scale_rows(raw_scale,scale)
	var head=head_groups(raw("ini/MountHeadPos.ini"))
	var req_dat=req_groups(raw("ini/MountReq.dat"))
	var req_ini=req_groups(raw("ini/MountReq.ini"))
	var folders=folder_map();var target=manifest_index()
	var owner=preflight_save(str(opts.get("--save","")),types)
	var by_group={}
	for id in types:
		var g=types[id].mount
		if not by_group.has(g):by_group[g]=[]
		by_group[g].append(id)
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(REVIEW))
	var reviewed={};var want={}
	for egg in manifest.rows:
		var r=manifest.rows[egg]
		if r.kind in ["riding","premium_hold"]:
			var why=Scope.source_reason(r,scale)
			reviewed[r.type]={"original_egg":str(egg),"reviewed_name":r.name,"reviewed_mount":r.mount,"purchase_scope":"optional_riding_reserve" if why=="" else "held_candidate","reason":why}
			want[r.type]=true
	if types.has(DEER):want[DEER]=true
	var only=str(opts.get("--type",""))
	if only!="" and not numeric(only):quit(2);return
	if only!="" and not types.has(only):print(JSON.stringify({"schema":"kx.mount-readiness/1","status":"type_not_uniquely_linked","read_only":true}));quit(2);return
	if only!="":want[only]=true
	for x in owner.owned:want[x.type]=true
	for x in owner.other_storage:want[x.type]=true
	var detailed=[];var known_groups=[];var unknown=[]
	for g in folders:
		var linked=by_group.get(g,[])
		if linked.size()!=1:unknown.append({"group":g,"type_links":linked.size(),"reason":"no_unique_original_type_link"})
		else:known_groups.append(g)
	var ids=want.keys();ids.sort();var cache={};var probes=0
	for id in ids:
		var t=types.get(id,{})
		var rev=reviewed.get(id,{})
		if t.is_empty():
			detailed.append({"type":id,"original_type_row_missing_or_ambiguous":true,"review":rev,"ride_admitted":false});continue
		var g=t.mount;var folder=str(folders.get(g,""))
		var linked=by_group.get(g,[]).size()==1
		var local_rows=Native.files(source,folder,"mount") if folder!="" else []
		var rx=req_dat.groups.get(g,{});var ri=req_ini.groups.get(g,{})
		var row={"type":id,"name":t.name,"look":t.look,"mount":g,"review":rev,"unique_mount_type_link":linked,"local_exact_directory":folder!="","same_stem_pair_count":local_rows.filter(func(r):return r.model and r.texture).size(),"target_index_paths":int(target.groups.get(g,0)) if target.ok else null,"scale_group_valid":scale.has(g),"scale_raw_pairs":scale_values.get(g,{}),"head_position":head.get(g,null),"ride_on_dat":rx,"ride_on_ini":ri,"dat_ini_same_rows":rx==ri,"ride_admitted":false,"media":{"probe":"not_run"}}
		# Probe only explicitly chosen / actual carried source groups and the
		# known deer pilot. Do not render hundreds of full-client variants.
		var should=id==DEER or id==only or owner.owned.any(func(x):return x.type==id and x.birth_source_consistent)
		if should and folder!="" and linked:
			if cache.has(g):row.media=cache[g]
			elif probes<16:
				row.media=media(folder);cache[g]=row.media;probes+=1
		elif folder=="":row.media=media("")
		var reasons=[]
		if not linked:reasons.append("ambiguous_original_mount_identity")
		if rev.has("reviewed_name") and rev.reviewed_name!=t.name:reasons.append("reviewed_source_name_changed")
		if rev.has("reviewed_mount") and rev.reviewed_mount!=g:reasons.append("reviewed_source_mount_changed")
		if folder=="":reasons.append("missing_exact_native_mount_directory")
		if not scale.has(g):reasons.append("missing_or_invalid_original_scale_group")
		if not head.has(g):reasons.append("missing_or_invalid_original_head_pos")
		if rx.is_empty():reasons.append("missing_original_dat_rider_pose_mapping")
		if not ri.is_empty() and rx!=ri:reasons.append("dat_ini_pose_mapping_conflict")
		if id==DEER:
			row.deer_authority_conflict={"official_pid":72,"same_stat":"initial_attack_max","client_value":t.initial_attack_max,"historical_reviewed_official_value":110,"status":"requires_explicit_species_review_not_auto_override"}
			reasons.append("deer_birth_bound_requires_explicit_authority_review")
		reasons.append("unimplemented_rider_enrollment_and_world_battle_integration")
		row.reasons=reasons
		if not detail_full and id!=only:
			row.scale_pair_count=row.scale_raw_pairs.size();row.erase("scale_raw_pairs")
			row.ride_on_dat_count=rx.size();row.ride_on_ini_count=ri.size();row.erase("ride_on_dat");row.erase("ride_on_ini")
		detailed.append(row)
	var c=curve(raw("ini/DblCultivationType.ini"))
	c.level_count=c.type4.size()
	if not detail_full:
		var chosen=[1,49,50,59,60,70,80,90,100,130,160,180,190,200,250]
		c.representative_levels=c.type4.filter(func(x):return x.level in chosen)
		c.erase("type4")

	var report={"schema":"kx.mount-readiness/1","read_only":true,"source_client":ver,"source_mount_species_rows":types.size(),"source_unique_mount_groups":by_group.size(),"physical_mount_groups":folders.size(),"target_manifest_state":target.state,"target_manifest_groups":target.groups.size() if target.ok else null,"physical_unique_type_groups":known_groups,"physical_unidentified_groups":unknown,"decoded_group_probes":probes,"selected_slot":owner,"species":detailed,"bima_wen":{"official_rule_url":"https://kx.99.com/guide/task/normal/xgbmw.shtml","raw_curve":c,"rank_source_status":"exact_source_rows_not_implemented" if c.ok else "missing_or_invalid","historical_guide_190_plus":60,"ordinary_battle_experience":"official_all_character_battle_xp_redirected_not_duplicate_reward","experience_ball":"official_same_occupation_growth_route_unimplemented","entry":"伯乐导航 map10271 (179,160), no verified enrollment NPC/quest transaction","source_region_star_rows_dat":req_dat.region_minimum_stars,"source_region_star_rows_ini":req_ini.region_minimum_stars,"region_mapping":"unverified_no_global_addition","source_role_mode":"unimplemented_no_auto_registration"},"real_riding_implemented":false,"real_special_battle_slot_implemented":false,"source_written":false,"save_written":false}
	print(JSON.stringify(report))
	quit(0)
