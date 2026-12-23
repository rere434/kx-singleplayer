extends SceneTree
const SourceCurve=preload("res://game/experience_curve.gd")
var n=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,key:String):
	n+=1
	if not v:failed.append(key)
func run():
	var base="";for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):base=arg.trim_prefix("--asset-root=")
	var c=SourceCurve.new();var o=c.open(base)
	ck(o.ok and o.counts=={"hero":250,"pet":250,"cultivation":750},"actual 1250 complete raw rows")
	if not o.ok:print(o);quit(1);return
	ck(c.original_row("hero",13)==[13,894,3436,1,0,90,0,2500] and c.original_row("pet",13)==[13,625,3436,1,0,6],"actual sample 13 rows")
	ck(c.threshold("hero",13)==894 and c.threshold("hero",14)==1138 and c.threshold("pet",13)==625,"interpreted second field and independent pet curve")
	ck(c.threshold("hero",249)==4100000000 and c.threshold("pet",250)==4000000000,"64-bit raw values")
	ck(c.threshold("cultivation",13,1,1,1)==447 and c.threshold("cultivation",13)<0,"explicit raw type required")
	ck(c.threshold("hero",13,1,20)==45 and c.threshold("pet",1,1,20)==6,"explicit ceiling normalization")
	var p=c.advance("hero",13,0,894+1138+8)
	ck(p.ok and p.level==15 and p.xp==8 and p.levels==2 and p.accepted==2040,"multiple unequal original thresholds")
	p=c.advance("hero",13,893,1);ck(p.ok and p.level==14 and p.xp==0,"exact last XP")
	ck(not c.advance("hero",13,894,1).ok,"incompatible save does not silently move levels")
	p=c.advance("pet",249,0,5000000000);ck(p.ok and p.level==250 and p.xp==0 and p.accepted==4100000000 and p.discarded==900000000,"cap and excess precise 64-bit")
	ck(c.identity("hero",1,1)!=c.identity("hero",1,20) and c.identity("hero",1,1)!=c.identity("pet",1,1),"source fingerprints bind explicit curve variant")
	ck(not SourceCurve.parse_rows("1 2 3 4 5 6 7 8\n1 2 3 4 5 6 7 8",8).ok,"duplicate rejects")
	ck(not SourceCurve.parse_rows("1 2 3 4 5 6 7 8",8).ok,"missing rows reject")
	ck(not SourceCurve.parse_rows("1 0 3 4 5 6 7 8",8).ok,"zero threshold reject")
	var fixture=DirAccess.create_temp("kx-curve-source-copy-")
	if fixture!=null:
		fixture.make_dir_recursive("ini")
		for file_ in SourceCurve.FILES.values():
			var copied=FileAccess.open(fixture.get_current_dir().path_join("ini").path_join(file_),FileAccess.WRITE)
			copied.store_buffer(FileAccess.get_file_as_bytes(base.path_join("ini").path_join(file_)));copied.close()
		var clone=SourceCurve.new();ck(clone.open(fixture.get_current_dir()).ok and clone.fresh() and clone.identity("hero",1,20)==c.identity("hero",1,20),"exact private copied source identity independent of its path")
		var name=fixture.get_current_dir().path_join("ini/levexp.dat")
		var changed=FileAccess.get_file_as_string(name).replace("1 162 504 1 0 45 0 2500","1 163 504 1 0 45 0 2500")
		var fp=FileAccess.open(name,FileAccess.WRITE);fp.store_string(changed);fp.close()
		ck(not clone.fresh(),"source bytes changed after scan makes previous proof stale")
		ck(clone.open(fixture.get_current_dir()).ok and clone.identity("hero",1,20)!=c.identity("hero",1,20),"same directory changed data cannot reuse original identity")
	ck(not c.open(base.path_join("not_a_source")).ok and c.threshold("hero",13)<0 and c.meta.is_empty(),"source change cannot reuse old numbers")
	print("EXPERIENCE_CURVE_GUARD "+JSON.stringify({"checks":n,"errors":failed}));quit(0 if failed.is_empty() else 1)
