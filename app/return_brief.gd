extends RefCounted
## Read-only host summary, not a reconstruction of a historical launcher.
const Role=preload("res://game/role_creation.gd")
const MAP_NAMES={"bamboo":"竹林","southgate":"南门","hou-pk01":"演武场","5topure05-01":"洞窟"}
const NAMES={1:"蜀山",2:"蓬莱",3:"修罗",4:"禅宗",5:"望月",6:"罗刹"}
static func school(p:Dictionary)->Dictionary:
	if not p.has("created_role"):return {"id":0,"label":"蓬莱法术","path":"res://app/school_training_page.gd","kind":"旁听"}
	var r:Dictionary=Role.get_role(p)
	if r.is_empty():return {"id":-1,"label":"人物身份记录待检查","path":"","kind":"未知"}
	var i=int(r.school_id);var path="res://app/school_training_page.gd" if i==2 else ("res://app/martial_training_page.gd" if i in [1,3,4,5,6] else "")
	var n=str(NAMES.get(i,"未知"))
	return {"id":i,"label":n+"法术","path":path,"kind":n}
static func summary(p:Dictionary,w:Dictionary,scan:Dictionary)->Dictionary:
	var role:Dictionary=Role.get_role(p);var school_=school(p)
	var nm=str(role.get("name","旧示范队")) if school_.id>=0 else "身份数据不完整"
	var hero=nm+" · "+str(school_.kind) if school_.id>0 else nm
	var id=str(w.get("map",w.get("id",""))).to_lower()
	var anchored=w.has("cell")
	var title=str(MAP_NAMES.get(id,id)) if id!="" else "首次入场"
	var cell=w.get("cell");var at=""
	if cell is Array and cell.size()==2:at=" (%s,%s)"%[str(int(cell[0])) if (cell[0] is int or cell[0] is float) else "?",str(int(cell[1])) if (cell[1] is int or cell[1] is float) else "?"]
	var msg="";var ok=true
	if p.has("created_role") and role.is_empty():ok=false;msg="人物身份损坏，先检查存档并保留备份；不会当成示范档。"
	elif not scan.get("ok",false):ok=false;msg="请选择或等待扫描本机已展开的资源目录。"
	elif anchored:
		var rel="map/map/"+id+".dmap"
		if not id.is_valid_filename() or id.contains("/") or id.contains("\\") or id.contains(":"):ok=false;msg="存档地图标识无效，没有改档。"
		elif scan.get("collisions",{}).has(rel):ok=false;msg="存档地图文件有大小写冲突："+rel+"；请使用不含重名的资源目录。"
		elif not scan.get("paths",{}).has(rel):ok=false;msg="本机目录缺存档地图 "+rel+"；请切回包含它的目录，未换图或改档。"
	if msg.is_empty():
		if int(p.get("wins",0))==0:msg="先在探索中进入普通斗法；无奖演武不会发银两或经验。"
		elif school_.path!="" and not p.has("penglai_lessons") and not p.has("martial_lessons"):msg="已打赢普通战。回到地图点「本门修习」可直达「"+school_.label+"」，查看等级和学费。" if school_.id>0 else "已打赢普通战。打开「幻兽与装备 → 装备与战利品 → 蓬莱法术」查看旁听条件。"
		else:msg="可继续探索、捕兽或打开任务簿；记录的任务仍以其详情页为准。"
	return {"hero":hero,"map":title,"position":at,"can_resume":ok,"hint":msg}
