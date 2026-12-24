extends Node
## Only in memory. Shared across atlas navigation, never a global source/price cache.
## All Godot UI and completion signals stay on the main thread.
const Service=preload("res://game/codex_egg_routes.gd")
signal finished(ok, service)
var job:Thread
var service
var signature=[]
var starts=0
func request(root:String,index:String,stamp:String)->int:
	var wanted=[root,index,stamp]
	if job!=null:return OK if signature==wanted else ERR_BUSY
	signature=wanted;service=Service.new();job=Thread.new()
	var err=job.start(service.build.bind(root,index))
	if err!=OK:job=null;service=null;signature=[];return err
	starts+=1;set_process(true);return OK
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS;set_process(false)
func _process(_delta):
	if job==null or job.is_alive():return
	var ok=job.wait_to_finish();var found=service
	service=null;job=null;signature=[];set_process(false)
	finished.emit(bool(ok),found)
func _exit_tree():
	# Joined only when the entire application closes, never on leaving the atlas.
	if job!=null and job.is_started():job.wait_to_finish()
	job=null
