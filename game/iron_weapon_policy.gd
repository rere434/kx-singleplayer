extends RefCounted
## Only three explicitly local conventions. Verified weapon/shop/model data never pass through this parser.
const BASE="res://rules/iron_weapon_policy.json"
const LOCAL="user://iron_weapon.local.json"
const KEYS=["initial_sword_skill","apply_order","rounding"]
const ORDERS=["percent_then_flat","flat_then_percent"]
const ROUNDS=["nearest","floor","ceil"]
const LIMIT=4096

static func fail(message:String)->Dictionary:return {"ok":false,"message":message}
static func read_small(path:String,optional:bool)->Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok":true,"missing":true,"stamp":"absent"} if optional else fail("缺少武器规则基表。")
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<2 or f.get_length()>LIMIT:return fail("武器规则不可读、为空或超过4096字节。")
	var b=f.get_buffer(f.get_length())
	return {"ok":true,"missing":false,"text":b.get_string_from_utf8().trim_prefix("\uFEFF"),"stamp":b.hex_encode().sha256_text()}
static func parsed(raw:String,complete:bool)->Dictionary:
	var s=raw.strip_edges()
	if not s.begins_with("{") or not s.ends_with("}"):return fail("武器规则必须是单层JSON对象。")
	var j=JSON.new()
	if j.parse(s)!=OK or not j.data is Dictionary:return fail("武器规则不是合法JSON对象。")
	var inside=s.substr(1,s.length()-2).strip_edges()
	var out={}
	# Our restricted input is flat keys + ASCII enums or integer 0/1. Checking tokens
	# also rejects duplicate keys or trailing commas that the normal engine parser accepts.
	if not inside.is_empty():
		for elem in inside.split(",",true):
			var kv=elem.split(":",true)
			if kv.size()!=2:return fail("不接受多层、空项、备注或尾随逗号。")
			var token=kv[0].strip_edges();var value=kv[1].strip_edges()
			if not token.begins_with('"') or not token.ends_with('"'):return fail("字段须用双引号。")
			var k=token.substr(1,token.length()-2)
			if k not in KEYS:return fail("不能改原物品/来源；未知规则键："+k)
			if out.has(k):return fail("重复武器规则键："+k)
			if k=="initial_sword_skill":
				if value not in ["0","1"]:return fail("起始剑熟练只接受整数0或1。")
				out[k]=int(value)
			else:
				var options=ORDERS if k=="apply_order" else ROUNDS
				if not value.begins_with('"') or not value.ends_with('"') or value.length()<2:return fail("规则枚举须为字符串。")
				var v=value.substr(1,value.length()-2)
				if v not in options:return fail("未知取整或合成顺序："+k)
				out[k]=v
	if complete and out.size()!=KEYS.size():return fail("武器规则基表须含全部三个字段。")
	return {"ok":true,"value":out}
static func signature()->String:
	var a=read_small(BASE,false);var b=read_small(LOCAL,true)
	return str(a.stamp)+":"+str(b.stamp) if a.ok and b.ok else "!unreadable"
static func load_settings()->Dictionary:
	var a=read_small(BASE,false)
	if not a.ok:return a
	var b=read_small(LOCAL,true)
	if not b.ok:return b
	var v=parsed(a.text,true)
	if not v.ok:return v
	if not b.missing:
		var patch=parsed(b.text,false)
		if not patch.ok:return patch
		v.value.merge(patch.value,true)
	return {"ok":true,"settings":v.value,"signature":str(a.stamp)+":"+str(b.stamp)}
static func attack(base:int,pct:int,flat:int,local_rules:Dictionary)->int:
	# Source facts validate pct/flat before calling. Integer division makes a .50
	# boundary deterministic in exported builds, with no floating-point epsilon.
	var basis=base+flat if local_rules.apply_order=="flat_then_percent" else base
	var n=basis*pct
	var adjusted:int
	match str(local_rules.rounding):
		"nearest":adjusted=(absi(n)+50)/100 * signi(n) # halves away from zero; combat ATK is nonnegative
		"floor":adjusted=n/100-1 if n<0 and n%100!=0 else n/100
		"ceil":adjusted=n/100+1 if n>0 and n%100!=0 else n/100
		_:return base
	return base+flat+adjusted
