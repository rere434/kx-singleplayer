extends RefCounted
## Combat results belong to the simulator. Never substitute motions from a different monster.
const DB=preload("res://runtime/content_db.gd")
const CounterCues=preload("res://fx/native_counter_presentation.gd")
const NAMES={"6101374":"化骨伤筋","6101342":"力斩千钧"}
const MODELS={"6101374":"monster_101","6101342":"monster_443"}
const A=["bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","uFlyIndex","bHasHit","uHitAction","uHitCount","uHitInterval","bHasBack","uBackAction","uTimeDelayBeforeStart","uNextDelay"]
const E={"strIntoneEffect":["intone","caster"],"strIntoneScreenEffect":["intone","screen"],"strAtkEffect":["attack","caster"],"strAtkScreenEffect":["attack","screen"],"strGroundEffect":["hit","ground"],"strGScreenEffect":["hit","screen"],"strDirEffect":["hit","target"],"strHitEffect":["hit","target"],"strHitScreenEffect":["hit","screen"],"strBackEffect":["back","caster"],"strBackScreenEffect":["back","screen"]}
const S={"strIntoneSound":"intone","strAtkSound":"attack","strHitSound":"hit","strBackSound":"back"}
static func rank(cast:Dictionary)->int:
	var n=cast.get("rank",1)
	return int(n) if typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and float(n)==floor(float(n)) and n>=1 and n<=99 else -1
static func routes_from_source(root:String,requested:Dictionary=NAMES)->Dictionary:
	var db=DB.new();db.root_path=root
	var path:String=db._safe_file(["ini","sdb_tsv","MagicType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>16777216:return {}
	var head=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var col={};var rows={};var seen={}
	for field in ["idType","uLevel"]+A+E.keys()+S.keys():
		if head.count(field)!=1:return {}
		col[field]=head.find(field)
	var token=RegEx.new();token.compile("^[A-Za-z0-9_-]{1,96}$")
	var wav=RegEx.new();wav.compile("^sound/[a-z0-9_-]{1,96}\\.(wav|ogg)$")
	while f.get_position()<f.get_length():
		var raw=f.get_line()
		if raw.length()>32768:return {}
		var id=raw.get_slice("\t",col.idType)
		if not requested.has(id):continue
		var r=raw.split("\t");var rank_text=raw.get_slice("\t",col.uLevel)
		if not rank_text.is_valid_int() or rank_text!=str(int(rank_text)) or int(rank_text)<1 or int(rank_text)>99:continue
		var key=id+":"+rank_text
		if seen.has(key):rows.erase(key);continue
		seen[key]=true
		if r.size()!=head.size():continue
		var acts={};var groups=[];var sounds={};var good=true
		for field in A:
			var value=r[col[field]]
			if not value.is_valid_int() or int(value)<0 or int(value)>60000:good=false;break
			acts[field]=value
		for field in E:
			var value=r[col[field]]
			if value in ["","0","NULL"]:continue
			if token.search(value)==null:good=false;break
			groups.append({"field":field,"phase":E[field][0],"anchor":E[field][1],"name":value.to_lower()})
		for field in S:
			var value=r[col[field]].replace("\\","/").to_lower()
			if value in ["","0","null"]:continue
			if wav.search(value)==null:good=false;break
			sounds[S[field]]=value
		if good:rows[key]={"actions":acts,"sounds":sounds,"groups":groups}
	return rows
static func install(fx,source:String,extra:Dictionary={})->void:
	var requested=NAMES.duplicate();requested.merge(extra)
	# Cached art is allowed; source timing and links must be for this exact rank and root.
	for key in fx.routes.keys():
		if requested.has(str(key).get_slice(":",0)):fx.routes.erase(key)
	fx.routes.merge(routes_from_source(source,requested))
static func present(a,events:Array,start:int)->void:
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var target=str(c.get("target",""));var level=rank(c)
	if not a.actors.has(who) or not a.actors.has(target):return
	var fx=a.sk_fx;var r:Dictionary=fx.describe(id,level);var act:Dictionary=r.get("actions",{})
	if id=="6101342" and (level in range(2,10) or c.get("art_scope")=="owned_ascension_monkey") and not preload("res://fx/monkey_ranked_presentation.gd").verified(a.source_state,a.actor_sources,events,start,r):
		a.toast="力斩千钧 · 本阶/真实个体收据未核，不播放";a.title_time=1.5;return
	var note:Array=[];var delays=0.;var last_code=-1;var last_t=-1.;var timed=[]
	a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
	var serial=int(a.flags[who].last_order);var owner_ok=a.actor_sources.get(who,"")==MODELS[id]
	if not r.is_empty() and owner_ok:
		delays=float(int(act.uTimeDelayBeforeStart))*.001
		for phase in [["bHasIntone","uIntoneAction","uIntoneDelay"],["bHasAtk","uAtkAction","uAtkDelay"]]:
			if int(act[phase[0]])==0:continue
			var code=int(act[phase[1]])
			if code>0 and (code!=last_code or delays!=last_t):timed.append({"at":delays,"code":code});last_code=code;last_t=delays
			delays+=.001*float(int(act[phase[2]]))
		for absent in a._secondary_motion(who,timed,serial):note.append("缺自身动作%d"%absent)
	elif not owner_ok:note.append("施法者外形不符")
	var contacts=[];var destinations={};var mid=Vector2.ZERO
	for i in range(start+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("skill")!=id or e.get("actor")!=who or (e.has("rank") and rank(e)!=level):continue
		var dst=str(e.get("target",""));var k=str(e.get("kind",""));var amount=int(e.get("amount",0))
		if not a.actors.has(dst):continue
		var label=""
		if id=="6101374" and k=="debuff" and e.get("stat")=="incoming_damage" and amount>0 and int(e.get("percent",0))>0:label="易伤 +%d%% · %d回合"%[int(e.percent),amount]
		elif id=="6101342" and k=="damage" and amount>0:label="−%d"%amount
		elif id=="6101342" and k=="stun" and amount>0:label="眩晕 · %d回合"%amount
		elif k=="resist":
			label=CounterCues.resistance_label(a.source_state,a.actor_sources,e)
			if label.is_empty() and id=="6101342":label="抵抗"
			if label.is_empty():continue
		else:continue
		if k in ["debuff","damage"]:
			if destinations.has(dst):continue
			destinations[dst]=true;contacts.append({"id":dst,"pos":a._chest(dst)});mid+=a._foot(dst)
		var impact_code=int(act.get("uHitAction",0)) if owner_ok and k=="damage" and int(act.get("bHasHit",0)) else 0
		if impact_code>0 and (not a.loaded.get(dst,false) or not a.actors[dst].has_source_action(impact_code)):
			note.append("目标缺受击动作%d"%impact_code);impact_code=0
		var secondary=k in ["stun","resist"];var delay=delays+(.12 if secondary else 0.)
		a._after(maxf(delay,.01),func():
			if impact_code>0 and not a.flags[dst].has("ko"):a._source_cast(dst,impact_code)
			a._pop(dst,label,Color("#ffde59") if k=="damage" else Color("#ded0ff"),13. if secondary else 0.),[who,dst])
	if owner_ok and not r.is_empty():
		var pulses=[]
		for ignored in clampi(int(act.uHitCount),0,32):pulses.append({"contacts":contacts,"ground":mid/maxi(1,contacts.size())})
		fx.play_skill(int(id),a._chest(who),a._chest(target),level,pulses)
	var n=fx.material_notice(id,level)
	if not n.is_empty():note.append(n)
	if not fx.missing_audio_refs(id,level).is_empty():note.append("缺原音")
	a.toast=NAMES[id]+(" · "+" / ".join(note) if not note.is_empty() else "");a.title_time=1.5
