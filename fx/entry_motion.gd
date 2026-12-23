extends RefCounted
## A bounded local alignment of the tail of an explicitly referenced original EC.
## The existing local stage, not a guessed client slot mapping, supplies the final view.
const Track=preload("res://fx/source_camera_track.gd")
const MAX_TAIL_MS=400.
var frames:Array=[]
var endpoint:Transform3D
var raw_end:Transform3D
var align:Basis
var distance_scale:=1.
var lens:=51.
var viewport:=Vector2.ZERO
var anchors:Dictionary={}
var home:Dictionary={}
var start_ms:=0.
var end_ms:=0.
var route:=""
var elapsed:=0.
var active:=false

static func raw_pose(f:Dictionary)->Transform3D:
	var d:Vector3=f.focus-f.eye
	var up=Vector3.FORWARD if absf(d.normalized().dot(Vector3.UP))>.999 else Vector3.UP
	return Transform3D(Basis.looking_at(d,up),f.eye)

func _camera(ms:float)->Transform3D:
	var q=raw_pose(Track.at(frames,ms))
	return Transform3D(align*q.basis,endpoint.origin+align*(q.origin-raw_end.origin)*distance_scale)

func _project(t:Transform3D,point:Vector3)->Vector3:
	var p=t.affine_inverse()*point;var z=-p.z
	if z<=10.:return Vector3(INF,INF,z)
	var half=tan(deg_to_rad(lens*.5))
	return Vector3(viewport.x*.5+p.x*viewport.y/(2.*z*half),viewport.y*.5-p.y*viewport.y/(2.*z*half),z)

func pose(ms:float)->Dictionary:
	if frames.is_empty():return {}
	var t=_camera(ms);var seats={}
	for id in anchors:
		var p=_project(t,anchors[id])
		var q:float=home[id].depth/p.z
		seats[id]={"foot":Vector2(p.x,p.y),"height":home[id].height*q}
	return {"transform":t,"seats":seats}

func visible_pose(p:Dictionary)->bool:
	if p.is_empty() or not p.transform.is_finite() or p.transform.origin.y<100.:return false
	for id in p.seats:
		var s:Dictionary=p.seats[id];var at:Vector2=s.foot;var h:float=s.height
		if not at.is_finite() or not is_finite(h) or h<12. or h>home[id].height*1.12 or h<home[id].height*.64:return false
		if at.x-h*.58<0. or at.x+h*.58>viewport.x or at.y-h*1.1<0. or at.y+maxf(20.,h*.16)>viewport.y-29.:return false
	# Refuse substantially colliding local billboards rather than silently hiding them.
	for id in p.seats:
		for other in p.seats:
			if str(id)>=str(other):continue
			var a:Dictionary=p.seats[id];var b:Dictionary=p.seats[other]
			var aw:float=a.height*.40;var bw:float=b.height*.40
			var aa=Rect2(a.foot-Vector2(aw,a.height),Vector2(aw*2,a.height))
			var bb=Rect2(b.foot-Vector2(bw,b.height),Vector2(bw*2,b.height))
			if aa.intersection(bb).get_area()>minf(aa.get_area(),bb.get_area())*.28:return false
	return true

func prepare(path:String,cam:Camera3D,focus:Vector3,v:Vector2,seats:Dictionary)->bool:
	active=false;frames=[];anchors={};home={};route=""
	if path=="" or not is_instance_valid(cam) or not v.is_finite() or v.x<450. or v.y<270. or seats.is_empty():return false
	var db=Track.new();if not db.open(path).ok:return false
	# Route 1 is a local selection; no evidence of the original branch criterion.
	var t=db.lookup("EnterBattle",1)
	if not t.ok or t.frames.size()<3 or t.ms<300 or t.ms>4000:return false
	var final:Dictionary=t.frames.back();var meters:float=final.eye.distance_to(final.focus)
	if meters<10. or not is_finite(meters):return false
	viewport=v;endpoint=cam.transform;lens=cam.fov
	if cam.keep_aspect!=Camera3D.KEEP_HEIGHT:return false
	var end_distance=endpoint.origin.distance_to(focus)
	if end_distance<10. or not is_finite(end_distance):return false
	distance_scale=end_distance/meters;raw_end=raw_pose(final);align=endpoint.basis*raw_end.basis.inverse()
	# This route has a constant lens; do not discard a different/lens-animated route.
	for x in t.frames:
		if absf(x.lens-final.lens)>.01:return false
	frames=t.frames
	var half=tan(deg_to_rad(lens*.5))
	for id in seats:
		var s:Dictionary=seats[id];var foot:Vector2=s.foot
		# The local scene has a flat ground plane. Reverse-project the existing pixels,
		# not a proposed mapping between the source formation slots and our six units.
		var line=endpoint.basis*Vector3((foot.x-v.x*.5)*2.*half/v.y,(v.y*.5-foot.y)*2.*half/v.y,-1.)
		if line.y>=-.015:return false
		var point=endpoint.origin-line*endpoint.origin.y/line.y
		var projected=_project(endpoint,point)
		if not point.is_finite() or not projected.is_finite() or projected.z<10.:return false
		anchors[id]=point;home[id]={"depth":projected.z,"height":s.height}
	end_ms=float(t.ms);start_ms=maxf(0.,end_ms-MAX_TAIL_MS)
	for j in 17:
		if not visible_pose(pose(lerpf(start_ms,end_ms,float(j)/16.))):return false
	for x in frames:
		if x.ms>=start_ms and not visible_pose(pose(float(x.ms))):return false
	route=t.path;elapsed=0.;active=true
	return true

func step(dt:float)->Dictionary:
	elapsed=clampf(elapsed+maxf(dt,0.)*1000.,0.,end_ms-start_ms)
	if elapsed>=end_ms-start_ms:active=false
	return pose(start_ms+elapsed)
