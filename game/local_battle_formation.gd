extends RefCounted
## Bounded local formation, independent of unproven original BattleMap.ini actor mapping.
## Adding more verified presentation rows later does not require rewriting targeting, AI or rewards.
const MAX_ENEMIES=10
const LAW="res://rules/sparring_policy.json"
const OVER="user://sparring.local.json"
static func policy()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(LAW))
	if not v is Dictionary or v.get("schema")!="kx.local-sparring/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var add=JSON.parse_string(f.get_as_text())
		if not add is Dictionary:return {}
		for key in add:
			if key!="max_enemies":return {}
			v[key]=add[key]
	var n=v.get("max_enemies")
	if not (n is int or n is float) or not is_finite(float(n)) or int(n)!=float(n) or int(n)<2 or int(n)>MAX_ENEMIES:return {}
	return {"max_enemies":int(n)}
static func valid_count(n:int)->bool:return n>=2 and n<=MAX_ENEMIES
static func ids(n:int)->Array:
	var out=[]
	if not valid_count(n):return out
	for i in n:out.append("enemy%d"%(i+1))
	return out
static func extend(enc:Dictionary,count_:int)->bool:
	# Only a private copy of the original six-template roster may extend.
	# New enemy stat fields initially equal the existing second local template.
	if not valid_count(count_) or not enc.get("units") is Array or enc.units.size()!=6 or str(enc.units[5].get("id",""))!="enemy2":return false
	for i in range(2,count_):
		var row=enc.units[5].duplicate(true);row.id="enemy%d"%(i+1);enc.units.append(row)
	return true
# This separate contract is only used by the no-award nine-wave trial.
# Ordinary sparring continues to reject one enemy and duplicate species.
static func disaster_ids(count_:int)->Array:
	return ["enemy1"] if count_==1 else ids(count_)
static func extend_disaster(enc:Dictionary,count_:int)->bool:
	if count_!=1:return extend(enc,count_)
	if not enc.get("enemy_auto") is Dictionary or not enc.get("units") is Array or enc.units.size()!=6 or not enc.units[4] is Dictionary or not enc.units[5] is Dictionary or str(enc.units[4].get("id",""))!="enemy1" or str(enc.units[5].get("id",""))!="enemy2":return false
	enc.units.pop_back();enc.enemy_auto.erase("enemy2");return true
static func distinct_required(count_:int)->int:return mini(count_,9)
static func row_sizes(count_:int)->Array:
	if count_==10:return [4,3,3]
	if count_<6 or not valid_count(count_):return []
	var rows=[]
	while count_>0:
		rows.append(mini(count_,3));count_-=3
	return rows
static func placements(count_:int)->Dictionary:
	# 2/3 preserve their established staging in the arena. Use row pairs for
	# 4/5; the original guide confirms several enemies in the upper-left but
	# does not give a stable per-unit projection or size.
	if count_<4 or not valid_count(count_):return {}
	if count_>=6:
		var sizes=row_sizes(count_);var result={};var index:=0
		for row in sizes.size():
			var n:int=sizes[row]
			var y:float=(.37+.25*row) if sizes.size()==2 else (.28+.185*row)
			var spacing:float=.118 if n==4 else .139
			var x0:float=.254-(n-1)*spacing*.5-.012*row
			for col in n:
				index+=1
				result["enemy%d"%index]={"foot":Vector2(x0+col*spacing,y+col*.013),"height":.13 if sizes.size()==2 else .112}
		return result
	var out={};var number=ceili(float(count_)/2.)
	var start=.38 if number==2 else .30;var step=.25 if number==2 else .198
	for i in count_:
		@warning_ignore("integer_division")
		var row=i/2
		var col=i%2;var odd_tail=i==count_-1 and col==0
		var x=.235 if odd_tail else (.155+.205*col-.018*row)
		out["enemy%d"%(i+1)]={"foot":Vector2(x,start+step*row+(0.035 if col==1 else 0.)),"height":.165 if number==2 else .13}
	return out
static func horizontal_neighbor(id:String,count_:int)->String:
	# Old two-neighbor rule for a pair (including the old optional third).
	# Explicit local two-column pairs for expanded formations; lone final unit
	# has no horizontal partner. Don't substitute a second-row target if dead.
	if id=="enemy1":return "enemy2"
	if id=="enemy2":return "enemy1"
	if count_>=6:
		var idx=int(id.trim_prefix("enemy"))-1;var base:=0
		for n in row_sizes(count_):
			if idx>=base and idx<base+n:
				var q=idx-base
				if q%2==0 and q+1<n:return "enemy%d"%(idx+2)
				if q%2==1:return "enemy%d"%idx
				return ""
			base+=n
		return ""
	if count_>=4 and id=="enemy3":return "enemy4"
	if count_>=4 and id=="enemy4":return "enemy3"
	return ""
