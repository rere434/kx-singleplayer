extends RefCounted
const HeroLimit=preload("res://game/hero_growth_limit.gd")
const XPProgress=preload("res://game/experience_progression.gd")
## The root/record/receipt are checked separately. Default growth economy is local;
## only activation, form choice, XP split, and the battle switch come from the guide/source.
const Development=preload("res://game/yuanying_growth.gd")
const KEY="local_yuanying"
const SCHEMA="kx.yuanying/1"
const FACE="yuanying_face_92"
const Role=preload("res://game/role_creation.gd")
const DEFAULT="res://rules/yuanying.json"
const OVERRIDE="user://yuanying.local.json"
const RANGE={"unlock_level":[1,70],"initial_level":[1,130],"level_xp":[1,1000000],"hp":[1,100000],"mp":[1,100000],"atk":[1,100000],"def":[0,100000],"spd":[1,100000],"hp_growth":[0,1000],"mp_growth":[0,1000],"atk_growth":[0,1000],"def_growth":[0,1000],"spd_growth":[0,1000]}
static func bad(s:String)->Dictionary:return {"ok":false,"message":s}
static func policy()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT))
	if not p is Dictionary or p.get("schema")!=SCHEMA or p.size()!=RANGE.size()+2:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k!="enabled" and not RANGE.has(k):return {}
		p.merge(q,true)
	if not p.get("enabled") is bool:return {}
	for k in RANGE:
		if not Role._exact_int(p.get(k),RANGE[k][0],RANGE[k][1]):return {}
	return p
static func read(root_path:String,relative:String,limit:int=1024*1024)->PackedByteArray:
	if not root_path.is_absolute_path():return PackedByteArray()
	var safe=preload("res://runtime/local_path.gd").file(root_path,relative)
	if safe.is_empty():return PackedByteArray()
	var f=FileAccess.open(safe,FileAccess.READ)
	if f==null or f.get_length()>limit:return PackedByteArray()
	return f.get_buffer(f.get_length())
static func texture(root_path:String,relative:String,crop:bool=false)->Texture2D:
	var b=read(root_path,relative,4*1024*1024);var im=Image.new()
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>1024 or b.decode_u32(16)>1024:return null
	if im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK):return null
	if crop:
		var r=im.get_used_rect()
		if r.size.x<=0 or r.size.y<=0:return null
		im=im.get_region(r)
	return ImageTexture.create_from_image(im)
static func source_ok(root_path:String)->bool:
	if read(root_path,"version.dat").get_string_from_ascii().strip_edges()!="5670":return false
	var form=read(root_path,"ini/GodLevelType.dat").get_string_from_ascii()
	var hit=0;var cap=0
	for l in form.split("\n"):
		var a=l.strip_edges().split("\t")
		if a.size()>=7 and a[0]=="3" and a[2]=="70" and a[3]=="0" and a[4]=="1":hit+=1
		if a.size()>=7 and a[0]=="6" and a[2]=="130" and a[3]=="130" and a[6]=="1":cap+=1
	var faces=read(root_path,"ani/PlayerFace.Ani").get_string_from_ascii().to_lower().replace("\r","")
	return hit==1 and cap==1 and faces.count("[face92]\nframeamount=2\nframe0=data/playerface/92.dds\n")==1 and texture(root_path,"data/playerface/92.dds")!=null
static func owner(p:Dictionary)->Dictionary:
	var r=Role.get_role(p)
	return {} if r.is_empty() else {"name":r.name,"leader":int(r.leader),"school":int(r.school_id)}
static func owner_matches(a,b)->bool:
	return a is Dictionary and b is Dictionary and a.size()==3 and b.size()==3 and a.get("name")==b.get("name") and Role._exact_int(a.get("leader"),int(b.leader),int(b.leader)) and Role._exact_int(a.get("school"),int(b.school),int(b.school))
static func level_cap(p:Dictionary,source:String="")->int:
	return load("res://game/ascension_authority.gd").training_cap(p,source)
static func status(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"exists":false,"ok":true}
	var r=p[KEY]
	if not r is Dictionary or r.size()!=(7 if r.has(Development.KEY) else 6) or r.get("schema")!=SCHEMA or not owner_matches(r.get("owner"),owner(p)) or owner(p).is_empty() or r.get("look")!=FACE or not Role._exact_int(r.get("level"),1,level_cap(p)) or not Role._exact_int(r.get("xp"),0,1000000) or not Role._exact_int(r.get("basis"),1,1000000):return bad("元婴记录无法核验；不删除、不覆盖。")
	if int(r.xp)>=int(r.basis):return bad("元婴经验余额与等级记录不符；不覆盖。")
	var normalized=r.duplicate(true)
	normalized.owner=owner(p)
	for k in ["level","xp","basis"]:normalized[k]=int(r[k])
	var development=Development.validate(normalized)
	if not development.ok:return development
	if development.present:normalized[Development.KEY]=development.data
	return {"exists":true,"ok":true,"data":normalized}
static func quote(p:Dictionary,source:String)->Dictionary:
	var cfg=policy();var existing=status(p)
	if not existing.ok:return existing
	if existing.exists:return bad("已凝结元婴，不重复建立。")
	if cfg.is_empty() or not cfg.enabled:return bad("本机元婴规则关闭或无效。")
	if owner(p).is_empty() or not Role._exact_int(p.get("level"),1,1000000) or int(p.level)<int(cfg.unlock_level):return bad("需要正式人物达到%d级。"%int(cfg.unlock_level))
	if not source_ok(source):return bad("未找到已核元婴表与本体原头像；不借模型。")
	var item={"schema":SCHEMA,"owner":owner(p),"look":FACE,"level":int(cfg.initial_level),"xp":0,"basis":int(cfg.level_xp)}
	var d=Development.fresh(int(item.level),Development.settings())
	if not d.is_empty():item[Development.KEY]=d
	return {"ok":true,"record":item,"level":int(p.level),"policy":cfg,"message":"凝结独立元婴（原头像92，3D体型未核实）。等级%d，初始经验0。"%int(cfg.initial_level)}
static func commit(p:Dictionary,source:String,q:Dictionary,writer:Callable)->Dictionary:
	var now=quote(p,source)
	if not now.ok or q!=now or not writer.is_valid():return bad("凝结条件变化，请重新检查。")
	var c=p.duplicate(true);c[KEY]=q.record.duplicate(true)
	var saved=writer.call(c.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return bad("保存失败，未建立元婴。")
	p.clear();p.merge(c,true)
	return {"ok":true,"message":"已凝结独立元婴。"}
static func combat_record(p:Dictionary,source:String)->Dictionary:
	var st=status(p);var cfg=policy()
	if not st.ok or not st.get("exists",false) or cfg.is_empty() or not cfg.enabled or not Role._exact_int(p.get("level"),1,1000000) or not source_ok(source) or int(st.data.level)>level_cap(p,source):return {}
	var gear={}
	if not st.data.get(Development.KEY,{}).get("slots",{}).is_empty():gear=Development.source_facts(source)
	return {"record":st.data,"cfg":cfg,"hero_level":int(p.level),"gear":gear}
static func stats(r:Dictionary,cfg:Dictionary,facts:Dictionary={})->Dictionary:
	var s={};var lv=int(r.level)-1
	for k in ["hp","mp","atk","def","spd"]:s[k]=int(cfg[k])+int(cfg[k+"_growth"])*lv
	return Development.stats(s,r,facts)
static func hero_body(hero:Dictionary,auth:Dictionary)->Dictionary:
	var new=hero.duplicate(true);var st=stats(auth.record,auth.cfg,auth.get("gear",{}))
	new.name="元婴（原头像）";new.source_appearance=FACE;new.source_type="yuan"
	new.right_hand="";new.auto_template="hero1"
	# Immortal body and origin of god power are independent; no transfer.
	new.erase("local_hidden_guard_break");new.erase("god_rank");new.erase("max_god_power");new.erase("god_power");new.skills.erase("600006");new.skills.erase("200115");new.skills.erase("400040");new.skills.erase("500055");new.skills.erase("400041");new.skills.erase("500056");new.skills.erase("600004")
	for id in ["300101","300102","300103","200113","200114","100705","100706","100740","100741","100022","100023","100024","100025","100027"]:new.skills.erase(id)
	if new.erase("formation_state"):
		new.erase("formation_speed_pct");new.erase("formation_speed_rounding");new.erase("formation_rate");new.formation=0
	if hero.get("shura_gp_locked_body",false):new.skills.erase("300000")
	# Main-body socket reductions and recorded source power are equipment-specific.
	new.erase("socket_reduce_pct");new.erase("socket_recorded_power");new.erase("socket_weapon_damage");new.erase("socket_experience_proof")
	for k in st:new[k]=st[k]
	new.max_hp=st.hp;new.max_mp=st.mp
	# The new body was rebuilt using its own permanent attributes. Do
	# not subtract any inherited temporary contribution from these maxima.
	new.erase("school_vital_delta")
	preload("res://game/school_combat_dual_attributes.gd").new_body(new)
	preload("res://game/school_accuracy.gd").new_body(new)
	var states=new.get("school_support_status",{})
	if states is Dictionary:
		for key in ["200000","200001","300000","300001","200115","300103","400041"]:states.erase(key)
		if states.is_empty():new.erase("school_support_status")
	return new
# Selected-at-settlement share is local. Only Yuan cap follows the next
# 5670 GodLevelType promotion requirement; independent hero cap is configured.
# With both created, same-level uses 100/10 (StrRes 161330/332).
static func split(p:Dictionary,snap:Dictionary,amount:int,source:String="")->Dictionary:
	var hero_cap=HeroLimit.limit()
	if hero_cap<1 or not Role._exact_int(p.get("level"),1,1000000) or not Role._exact_int(amount,0,XPProgress.MAX):return bad("人物经验或独立等级上限规则无效。")
	if not snap.has("yuanying"):return {"ok":true,"hero":amount,"yuan":0,"bound":false}
	var r=snap.yuanying;var st=status(p)
	if not r is Dictionary or r.size()!=5 or not st.ok or not st.get("exists",false) or r.get("record")!=st.data or r.get("hero_level")!=int(p.get("level",0)) or r.get("battle_id")!=snap.get("battle_id") or r.get("active") not in ["hero","yuan"]:return bad("元婴参战及经验快照不符，未领取。")
	# Breeder's local mode gets exclusive owner experience, not simultaneous Yuan split.
	if r.get("exclusive_breeder")!=false:return bad("保育员与元婴分流互斥。")
	var cap=level_cap(p,source);var h=int(p.level);var y=int(st.data.level);var hv=0;var yv=0
	if y>cap:return bad("当前原仙阶与元婴成长资格不能同源验证；不领取。")
	if h>=hero_cap and y>=cap:pass
	elif h>=hero_cap:yv=amount
	elif y>=cap:hv=amount
	else:
		var higher=h>y if r.active=="hero" else y>h
		var main=int(amount*8/10) if higher else amount
		var sub=int(amount*3/10) if higher else int(amount/10)
		hv=main if r.active=="hero" else sub;yv=sub if r.active=="hero" else main
	return {"ok":true,"hero":int(hv),"yuan":int(yv),"bound":true}
static func apply(p:Dictionary,r:Dictionary,hero_step:int,source:String="")->bool:
	if not r.get("bound") is bool or not Role._exact_int(r.get("hero"),0,XPProgress.MAX) or not Role._exact_int(r.get("yuan"),0,XPProgress.MAX):return false
	# Preflight both destinations before writing either. The same checked
	# arithmetic serves flat and source-linked heroes; zero-owner rewards
	# must leave old character levels/XP intact.
	var normalized=XPProgress.hero_preview(p,int(r.hero),hero_step)
	if not normalized.ok:return false
	if not r.bound:
		if r.yuan!=0:return false
		p.level=normalized.level;p.xp=normalized.xp;return true
	var cap=level_cap(p,source);var prior=status(p)
	if not prior.ok or not prior.get("exists",false) or prior.data.level>cap:return false
	var rec=prior.data.duplicate(true)
	# Existing M30 records don't contain proof of their original creation level.
	# Start their allocation ledger at current level on the next actual grant.
	if not rec.has(Development.KEY):
		var d=Development.fresh(int(rec.level),Development.settings())
		if not d.is_empty():rec[Development.KEY]=d
	rec.xp+=int(r.yuan)
	while rec.xp>=rec.basis and int(rec.level)<cap:rec.xp-=rec.basis;rec.level+=1
	if rec.level>=cap:rec.xp=mini(rec.xp,int(rec.basis)-1)
	p.level=normalized.level;p.xp=normalized.xp;p[KEY]=rec
	return true

static func development_request(p:Dictionary,source:String,kind:String,request:Dictionary)->Dictionary:
	var st=status(p);var cfg=policy()
	if not st.ok or not st.get("exists",false) or cfg.is_empty() or not cfg.enabled or not source_ok(source):return bad("元婴或当前来源不可核验。")
	if kind=="points":return Development.allocate_preview(st.data,request)
	if kind=="gear":return Development.transfer_preview(p,st.data,str(request.get("slot","")),str(request.get("id","")),Development.source_facts(source))
	return bad("未知元婴养成操作。")
static func development_commit(p:Dictionary,source:String,q:Dictionary,writer:Callable)->Dictionary:
	var st=status(p);var cfg=policy()
	if not st.ok or not st.get("exists",false) or cfg.is_empty() or not cfg.enabled or not source_ok(source):return bad("元婴或当前来源不可核验。")
	return Development.transact(p,st.data,q,source,writer)
