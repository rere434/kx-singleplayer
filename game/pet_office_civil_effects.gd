extends RefCounted
## Only source-backed civilian officers. No gift or server-side claim.
## The actual species/GUI qualification and persisted UID checks are in pet_offices.gd.
const Shadow=preload("res://game/wangyue_office_assist.gd")
const PERCENT_ANCHORS={0:5,10:15,20:25,30:40,40:60,50:90,60:120,70:150}
const DEFINITIONS={
	"1":{"name":"易道军师","species":{"402100":"秘色狐","412000":"阿弟达斯"},"gui_hero":20,"gui_pet":10,"hero":20,"pet":20,"side":"Civil","anchors":{1:5,10:50,20:100,30:150,40:200,50:300,60:400,70:500}},
	"2":{"name":"长命军师","species":{"100200":"霸王鳄","100700":"魔灯"},"hero":25,"pet":20,"side":"Civil","anchors":PERCENT_ANCHORS},
	"3":{"name":"法泉军师","species":{"200110":"火云老道","311500":"法狮"},"hero":25,"pet":20,"side":"Civil","anchors":PERCENT_ANCHORS},
	"4":{"name":"破甲军师","species":{"201100":"金刚","300400":"小僵尸","412400":"灵异龙"},"hero":70,"pet":60,"side":"Civil","anchors":PERCENT_ANCHORS},
	"5":{"name":"铁甲军师","species":{"201700":"金角","401600":"蒙玛","413500":"蒙玛公主"},"hero":70,"pet":60,"side":"Civil","anchors":PERCENT_ANCHORS},
	"6":{"name":"初战军师","species":{"211200":"小天使","300510":"小骷髅"},"hero":35,"pet":30,"side":"Civil","anchors":{2:1,6:2,10:3}},
	"7":{"name":"益战军师","species":{"401800":"酋长","111300":"伏水麒麟"},"hero":70,"pet":65,"side":"Civil","anchors":{5:1,10:2,15:3,20:4,25:5,30:6}},
	"8":{"name":"高战军师","species":{"101300":"小龙女","211300":"孙悟空"},"hero":100,"pet":95,"side":"Civil","anchors":{10:1,20:2,30:3,40:4,50:5,60:6,70:7,75:8,80:9,85:10,90:11}},
	"9":{"name":"总军师","species":{"211700":"诸葛亮"},"hero":0,"pet":0,"side":"Civil","anchors":{1:100,10:300,20:600,30:1000,40:1400}},
	"10":{"name":"疾风军师","species":{"413600":"飞飞","212700":"蝴蝶小仙"},"gui_hero":20,"gui_pet":25,"hero":25,"pet":25,"side":"Civil","anchors":PERCENT_ANCHORS},
	"111":{"name":"护阵将军","species":{"402700":"雪猿"},"hero":30,"pet":25,"school":1,"side":"Arm","anchors":{0:0,1:0,10:0,20:1,40:2,60:3,70:4}},
	"112":{"name":"回春将军","species":{"402600":"仙人球"},"hero":30,"pet":25,"school":2,"side":"Arm","anchors":{0:2,1:5,10:50,20:150,40:500,60:1050,70:1400}},
	"114":{"name":"斗战将军","species":{"402500":"罗汉熊"},"hero":30,"pet":25,"school":4,"side":"Arm","anchors":PERCENT_ANCHORS},
	"115":{"name":"御战将军","species":{"201600":"飞天"},"hero":30,"pet":25,"school":5,"side":"Arm","anchors":{0:50,10:100,20:130,30:160,40:180,50:200,60:220,70:240}},
	"116":{"name":"督战将军","species":{"312000":"忍者猫"},"hero":30,"pet":25,"school":6,"side":"Arm","anchors":{1:0,10:1,20:2,40:4,50:5,60:5,80:5,90:5}},
	"100":{"name":"捕兽将军","species":{"402900":"椰子熊","403100":"蝴蝶宠"},"hero":15,"pet":10,"side":"Arm","anchors":{0:1,1:1,10:1,20:1,70:1}},
	"102":{"name":"辟邪将军","species":{"101000":"鲶鱼卫","201800":"灯神蓝波"},"hero":30,"pet":25,"side":"Arm","anchors":{0:9,10:9,20:9,40:9,70:9}},
	"101":{"name":"善道将军","species":{"200300":"蛇女","200800":"贪官"},"hero":30,"pet":25,"side":"Arm","anchors":{0:0,1:5,10:50,20:100,50:250,60:350,70:450}},
	"105":{"name":"百草将军","species":{"403000":"小啵猴"},"hero":30,"pet":25,"side":"Arm","anchors":{1:1,10:2,20:3,40:5,60:7,80:9}},
	"131":{"name":"炼丹军师","species":{"202040":"丹童子"},"hero":30,"pet":25,"side":"Arm","anchors":{0:1,10:2,20:3,40:5,60:7,80:9,90:10}},
	"130":{"name":"厨王军师","species":{"200600":"炒王"},"hero":30,"pet":25,"side":"Arm","anchors":{10:100,15:150,20:200,25:300,50:800,90:2000,105:3500}},
	"113":{"name":"收魂将军","species":{"301800":"见习死神"},"hero":30,"pet":25,"school":3,"side":"Arm","anchors":{0:0,1:20,10:200,20:400,30:600,40:800,50:1000,60:1300,70:1600}}
}
const POWER_GUIDE={"6":{1:1,6:2,10:3},"7":{5:1,10:2,15:3,20:4,25:5,30:6},"8":{10:1,20:2,30:3,40:4,50:5,60:6,70:7,75:8,80:9,85:10,90:11,95:12,100:13}}
static func chef_typeinfo_ok(text:String)->bool:
	var group="";var values={}
	for line in text.split("
"):
		var q=line.strip_edges()
		if q.begins_with("[") and q.ends_with("]"):group=q;continue
		if group!="[130]" or not q.contains("="):continue
		var a=q.split("=",true,1)
		if values.has(a[0]):return false
		values[a[0]]=a[1]
	return values.get("Name")=="厨王军师" and values.get("ConditionIntro")=="任职条件：炒王(身上)" and values.get("ConditionNotFit")=="任命条件:人物等级达到30级" and values.get("EffectStrAmount")=="3" and str(values.get("EffectStr1","")).contains("每次烹饪成功获得厨师与菜肴经验增加") and str(values.get("EffectStr2","")).contains("延长菜肴保质期%d分钟") and str(values.get("EffectStr3","")).contains("增加做菜分数%d分") and str(values.get("Line4","")).contains("10★后开始有效果") and str(values.get("Line8","")).contains("烹饪效果10%，菜保质期增加1分钟") and str(values.get("Line9","")).contains("烹饪效果15%，菜保质期增加1.5分钟") and str(values.get("Line10","")).contains("烹饪效果20%，菜保质期增加2分钟") and str(values.get("Line11","")).contains("烹饪效果30%，菜保质期增加2.5分钟")
static func array_typeinfo_ok(text:String)->bool:
	var group="";var values={}
	for line in text.split("\n"):
		var q=line.strip_edges()
		if q.begins_with("[") and q.ends_with("]"):group=q;continue
		if group!="[111]" or not q.contains("="):continue
		var a=q.split("=",true,1)
		if values.has(a[0]):return false
		values[a[0]]=a[1]
	return values.get("Name")=="护阵将军" and values.get("ConditionIntro")=="任职条件：雪猿(身上)" and values.get("ConditionNotFit")=="任命条件:人物等级达到30级" and values.get("EffectStrAmount")=="2" and values.get("EffectStr1")=="破阵技抵抗率+%.1f%%" and str(values.get("EffectStr2","")).contains("完全抵抗%d级破阵技") and str(values.get("Line9","")).contains("20★ 破阵技能抵抗率+10% 完全抵抗1级破阵技") and str(values.get("Line14","")).contains("70★ 破阵技能抵抗率+35% 完全抵抗1~4级破阵技")
static func admitted_rank_table(id:String,ranks:Dictionary)->bool:
	if not DEFINITIONS.has(id):return false
	for n in DEFINITIONS[id].anchors:
		if ranks.get(n,[]).is_empty() or int(ranks[n][0])!=int(DEFINITIONS[id].anchors[n]):return false
	if id=="111":
		if ranks.size()!=101:return false
		for n in range(101):
			if not ranks.has(n) or ranks[n].size()!=2:return false
			# All 101 exact reviewed row values, not interpolation for missing rows.
			var grade=0 if n<20 else 1 if n<40 else 2 if n<60 else 3 if n<70 else 4 if n<80 else 5 if n<90 else 6 if n<100 else 7
			var resistance=2 if n==0 else n*5 if n<=70 else 350+(n-70)*10
			if ranks[n]!=[grade,resistance]:return false
		if ranks[0]!=[0,2] or ranks[1]!=[0,5] or ranks[12]!=[0,60] or ranks[15]!=[0,75] or ranks[18]!=[0,90] or ranks[20]!=[1,100] or ranks[40]!=[2,200] or ranks[70]!=[4,350] or ranks[100]!=[7,650]:return false
	elif id=="112":
		for n in ranks:
			if ranks[n].size()!=3:return false
		if ranks[20]!=[150,100,100] or ranks[70]!=[1400,1100,350]:return false
	elif id=="130":
		if ranks.size()!=32:return false
		for n in range(10,91,5):
			if not ranks.has(n):return false
		for n in range(91,106):
			if not ranks.has(n):return false
		for n in ranks:
			if ranks[n].size()!=3 or not (int(n)>=10 and int(n)<=105) or int(ranks[n][1])!=int(n) or int(ranks[n][2])!=0:return false
		if ranks[10]!=[100,10,0] or ranks[25]!=[300,25,0] or ranks[90]!=[2000,90,0]:return false
	elif id=="100":
		for n in ranks:
			if ranks[n].size()!=8:return false
		if ranks[1][1]!=20 or ranks[10][1]!=110 or ranks[70][1]!=500:return false
	elif id=="113":
		for n in ranks:
			if ranks[n].size()!=2:return false
		if ranks[0]!=[0,300] or ranks[1]!=[20,360] or ranks[10]!=[200,900] or ranks[20]!=[400,1800] or ranks[70]!=[1600,28800]:return false
	elif id in ["101","105","131"]:
		for n in ranks:
			if ranks[n].size()!=1:return false
	elif id=="102":
		for n in ranks:
			if ranks[n].size()!=4:return false
		if ranks[0]!=[9,30,9,50] or ranks[20]!=[9,70,9,90] or ranks[70]!=[9,300,9,400]:return false
	elif id=="115":
		return Shadow.table_valid(ranks)
	elif id=="116":
		for n in ranks:
			if ranks[n].size()!=2:return false
		if ranks[20]!=[2,4] or ranks[90]!=[5,25]:return false
	elif id=="9":
		# Independent named TypeInfo help lines identify all five raw columns.
		for n in ranks:
			if ranks[n].size()!=5:return false
		if ranks[10]!=[300,20,0,0,0] or ranks[40]!=[1400,140,500,250,50]:return false
	return true
static func lower_rank(ranks:Dictionary,n:int)->int:
	var best=-1
	for k in ranks:
		if int(k)<=n:best=maxi(best,int(k))
	return best
static func rounded(n:float,mode:String)->int:
	return floori(n) if mode=="floor" else (ceili(n) if mode=="ceil" else roundi(n))
static func high_bonus(n:int,brackets:Array,mode:String)->int:
	if n<=70:return 0
	var result=0;var current=0
	for i in range(brackets.size()):
		var lo=int(brackets[i][0]);var cap=int(brackets[i+1][0]) if i+1<brackets.size() else n
		if n<=lo:continue
		current=int(brackets[i][1])
		result+=maxi(0,mini(n,cap)-lo)*current
	return (n-70)*current if mode=="current_band" else result
static func effect(id:String,r:Dictionary,ranks:Dictionary,settings:Dictionary)->Dictionary:
	if r.is_empty() or not DEFINITIONS.has(id) or ranks.is_empty():return {}
	var stars=int(r.stars)
	var out={"rank":-1,"stars":stars,"mana_bp":0,"mana_flat":0,"hp_bp":0,"hp_flat":0,"spd_bp":0,"spd_flat":0,"atk":0,"def":0,"xp_bp":0,"damage_out_bp":0,"damage_in_bp":0,"power":0,"heal_flat":0,"revive_flat":0,"opposite_bp":0,"capture_bp":0,"resist_pct":0,"raw_resist_bp":0,"ball_return_bp":0,"herb_quality":0,"alchemy_quality":0,"soul_bp":0,"soul_cap":0}
	var use_stars=stars
	if id in ["2","3","10"] or (id in ["1","4","5","114"] and not settings.percent_extended_source):use_stars=mini(stars,70)
	if id in ["111","112","102","101","115"] and not settings.general_extended_source:use_stars=mini(stars,70)
	if id=="105" and not settings.general_extended_source:use_stars=mini(stars,80)
	if id=="131":use_stars=mini(stars,90)
	if id=="113" and not settings.general_extended_source:use_stars=mini(stars,70)
	var best=lower_rank(ranks,use_stars)
	var vals=ranks.get(best,[])
	out.rank=best
	var first=0 if vals.is_empty() else int(vals[0])
	match id:
		"130":
			out.cook_bp=first*10;out.cook_fresh_seconds=0 if vals.is_empty() else vals[1]*6;out.cook_score=0 if vals.is_empty() else vals[2]
		"1":out.xp_bp=first*10
		"2":
			out.hp_bp=first*10;out.hp_flat=high_bonus(stars,[[70,50],[80,100],[90,200],[96,300]],settings.mana_high_mode)
		"3":
			out.mana_bp=first*10;out.mana_flat=high_bonus(stars,[[70,50],[80,65],[90,100]],settings.mana_high_mode)
		"4":out.damage_out_bp=first*10
		"5":out.damage_in_bp=mini(first*10,10000)
		"6","7","8":
			if settings.power_extended_source:out.power=first
			else:
				var guide=POWER_GUIDE[id];var k=lower_rank(guide,stars);out.rank=k;out.power=guide.get(k,0)
		"9":
			if vals.size()==5:out.hp_flat=vals[0];out.mana_flat=vals[1];out.atk=vals[2];out.def=vals[3];out.spd_flat=vals[4]
		"10":
			out.spd_bp=first*10;out.spd_flat=high_bonus(stars,[[70,10],[90,20]],settings.mana_high_mode)
		"111":
			if vals.size()==2:out.formation_break_immune_grade=vals[0];out.formation_break_resist_bp=int(vals[1])*10
		"112":
			if vals.size()==3:
				out.heal_flat=1050 if best>=70 and not settings.general_extended_source else vals[0];out.revive_flat=vals[1];out.xp_bp=vals[2]*10
		"114":out.damage_out_bp=first*10
		"115":out.merge(Shadow.effect(r,ranks,best),true)
		"116":
			if vals.size()==2:out.damage_out_bp=vals[0]*100;out.opposite_bp=vals[1]*100 if settings.opposite_mode=="closest_lane" else 0
		"100":
			# Official guide says one normal-pet auxiliary attempt only after a genuine failure, minimum 1 star.
			if stars>=1 and vals.size()==8:out.capture_bp=mini(10000,int(vals[1])*10) if settings.general_extended_source else mini(stars,70)*100
		"101":
			out.ball_return_bp=first*10
		"113":
			if vals.size()==2:out.soul_bp=first*10;out.soul_cap=vals[1]
		"131":
			out.alchemy_quality=clampi(first,1,10)
		"105":
			out.herb_quality=clampi(first if best>=1 else 1,1,10 if settings.general_extended_source else 9)
		"102":
			if vals.size()==4:
				out.raw_resist_bp=int(vals[3] if int(r.get("school",0))==4 else vals[1])*10
				out.resist_pct=clampi(rounded(float(out.raw_resist_bp)/100.,settings.resist_rounding),0,100)
	return out
static func describe(e:Dictionary)->String:
	if e.is_empty():return "未核加成"
	if e.has("assist_mode"):
		if not e.get("assist_config_valid",false):return "御战协攻配置无效，未加伤；协防及降防原机制未核"
		var label="暗影噬魂协攻伤害 +%.1f%%（%s）"%[float(e.get("assist_out_bp",0))/100.,"本机相对增幅" if e.assist_mode=="relative" else ("本机百分比点" if e.assist_mode=="additive" else "已关闭")]
		if int(e.stars)<20:label+=" · 20★起生效"
		return label+"；协防及降防原机制未核，未接入"
	if e.has("formation_break_resist_bp"):return "护阵资格 %d★；原破阵抵抗 %.1f%% / 完全抵抗%d阶（仅原表预览；破阵触发未接）"%[int(e.stars),float(e.formation_break_resist_bp)/100.,int(e.formation_break_immune_grade)]
	var s=[]
	if int(e.get("cook_bp",0))>0:s.append("做菜两类经验 +%.1f%%，保质 +%d秒（不虚算评分）"%[float(e.cook_bp)/100.,int(e.cook_fresh_seconds)])
	for a in [["hp_bp","生命"],["mana_bp","法力"],["spd_bp","敏捷"],["damage_out_bp","直伤"],["damage_in_bp","直伤减免"],["xp_bp","人物普通经验"],["opposite_bp","本机正面直伤"],["capture_bp","普通捕兽失败后的辅助概率"],["raw_resist_bp","原不良状态抵抗"],["ball_return_bp","本机普通经验球额外经验"]]:
		if e.get(a[0],0)>0:s.append("%s +%.1f%%"%[a[1],float(e[a[0]])/100.])
	for a in [["hp_flat","生命"],["mana_flat","法力"],["spd_flat","敏捷"],["atk","攻击"],["def","防御"],["power","本机战斗力"],["heal_flat","直接治疗"],["revive_flat","复活生命"]]:
		if e.get(a[0],0)>0:s.append("%s +%d"%[a[1],int(e[a[0]])])
	if e.get("herb_quality",0)>0:s.append("本机采药品质%d"%int(e.herb_quality))
	if e.get("alchemy_quality",0)>0:s.append("本机炼丹品质%d"%int(e.alchemy_quality))
	if e.get("soul_cap",0)>0:s.append("魂魄上限%d，实际魂魄额外 +%.1f%%；回魂术20星起的额外比例由独立本机规则配置"%[int(e.soul_cap),float(e.soul_bp)/100.])
	if e.get("raw_resist_bp",0)>0:s.append("本机联合抵抗%d%%"%int(e.resist_pct))
	return "、".join(s) if not s.is_empty() else "该星级尚无增益"
static func direct_damage(u:Dictionary,v:Dictionary,amount:int,units:Dictionary={})->int:
	if amount<=0 or u.get("side")==v.get("side"):return amount
	var attacker=u.get("local_pet_office",{});var defender=v.get("local_pet_office",{})
	var plus=int(attacker.get("damage_out_bp",0)) if owner(u) else 0
	var minus=int(defender.get("damage_in_bp",0)) if owner(v) else 0
	if owner(u) and int(attacker.get("opposite_bp",0))>0 and opposite(units,str(u.id))==str(v.id):plus+=int(attacker.opposite_bp)
	# No alteration for HP costs, periodic damage, ally damage, another real body or pet.
	# Only one application's original single total, prior to hit splitting and native guardian diversion.
	var n=amount
	if plus>0:n=rounded(float(n)*(1.+float(plus)/10000.),str(attacker.get("rounding","nearest")))
	if minus>0:n=maxi(0,rounded(float(n)*(1.-float(minus)/10000.),str(defender.get("rounding","nearest"))))
	return maxi(0,n)
static func owner(u:Dictionary)->bool:
	return u.get("id")=="hero1" and u.get("side")=="ally" and u.get("source_type")!="yuan"

# Current game uses a shared local isometric projection for real battle positions.
# Original opposite-seat server mapping is absent. Choose one closest lateral
# lane by the actual feet-derived 12x10 cells, then depth, then stable ID.
static func opposite(units:Dictionary,actor:String)->String:
	if not units.has(actor) or units[actor].hp<=0:return ""
	var grid=preload("res://game/trap_grid.gd")
	var cells=grid.occupied(units)
	if not cells.has(actor):return ""
	var start=cells[actor];var pick="";var best=Vector2i(100000,100000)
	for id in units:
		if not cells.has(id) or units[id].hp<=0 or units[id].side==units[actor].side:continue
		var q=cells[id];var score=Vector2i(absi((start.x-start.y)-(q.x-q.y)),grid.distance(start,q))
		if score.x<best.x or (score.x==best.x and (score.y<best.y or (score.y==best.y and (pick.is_empty() or str(id)<pick)))):
			best=score;pick=str(id)
	return pick
static func extra_heal(u:Dictionary,revive:bool=false,hot:bool=false)->int:
	if not owner(u):return 0
	var r=u.get("local_pet_office",{})
	if hot and not r.get("hot_heal_ticks",false):return 0
	return maxi(0,int(r.get("revive_flat" if revive else "heal_flat",0)))
static func heal_amount(u:Dictionary,v:Dictionary,base:int,cap:int=0,revive:bool=false)->int:
	var extra=extra_heal(u,revive)
	var val=base+extra
	if cap>0 and not u.get("local_pet_office",{}).get("heal_above_cap",true):val=mini(val,cap)
	if not revive:val=load("res://game/pet_batch_art_effects.gd").heal(v,val)
	return clampi(val,0,maxi(0,int(v.max_hp)-(0 if revive else int(v.hp))))
