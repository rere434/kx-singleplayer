extends RefCounted
const Weapons=preload("res://game/weapon_exchange.gd")
const FrontBack=preload("res://game/frontback.gd")
const BookGuard=preload("res://game/paid_pet_guard.gd")
const ActiveProtect=preload("res://game/active_protect.gd")
const GhostRev=preload("res://game/shura_ghost_revival.gd")
## No nodes, animation timers or filesystem dependencies. One command resolves one action.
## Unit templates are demonstration encounter values, not a claim about server-side stats.

const Office=preload("res://game/pet_offices.gd")
const GP=preload("res://game/god_power.gd")
const Immortal=preload("res://game/school_immortal_thunder.gd")
const ImmortalCompound=preload("res://game/school_immortal_compound.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const ImmortalDemon=preload("res://game/school_immortal_demon.gd")
const ImmortalDamage=preload("res://game/school_immortal_damage.gd")
const ImmortalStrikes=preload("res://game/school_immortal_strikes.gd")
const Souls=preload("res://game/shura_souls.gd")
const CivilOffice=preload("res://game/pet_office_civil_effects.gd")
const Core=preload("res://game/pet_core.gd")
const AutoOrders=preload("res://game/auto_orders.gd")
const RowSkills=preload("res://game/school_row_reaction.gd")
const Advanced=preload("res://game/school_advanced_dots.gd")
const AdvancedLessons=preload("res://game/school_advanced_dot_lessons.gd")
const Traps=preload("res://game/school_traps.gd")
const Counter=preload("res://game/school_counter.gd")
const HiddenGuard=preload("res://game/local_hidden_defend.gd")
const CounterLessons=preload("res://game/school_counter_passives.gd")
const ResistBridge=preload("res://game/control_resistance_bridge.gd")
const TrioBranch=preload("res://game/trio_branch_lessons.gd")
const Followup=preload("res://game/trio_followup_lessons.gd")
const Disarm=preload("res://game/shura_disarm_state.gd")
const GhostCurse=preload("res://game/shura_ghost_curse.gd")
const Support=preload("res://game/school_support.gd")
const Recovery=preload("res://game/school_recovery.gd")
const ControlFollowups=preload("res://game/school_control_followups.gd")
const Sword=preload("res://game/school_native_sword.gd")
const Arrays=preload("res://game/school_shushan_arrays.gd")
const HeavenCut=preload("res://game/school_heaven_cut.gd")
const ImmortalArrays=preload("res://game/school_immortal_arrays.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const AccuracySkills=preload("res://game/school_accuracy_skills.gd")
const Limits=preload("res://game/school_vital_skills.gd")
const CapLayer=preload("res://game/school_vital_layers.gd")
const Poison=preload("res://game/school_poison.gd")
const Family=preload("res://game/school_family_passives.gd")
const PenglaiOffense=preload("res://game/school_penglai_offense.gd")
const SchoolControl=preload("res://game/school_control.gd")
const Injury=preload("res://game/school_injury.gd")
const Assist=preload("res://game/school_assistance.gd")
const Opening=preload("res://game/wangyue_opening.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Vital=preload("res://game/vital_draughts.gd")
const SleepDraught=preload("res://game/sleep_draughts.gd")
const XpDraught=preload("res://game/experience_draughts.gd")
const DaoReflect=preload("res://game/pet_dao_reflect.gd")
const DaoControl=preload("res://game/pet_dao_control.gd")
const PetArt=preload("res://game/pet_arts.gd")
const PetThorns=preload("res://game/pet_thorns_art.gd")
const PetSpring=preload("res://game/pet_spring_heal_art.gd")
const PetVenom=preload("res://game/pet_venom_art.gd")
const PetFortitude=preload("res://game/pet_fortitude_art.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const BatchC=preload("res://game/pet_batch_art_contract.gd")
const BatchEffects=preload("res://game/pet_batch_art_effects.gd")
const StarBite=preload("res://game/pet_star_bite.gd")
const StarEnvironment=preload("res://game/pet_star_environment.gd")
const StarFirecloud=preload("res://game/pet_star_firecloud.gd")
var battle_environment:Dictionary={}
var thorns_pending:Array=[]
const RoleCreation=preload("res://game/role_creation.gd")
const Tamed=preload("res://game/taming_contracts.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Capture=preload("res://game/capture_system.gd")
const PetJournal=preload("res://game/pet_journal.gd")
const TemperingBattle=preload("res://game/pet_tempering_battle.gd")
var book
var weapon_pair:Dictionary={}
var weapon_base_attack:int=0
var weapon_note:String=""
var frontback_opts:Dictionary={}
var frontback_owned:Dictionary={}
var frontback_at:int=-1
var frontback_note:String=""
var protect_orders:Dictionary={}
var protect_offer:Dictionary={}
var protect_config:Dictionary={}
var protect_feedback:Dictionary={}
var auto_orders:Dictionary={} # Only local explicitly chosen current actor commands.
var rng:=RandomNumberGenerator.new()
const Obst=preload("res://game/field_obstacle.gd")
var field_obstacle:Dictionary={}
var units:Dictionary={}
var order:Array=[]
var actor:String=""
var result:String=""
var round_no:int=0
var battle_id:String=""
var pos:int=0
var relief
var yuan_context:Dictionary={}
var yuan_reserve:Dictionary={}
var yuan_active="hero"
var thunder_sorted_round:=false
var opening_events:Array=[]
var opening_summary:Dictionary={}
var opening_applied:=false
var formation_serial:=0
var formation_used:=false
var money_formation_used:=false
var advanced_dot_config:Dictionary={}
var last_message:String=""
var _pet_rows:Dictionary={}
var _school_rows:Dictionary={}
var god_context:Dictionary={}
var office_xp_receipt:Dictionary={}
var soul_receipt:Dictionary={}
var vital_snapshot:Dictionary={}
var vitality_ordered_speed:=false
var traps:Dictionary={}
var counter_rules:Dictionary={}
var pet_counter_record:Dictionary={}
var core_counter_contacts:Dictionary={}
var _v:Dictionary
# Only the local bamboo boss gate assigns a nonzero value after starting its private simulator.
var local_boss_armor_pct:int=0
func setup(rules):book=rules;return self
func start(profile:Dictionary,seed_value:int=1,opening_armor_pct:int=0,apply_opening:bool=true,entry_environment:Dictionary={})->Dictionary:
	battle_environment=entry_environment.duplicate(true) if StarEnvironment.band_ok(entry_environment) else {}
	thorns_pending=[]
	field_obstacle={}
	weapon_pair={};weapon_base_attack=0;weapon_note=""
	frontback_opts={};frontback_owned={};frontback_at=-1;frontback_note=""
	protect_orders={};protect_offer={};protect_config=ActiveProtect.settings(str(book.pet_offices.root_path),protect_feedback)
	auto_orders={};traps={};office_xp_receipt={};god_context={};soul_receipt={}
	core_counter_contacts={};pet_counter_record={};relief=null;local_boss_armor_pct=clampi(opening_armor_pct,0,100);opening_events=[];opening_summary={};opening_applied=false;formation_serial=0;formation_used=false;money_formation_used=false;advanced_dot_config=AdvancedLessons.settings();_school_rows={};_pet_rows={};yuan_context={};yuan_reserve={};yuan_active="hero";thunder_sorted_round=false
	for sid in book.school_training.granted(profile):
		_school_rows[sid]=book.school_training.current_row(profile,sid) if book.school_training.has_method("current_row") else book.school_training.rows[sid].duplicate(true)
	_v=book.values.duplicate(true);rng.seed=seed_value;units={};order=[];result="";last_message=""
	battle_id=str(int(Time.get_unix_time_from_system()*1e6))+"-"+str(Time.get_ticks_usec())+"-"+str(get_instance_id())
	var roster:Array=book.encounter.units
	var field:Dictionary=Capture.formation(profile)
	var identity=RoleCreation.get_role(profile)
	vital_snapshot=book.vital_effects.battle_snapshot(profile)
	var vital_time=book.vital_effects.now()
	if not identity.is_empty():
		var extra=book.combat_school_advanced.get(int(identity.school_id))
		if extra!=null:
			for sid in extra.granted(profile):
				var row:Dictionary=extra.current_row(profile,sid)
				if not row.get("world_passive",false):_school_rows[sid]=row
	var medal_policy=preload("res://game/pet_stat_medals.gd").rules()
	var temper_plan={}
	if profile.has("local_pet_tempering_v1"):temper_plan=TemperingBattle.plan(profile,book.tempering_context,book.tempering_enabled,book.pet_offices.root_path)
	var by_type:Dictionary={}
	for row in roster:
		if row.id in ["pet1","pet2"]:by_type[str(row.source_type)]=row
	for i in roster.size():
		var t=roster[i];var id:String=t.id
		var ref_id:="";var auto_id:=id;var disp:=str(t.name);var visual:=str(t.get("source_appearance",""));var source_type:=str(t.get("source_type",""));var skills:Array=t.skills.duplicate()
		var active:Dictionary={};var starter_face=""
		if not identity.is_empty() and id in ["hero1","hero2"]:
			var idx=int(identity.leader) if id=="hero1" else 1-int(identity.leader)
			disp=identity.name if id=="hero1" else str(roster[idx].name)
			visual=RoleCreation.AVATARS[idx];source_type=str(roster[idx].source_type)
		if id in ["pet1","pet2"] and profile.has("pets"):
			if not field.has(id):continue
			active=field[id]
			ref_id=active.id;disp=preload("res://game/pet_nickname.gd").display(active,str(active.get("name",disp)));source_type=str(active.get("type_id",""))
			if active.get("origin")=="original_quest_6133":
				var fox=load("res://game/cultivation_fox_reward.gd").combat_pet(profile,active,book.pet_core.births)
				if fox.is_empty():continue
				t=t.duplicate(true);t.mp=fox.mp;auto_id=fox.auto_template;skills=fox.skills;visual=fox.source_appearance
			elif active.get("origin")=="local_ascension_monkey":
				var monkey=preload("res://game/ascension_monkey_reward.gd").combat_pet(profile,active,book.pet_core.births)
				if monkey.is_empty():continue
				t=t.duplicate(true);t.mp=monkey.mp;auto_id="ascension_monkey";skills=monkey.skills;visual=monkey.source_appearance
			elif active.get("origin")=="local_egg_hatch":
				# The new individual gets only its own uploaded-source species facts, never the old example pet's spells.
				var owned={} if book.egg_catalog==null else book.egg_catalog.combat_pet(active,id)
				if owned.is_empty():continue # A stale deployed flag does not authorize an invisible/default fighter.
				t=t.duplicate(true);t.mp=owned.mp;auto_id=owned.auto_template;skills=owned.skills;visual=owned.source_appearance
			elif identity.get("opening_mode","")=="adventure" and source_type=="200110" and active.get("origin") in ["ordinary_local","bamboo_field_contract","local_capture_training"]:
				# Earned firecloud uses the same verified source body and acquired stats,
				# never three unrelated M1 demonstration spells. The lesson gate below alone
				# adds a validated learned 6101374. Explicit no-award borrowed trials are separate.
				var acquired=PetJournal.proof(active)
				if acquired.get("route","") not in ["ordinary_local","bamboo_field_contract","training"] or active.get("avatar")!="monster_101" or not by_type.has(source_type):continue
				t=by_type[source_type];auto_id="natural_firecloud";skills=[];visual="monster_101"
			elif by_type.has(source_type):
				t=by_type[source_type];auto_id=str(t.id);skills=t.skills.duplicate();visual=str(t.get("source_appearance",""))
			else:
				var contracted=Tamed.battle_pet(active,id)
				if not contracted.is_empty() and book.catalog.skills.has(Tamed.SKILL):
					t=t.duplicate(true);t.mp=contracted.mp;auto_id=contracted.auto_template;skills=contracted.skills;visual=contracted.source_appearance
				else:
					var native=RoleCreation.unit_pet(active);skills=[]
					if not native.is_empty() and identity.get("starter_type","")==native.id:
						auto_id="local_starter";visual=native.avatar;starter_face=native.look
					else:
						auto_id="unknown_pet";visual=""
		var h=int(t.hp);var a=int(t.atk);var d=int(t.def);var s=int(t.spd);var gem_fx={};var dragon_fx={};var set_fx={}
		if not active.is_empty():
			var attrs:Dictionary=active.get("attrs",{})
			h=maxi(1,int(attrs.get("hp",h)));a=maxi(1,int(attrs.get("atk",a)));d=maxi(0,int(attrs.get("def",d)));s=maxi(1,int(attrs.get("spd",s)))
		var mp:=maxi(1,roundi(t.mp*_v.mana_pool_scale));var office_bonus={}
		if not active.is_empty() and RoleCreation._exact_int(active.get("birth_mana_gain",0),0,10000000):mp+=int(active.get("birth_mana_gain",0))
		if id=="hero1":
			# Named characters do not inherit the sample companion’s unrelated spells.
			# A malformed presence must not restore sample abilities either.
			if profile.has("created_role"):skills=[]
			skills.append_array(_school_rows.keys().filter(func(key):return key!=Opening.ID and not key in Assist.PASSIVE and not key in Family.FAMILY_IDS and not key in CounterLessons.IDS and key!=HiddenGuard.ID and key!=AdvancedLessons.MONEY and key!=RowSkills.INITIATIVE and not GP.binds(key,_school_rows[key])))
			var growth=book.hero_training.bonus(profile)
			h+=int(growth[0]);mp+=int(growth[1]);a+=int(growth[2]);d+=int(growth[3]);s+=int(growth[4])
			var immortal=preload("res://game/immortal_points.gd").bonus(profile,book.pet_offices.root_path)
			h+=int(immortal.hp);mp+=int(immortal.mp);a+=int(immortal.atk);d+=int(immortal.def);s+=int(immortal.spd)
			var stats=Gear.apply_stats(profile,book.catalog.items,[h,mp,a],_v.accessory_stack)
			weapon_base_attack=int(stats[2])
			h=stats[0];mp=stats[1];a=Iron.attack(stats[2],profile,book.iron_weapon_facts,book.addition_source)
			var protected=book.armor.stats(profile,d,s,book.addition_source,Gear.speed_parts(profile,book.catalog.items));d=protected[0];s=protected[1]
			gem_fx=Gear.socket_effects(profile,book.catalog.items);s+=int(gem_fx.speed)
			var armor_fx=book.armor.socket_effects(profile,book.socket_source);h+=int(armor_fx.life);mp+=int(armor_fx.mana);s+=int(armor_fx.speed);gem_fx.power+=int(armor_fx.power)
			var hand=Iron.hand(profile);var mark=preload("res://game/addition_state.gd")
			if book.socket_source.weapon_id(hand) and Iron.mode(profile,book.iron_weapon_facts)==hand and mark.usable(profile,hand,book.iron_weapon_facts):
				var wf=mark.gem_effects(mark.record(profile,hand),{"socket_gems":book.socket_source.row(hand).gems})
				mp+=int(wf.mana);s+=int(wf.speed);gem_fx.power+=int(wf.power);gem_fx.weapon_damage=int(wf.damage)
			var seal=preload("res://game/equipment_seal_smith.gd").active_bonus(profile,book)
			h+=int(seal.hp);a+=int(seal.atk);d+=int(seal.def);s+=int(seal.spd)
			var refine=preload("res://game/equipment_refine_smith.gd").active_bonus(profile,book)
			h+=int(refine.hp);mp+=int(refine.mp);a+=int(refine.atk);d+=int(refine.def);s+=int(refine.spd)
			dragon_fx=preload("res://game/equipment_dragon_smith.gd").active_bonus(profile,book)
			h+=int(dragon_fx.hp);mp+=int(dragon_fx.mp);a+=int(dragon_fx.atk);d+=int(dragon_fx.def);s+=int(dragon_fx.spd)
			var attach=preload("res://game/equipment_attach_smith.gd").active_bonus(profile,book)
			h+=int(attach.hp);mp+=int(attach.mp);a+=int(attach.atk);d+=int(attach.def);s+=int(attach.spd)
			set_fx=preload("res://game/equipment_high_add_smith.gd").active_set(profile,book)
			h+=int(set_fx.hp);mp+=int(set_fx.mp);a+=int(set_fx.atk);d+=int(set_fx.def);s+=int(set_fx.spd)
			office_bonus=book.pet_offices.bonuses(profile,mp,h,s)
			mp+=int(office_bonus.mp);h+=int(office_bonus.hp);s+=int(office_bonus.spd);a+=int(office_bonus.atk);d+=int(office_bonus.def)
			office_xp_receipt=book.pet_offices.reward_receipt(office_bonus,battle_id)
			soul_receipt=Souls.receipt(office_bonus,battle_id,book.pet_offices.root_path)
		var u={"id":id,"name":disp,"source_pet_id":ref_id,"source_type":source_type,"source_appearance":visual,"auto_template":auto_id,"side":"ally" if i<4 else "enemy","hp":h,"max_hp":h,"mp":mp,"max_mp":mp,"atk":a,"def":d,"spd":s,"skills":skills,"guard":false,"weak":0,"formation":0,"sleep":0,"bind":0,"bleed":0,"bleed_power":0}
		if id=="hero1":
			HiddenGuard.initial(u,identity,_school_rows.get(HiddenGuard.ID,{}))
			u.dragon_recorded_battle_power=int(dragon_fx.get("battle_power",0));u.high_add_set_proof=set_fx.get("sets",{});u.high_add_recorded_battle_power=int(set_fx.get("battle_power",0))
			if not office_bonus.get("parts",[]).is_empty():u.local_pet_office=office_bonus
			for key in ["400306","400304"]:
				if _school_rows.has(key):u.conditional_physical=bool(_school_rows[key].get("conditional_physical",true));break
			var smith=preload("res://game/socket_smith.gd");u.socket_reduce_pct=smith.reduction_pct(gem_fx.get("parts",[]),smith.settings());u.socket_recorded_power=int(gem_fx.get("power",0));u.socket_weapon_damage=int(gem_fx.get("weapon_damage",0))
			var xp_gem=preload("res://game/xp_gem_reward.gd").capture(profile,book)
			if not xp_gem.ok or not xp_gem.items.is_empty():u[preload("res://game/xp_gem_reward.gd").KEY]=xp_gem
		if id in ["pet1","pet2"] and not active.is_empty():
			u.birth_source_uid=Assist.record_uid(active)
			book.pet_arts.native.apply_start(u,profile,ref_id,active,book.pet_core.births)
			book.pet_arts.thorn.apply_start(u,profile,ref_id,active,book.pet_core.births)
			preload("res://game/pet_stat_medals.gd").apply_entry(u,profile,ref_id,active,book.pet_core.births,medal_policy)
			if profile.has(preload("res://game/pet_master.gd").KEY):preload("res://game/pet_master.gd").tag(u,active,book.pet_core.births)
			if profile.has(XpDraught.KEY):XpDraught.tag(u,active,book.vital_effects.births)
			var source_core=book.pet_core.apply_start(u,profile,ref_id,active)
			if not source_core.is_empty():
				_pet_rows[ref_id]=source_core
				for code in source_core:
					if not code in u.skills:u.skills.append(code)
			u.assist_stars=Assist.record_stars(active,u)
			if u.assist_stars>=0:u.assist_uid=Assist.record_uid(active)
			if _school_rows.has(GhostRev.ID):GhostRev.identify(u,active,_school_rows[GhostRev.ID])
			if _school_rows.has(GhostCurse.ID):GhostCurse.mark_source(u,active,_school_rows[GhostCurse.ID])
			for family_id in Family.FAMILY_IDS:
				if _school_rows.has(family_id):Family.apply_start(u,active,_school_rows[family_id])
			if PetFortitude.SPEC.has(source_type):u.skills=u.skills.filter(func(code):return code!=PetFortitude.ID)
			if PetVenom.SPEC.has(source_type):u.skills=u.skills.filter(func(code):return code!=PetVenom.ID)
			if PetSpring.SPEC.has(source_type):u.skills=u.skills.filter(func(code):return code!=PetSpring.ID) # never inherit the unrelated sample heal or an unearned divine grade
			var art=book.pet_arts.spring.combat_row(u,profile,ref_id,active,book.pet_core.births)
			if art.is_empty():art=book.pet_arts.venom.combat_row(u,profile,ref_id,active,book.pet_core.births)
			if art.is_empty():art=book.pet_arts.fortitude.combat_row(u,profile,ref_id,active,book.pet_core.births)
			if BatchC.SPEC.has(source_type):u.skills=u.skills.filter(func(code):return code not in BatchC.IDS or code==BatchC.BITE)
			if art.is_empty():art=book.pet_arts.batch.combat_row(u,profile,ref_id,active,book.pet_core.births)
			book.native_traits.star_melee.apply_start(u,profile,ref_id,active,book.pet_core.births)
			u.skills=u.skills.filter(func(code):return code not in StarBite.IDS)
			var rend=book.native_traits.star_bite.row_for(u)
			if not rend.is_empty():
				if not _pet_rows.has(ref_id):_pet_rows[ref_id]={}
				_pet_rows[ref_id][rend.id]=rend;u.skills.append(rend.id)
			if art.is_empty():art=book.pet_arts.pet_row(active)
			if not art.is_empty() and art.appearance==visual:
				if not _pet_rows.has(ref_id):_pet_rows[ref_id]={}
				_pet_rows[ref_id][art.id]=art
				if not art.id in u.skills:u.skills.append(art.id)
		if u.side=="enemy" and ref_id=="" and not source_type.is_empty() and book.pet_arts.monster_types.has(source_type):
			u.original_monster_target=true;u.original_monster_type=source_type
		if id in ["hero1","hero2"]:u.right_hand=Iron.actor_visual(profile,book.iron_weapon_facts,visual)
		if not starter_face.is_empty():
			u.starter_portrait_look=starter_face;book.native_traits.apply_start(u,active)
		if id in ["pet1","pet2"] and not active.is_empty():TemperingBattle.apply_entry(u,profile,ref_id,active,book.pet_core.births,temper_plan)
		if id in ["pet1","pet2"]:
			book.native_traits.star_environment.apply_entry(u,battle_environment)
			if not active.is_empty():book.native_traits.star_firecloud.apply_entry(u,profile,ref_id,active,book.pet_core.births)
		if id=="hero1":Vital.apply_unit(u,vital_snapshot.get("hero",{}),vital_time)
		elif id in ["pet1","pet2"] and ref_id!="":Vital.apply_unit(u,vital_snapshot.get("pet/"+ref_id,{}),vital_time)
		if id in ["pet1","pet2"] and active.get("type_id","") in preload("res://game/pet_book_counter.gd").NODES and not active.get("birth6",{}).is_empty():
			var rc=preload("res://game/pet_book_counter.gd");var counter_trait_id=rc.innate(book.pet_offices.root_path,active.type_id,rc.Star.effective(active))
			if counter_trait_id!="":
				var books=preload("res://game/pet_book_study.gd").source(book.pet_offices.root_path)
				if books!=null:rc.attach(u,active,books.facts.get(rc.SKU,{}),"",counter_trait_id)
		if id in ["pet1","pet2"] and active.has("local_learned_books_v1"):preload("res://game/pet_book_study.gd").apply_entry(u,profile,ref_id,active,book.pet_core.births,book.pet_offices.root_path)
		units[id]=u;order.append(id)
	counter_rules=Counter.setup(self,profile);RowSkills.setup(self,profile)
	order.sort_custom(func(a,b):return units[a].spd>units[b].spd if units[a].spd!=units[b].spd else str(a)<str(b))
	vitality_ordered_speed=units.values().any(func(u):return u.get(Vital.UNIT,{}).has("spd"))
	round_no=1;pos=0;actor=order[0]
	# Apply exactly once after the final encounter roster, stats and initial
	# protections exist, before issuing turn one. Passive does not spend MP.
	if apply_opening:_apply_opening(profile)
	return snapshot()
func _apply_opening(profile:Dictionary):
	if opening_applied:return
	opening_applied=true
	if not _school_rows.has(Opening.ID):return
	var r=Opening.apply(self,profile,_school_rows[Opening.ID],opening_events)
	if r.is_empty():return
	opening_summary=r
	last_message=str(r.message)
	PetThorns.flush(self,opening_events)
	if opening_events.is_empty():return
	_check_end()
	if result!="":_ev(opening_events,"end","","","",0);return
	while pos<order.size() and int(units[order[pos]].hp)<=0:pos+=1
	actor=order[pos]
func take_opening_events()->Array:
	var e=opening_events.duplicate(true);opening_events.clear();return e
func expire_vitals()->bool:
	if vital_snapshot.is_empty():return false
	var t=book.vital_effects.now();var changed=false
	for u in units.values():
		if Vital.expire_unit(u,t):changed=true
	if Vital.expire_unit(yuan_reserve,t):changed=true
	if relief!=null:
		for u in relief.bank.values():
			if Vital.expire_unit(u,t):changed=true
	return changed
func snapshot()->Dictionary:
	expire_vitals()
	var info:Dictionary={"units":units.values().duplicate(true),"actor":actor,"round":round_no,"result":result,"battle_id":battle_id,"message":last_message}
	if not field_obstacle.is_empty():info.local_field_obstacle=field_obstacle.duplicate(true)
	if not battle_environment.is_empty():info.battle_environment=battle_environment.duplicate(true)
	if not weapon_note.is_empty():info.weapon_exchange_note=weapon_note
	if not weapon_pair.is_empty() and int(weapon_pair.serial)>0:info.weapon_exchange={"battle_id":battle_id,"owner":weapon_pair.owner,"initial":weapon_pair.initial,"secondary":weapon_pair.secondary,"active":weapon_pair.active,"serial":weapon_pair.serial}
	if not frontback_note.is_empty():info.frontback_note=frontback_note
	if not protect_feedback.is_empty():info.active_protect_note=protect_feedback.reason
	if not traps.is_empty():info.traps=traps.duplicate(true)
	# A bound formal GP session that fails to reconcile must not silently
	# turn into a no-receipt ordinary victory. The settlement guard refuses.
	if result=="win" and not god_context.is_empty():info[GP.RECEIPT]=GP.receipt(self)
	if relief!=null and relief.entered.size()>1:info.relief_participants=relief.xp_keys(self)
	if result=="win" and not battle_id.is_empty():
		if not office_xp_receipt.is_empty():info[Office.XP_RECEIPT]=office_xp_receipt.duplicate(true)
		if not soul_receipt.is_empty():info[Souls.RECEIPT]=soul_receipt.duplicate(true)
		var pm=preload("res://game/pet_master.gd").participants(self)
		if not pm.is_empty():info[preload("res://game/pet_master.gd").RECEIPT]={"battle_id":battle_id,"pets":pm}
		var xp_pets=XpDraught.participants(self)
		if not xp_pets.is_empty():info[XpDraught.RECEIPT]={"battle_id":battle_id,"pets":xp_pets}
		var key="100708" if formation_used and "100708" in _school_rows else "600001" if "600001" in _school_rows else "200082" if "200082" in _school_rows else ""
		if key!="":
			var receipt={"schema":"kx.school-reward/1","battle_id":battle_id,"skill":key,"formation_used":key=="100708","rounding":_school_rows[key].rounding}
			if int(_school_rows[key].get("rank",1))>1:receipt.reward_rank=int(_school_rows[key].rank)
			if key=="100708" and money_formation_used and _school_rows.has(AdvancedLessons.MONEY):
				var m=_school_rows[AdvancedLessons.MONEY];receipt.merge({"money_skill":AdvancedLessons.MONEY,"money_rank":int(m.rank),"money_rounding":m.rounding})
			info[Assist.REWARD_KEY]=receipt
	if not yuan_context.is_empty():info.yuanying={"record":yuan_context.record.duplicate(true),"hero_level":yuan_context.hero_level,"battle_id":battle_id,"active":yuan_active,"exclusive_breeder":false};info.yuan_reserve_alive=int(yuan_reserve.get("hp",0))>0
	return info
func _skill(id:String)->Dictionary:
	if id==BookGuard.ID:return BookGuard.row(self)
	if id in Assist.PASSIVE or id in Family.FAMILY_IDS or id in CounterLessons.IDS or id==HiddenGuard.ID or id==AdvancedLessons.MONEY or id==RowSkills.INITIATIVE:return {}
	if id=="attack":return {"id":id,"name":"普攻","description":"打击单个敌人并回复少量法力。","target_kind":"enemy","cost":0}
	if id==Weapons.ID:return {"id":id,"name":"换兵器","description":"交换本人已登记的两把实物；仅持用的一把提供攻击。","target_kind":"self","cost":0}
	if id==FrontBack.ID:return {"id":id,"name":"换位","description":"本人和在场主将互换实际位置，不交换人物或幻兽。","target_kind":"ally","cost":0}
	if id==ActiveProtect.ID:return {"id":id,"name":"保护","description":"选一位在场同伴，替其抵挡一次普通攻击。","target_kind":"ally","cost":0}
	if id=="defend":return {"id":id,"name":"防御","description":"防御至下次行动，并恢复法力。","target_kind":"self","cost":0}
	var personal:Dictionary=_pet_rows.get(units.get(actor,{}).get("source_pet_id",""),{})
	if personal.has(id):return personal[id].duplicate(true)
	if _school_rows.has(id) and id!=Opening.ID and (id!=Sword.ID or actor=="hero1"):
		var row=_school_rows[id]
		if id in Assist.ACTIVE:return Assist.variant(self,row)
		if id==RowSkills.HURRICANE:return RowSkills.variant(self,row)
		if id==Poison.GROUP:return Poison.variant(self,row)
		return Followup.variant(row,units.get(actor,{}),round_no) if id=="400020" else row.duplicate(true)
	if not book.catalog.skills.has(id):return {}
	var row:Dictionary=book.catalog.skills[id].duplicate();row.id=id;return row
## Optional parallel UI notes: never add display keys to an original skill row.
func actions(display_notes=null)->Array:
	expire_vitals()
	var show_notes=display_notes is Dictionary
	if show_notes:display_notes.clear()
	var a=[]
	if result!="" or not units.has(actor):return a
	for id in ["attack"]+units[actor].skills+["defend"]+([ActiveProtect.ID] if ActiveProtect.available(self) else [])+([FrontBack.ID] if FrontBack.can(self) else [])+([Weapons.ID] if Weapons.can(self) else []):
		var row:=_skill(id)
		if row.is_empty():continue
		var why=PackedStringArray()
		# Strict owned-source stamps compare the unmodified actual row.
		var reason=cast_obstacle(id,units[actor],row);row.enabled=int(row.cost)<=int(units[actor].mp)
		if show_notes and not row.enabled:why.append("法力不足：当前%d，需要%d。"%[int(units[actor].mp),int(row.cost)])
		if id in BatchC.SUPPORT and row.get("kind")=="owned_divine_batch":
			row.description=BatchC.display_description(row,row.policy)
			if reason=="" and Batch.eligible(self,units[actor],_skill(id)).is_empty():reason="没有此术当前实际的活目标。"
		if reason!="":
			row.enabled=false;row.description=str(row.description)+" "+reason
			if show_notes:why.append(reason)
		if id==BookGuard.ID and BookGuard.targets(self).is_empty():
			row.enabled=false
			if show_notes:why.append("没有当前实际可守护的在场目标。")
		if id==ActiveProtect.ID and ActiveProtect.targets(self).is_empty():
			row.enabled=false
			if show_notes:why.append("没有当前实际可保护的在场目标。")
		if show_notes:
			var note={"reason":" ".join(why)}
			if id=="600008":note.hp_cost=life_cost(units[actor],row)
			display_notes[str(id)]=note
		a.append(row)
	return a
func targets(id:String)->Array:
	if id==BookGuard.ID:return BookGuard.targets(self)
	if id==Weapons.ID:return ["hero1"] if Weapons.can(self) else []
	if id==FrontBack.ID:return ["pet1"] if FrontBack.can(self) else []
	if id==ActiveProtect.ID:return ActiveProtect.targets(self)
	if id==Opening.ID or id in Assist.PASSIVE or id in Family.FAMILY_IDS or id in CounterLessons.IDS or id==AdvancedLessons.MONEY or id==RowSkills.INITIATIVE:return []
	if result!="" or not units.has(actor):return []
	var sk:=_skill(id)
	if sk.is_empty() or not (id=="attack" or id=="defend" or id in units[actor].skills):return []
	if cast_obstacle(id,units[actor],sk)!="":return []
	if id==PetSpring.ID and sk.get("kind")=="owned_divine_heal":return PetSpring.eligible(self,units[actor],sk)
	if id==PetVenom.ID and sk.get("kind")=="owned_divine_venom":return PetVenom.eligible(self,units[actor],sk)
	if Batch.dispatch(id,sk):return Batch.eligible(self,units[actor],sk)
	if sk.target_kind=="ground":return Traps.targets(self,units[actor],sk)
	if sk.target_kind=="self":return [actor]
	if id==GhostRev.ID:return units.keys().filter(func(k):return GhostRev.eligible(units[k],sk)) if actor=="hero1" else []
	if sk.target_kind=="dead_ally":return units.keys().filter(func(id_):return id_!=actor and (Core.dead_eligible(units[id_]) if id=="6197191" else Recovery.dead_eligible(units[id_]))) if units[actor].side=="ally" else []
	var friendly:bool=sk.target_kind in ["ally","allies"]
	var arr=[]
	for uid in units:
		if id==PenglaiOffense.FLAME and not PenglaiOffense.ground(units[uid]):continue
		if id in Accuracy.ALL and not Accuracy.can_apply(units[uid],id):continue
		if id in CapLayer.ALL and not CapLayer.can_apply(units[uid],id):continue
		if id in Dual.ALL and not Dual.can_apply(units[uid]):continue
		if units[uid].hp>0 and (units[uid].side==units[actor].side)==friendly:
			if id=="attack" and not field_obstacle.is_empty() and Obst.obstructs(units,field_obstacle,actor,uid):continue
			arr.append(uid)
	return arr
func life_cost(u:Dictionary,sk:Dictionary)->int:
	var basis=int(u.max_hp) if sk.get("life_basis","current")=="maximum" else int(u.hp)
	return maxi(1,roundi(float(basis)*0.10))
func cast_obstacle(id:String,u:Dictionary,sk:Dictionary)->String:
	if Batch.dispatch(id,sk) and not Batch.stamp_ok(u,sk):return "本宠原神技阶、本人真实身份或实际配方不符。"
	if id in StarBite.IDS and not StarBite.stamp_ok(u,sk):return "本宠原普通撕咬星档、实际个体或版本不符。"
	if id==PetFortitude.ID and (not PetFortitude.stamp_ok(u,sk) or not CapLayer.set_status(u.duplicate(true),id,int(sk.turns),int(sk.percent),sk.policy.refresh=="replace",PetFortitude.identity_proof(u,sk)).get("ok",false)):return "本宠刚毅之躯实际原本阶、个体或上限账不符。"
	if id==PetVenom.ID and (sk.get("kind")!="owned_divine_venom" or not PetVenom.stamp_ok(u,sk)):return "本宠万毒攻心实际原本阶或个体不符。"
	if id==PetSpring.ID and sk.get("kind")=="owned_divine_heal" and not PetSpring.stamp_ok(u,sk):return "本宠春风拂体身份或原本阶不符。"
	if id in DaoControl.IDS and not DaoControl.valid(u,id,sk):return "原内丹主动技同一幻兽身份/配置未核实。"
	if id==HeavenCut.ID:
		if not GP.binds(id,sk) or not HeavenCut.row_valid(sk):return "原破仙斩配方或实际天仙资格不符。"
		var cut_reason=HeavenCut.obstacle(u,sk)
		if cut_reason!="":return cut_reason
		return GP.obstacle(self,u,sk)
	if id==ImmortalDemon.ID:
		if not GP.binds(id,sk):return "原天魔版本或费用不符。"
		var why=ImmortalDemon.obstacle(u,sk)
		if why!="":return why
	if id in ImmortalDamage.IDS and not GP.binds(id,sk):return "原仙术版本或费用不符。"
	if id==ImmortalDamage.RAINBOW and not units.values().any(func(v):return v.side!=u.side and v.hp>0):return "无存活敌方，不耗法力或神力。"
	if id in ImmortalArrays.IDS:
		if not GP.binds(id,sk) or not ImmortalArrays.row_valid(id,sk):return "原仙阵版本、门槛或费用不符。"
		var reason=Arrays.obstacle(u,sk)
		if reason!="":return reason
		return GP.obstacle(self,u,sk)
	if id in Arrays.IDS:return Arrays.obstacle(u,sk)
	if id==GhostRev.ID and (u.id!="hero1" or not units.values().any(func(t):return GhostRev.eligible(t,sk))):return "没有在场已核野鬼个体遗体；不消耗法力。"
	if GP.binds(id,sk):return GP.obstacle(self,u,sk)
	if id in Traps.IDS and Traps.targets(self,u,sk).is_empty():return "没有可用空地格、已到本机陷阱上限或当前身体不可摆放。"
	if (id in Assist.ACTIVE or id==Poison.GROUP or id==RowSkills.HURRICANE) and Assist.main_pet(self).is_empty():return "本人本场真实出征主将缺失、阵亡或星级未核，不能协同。 "
	if id==Sword.ID and sk.get("learned_sword",false) and sk.get("require_formation",true) and int(u.get("formation",0))<=0:return "须在己方当前实际剑阵中使用御剑术。"
	if id=="100701" and int(u.get("formation",0))<=0:return "需先布下己方剑阵。"
	if id=="600008" and life_cost(u,sk)>=int(u.hp):return "生命不足以安全施放。"
	if id=="6197191" and u.get("core_active_revived",false):return "本宠本场已经主动复生一次。"
	return ""
func _ev(e:Array,kind:String,a:String,t:String,id:String,amount:int=0):
	e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":amount})
func wood_guard_active()->bool:
	return local_boss_armor_pct>0 and units.has("enemy1") and units.has("enemy2") and units.enemy1.hp>0 and units.enemy2.hp>0
func family_reduce_damage(v:Dictionary,damage:int)->int:return Family.incoming(v,damage)
# Periodic damage and guard diversion use both independently verified reductions once.
func core_reduce_damage(v:Dictionary,damage:int)->int:return family_reduce_damage(v,Core.reduce_damage(v,damage))
func _defeat(e:Array,attacker:String,v:Dictionary,skill:String,metadata:Dictionary={})->bool:
	if v.has(preload("res://game/pet_book_counter.gd").FLAG):preload("res://game/pet_book_counter.gd").leave(self,v)
	BookGuard.leave(v)
	if v.get("id")=="hero1":BookGuard.clear_owner(self)
	ActiveProtect.death(self,v)
	DaoControl.clear(v)
	StarBite.clear(v);PetVenom.clear(v);BatchEffects.clear(v);Arrays.clear(v);ImmortalDemon.clear(v);ImmortalDamage.clear(v);Injury.clear(v);Poison.clear(v);CapLayer.clear(v);Accuracy.clear(v);Dual.clear(v);SchoolControl.clear(v);Traps.clear(v);Advanced.clear(v);Disarm.clear(v);Followup.cancel(v);GhostCurse.clear(v)
	_ev(e,"defeat",attacker,v.id,skill);e[-1].merge(metadata,true)
	var survived=Core.try_revive(self,e,v)
	if not survived and v.get("hp")==0:preload("res://game/grave_potions.gd").mark(self,v)
	return survived
func _apply(e:Array,u:Dictionary,v:Dictionary,id:String,total:int,n:int=1,active_order:Dictionary={},paid_area:Dictionary={},actual_basic:bool=false)->bool:
	if v.hp<=0:return false
	if id==BookGuard.GROUP and BookGuard.protected_area_instance(self,v,paid_area):
		_ev(e,"book_guard_area_immunity",v.id,v.id,id);e[-1].source_pet_uid=v.birth_source_uid;return false
	var cut_limit=total if id==HeavenCut.ID else 0
	var star_hit={}
	if total>0 and (u.has(preload("res://game/pet_star_melee.gd").KEY) or u.has(StarFirecloud.KEY)) and (id!=HeavenCut.ID or _school_rows.get(id,{}).get("respect_native_evade",true)):
		var terms=Accuracy.chance_terms(u,v,id)
		if not terms.get("star_accuracy",{}).is_empty():star_hit={"proof":terms.star_accuracy,"final_evade_chance":terms.chance,"core_chance":terms.core,"school_dodge":terms.dodge,"total_accuracy":terms.accuracy}
	if total>0 and (id!=HeavenCut.ID or _school_rows.get(id,{}).get("respect_native_evade",true)) and Core.evades(self,e,u,v,id):return false
	var star_human=StarFirecloud.primary_bonus(self,u,v,id,total,n,actual_basic)
	if not star_human.is_empty():total=star_human.after
	# Native weapon damage gems are flat additional damage, not base attack and
	# not a bonus to HP costs, healing or DoT. One local addition per direct application,
	# before the existing defender reductions and hit segmentation.
	if total>0 and u.get("side")!=v.get("side"):total+=int(u.get("socket_weapon_damage",0))
	var array_adjustment=Arrays.direct(u,v,total)
	if not array_adjustment.is_empty():total=array_adjustment.after
	var batch_boost=BatchEffects.outgoing(u,v,id,total)
	if not batch_boost.is_empty():total=batch_boost.after
	total=Disarm.outgoing(u,total)
	if int(u.get("penglai_guardians",0))>0:total=roundi(total*(1.+float(u.get("penglai_guardians_pct",10))*.01))
	total=Family.outgoing(u,total)
	if int(v.get("fatigue_pct",0))>0:total=roundi(total*(1.+float(v.fatigue_pct)/100.))
	var ghost=GhostCurse.incoming_proof(self,u,v)
	var physical=bool(u.get("conditional_physical",true))
	var baseline=Support.incoming(v,id,total,physical)
	var adjusted=Support.incoming(v,id,total,physical,int(ghost.get("ghost_curse_pct",0)),str(ghost.get("ghost_stacking","strongest"))) if not ghost.is_empty() else baseline
	if adjusted>baseline:ghost.ghost_curse_pre_pipeline_delta=adjusted-baseline
	else:ghost={}
	total=Core.reduce_damage(v,adjusted)
	# Apply the native direct-damage draught once before socket/wood reduction and final cap.
	total=Vital.direct_damage(u,v,total)
	total=CivilOffice.direct_damage(u,v,total,units)
	# Original reduction values are explicitly verified. Local ordering: sum the owner's
	# direct-hit reductions once here, before the existing hit split/guardian diversion.
	if total>0 and float(v.get("socket_reduce_pct",0))>0:
		var reduced=maxi(1,roundi(total*(1.-.01*float(v.socket_reduce_pct))))
		total=reduced
	if total>0 and wood_guard_active() and u.get("side")=="ally" and v.get("id")=="enemy1":
		var reduced=maxi(1,roundi(total*(1.-local_boss_armor_pct*.01)))
		if reduced<total:_ev(e,"local_wood_guard","enemy1","enemy1","local_wood_guard",total-reduced)
		total=reduced
	if id in [Poison.BLOOD,AdvancedLessons.POISON] and _school_rows.has(id):total=mini(total,int(_school_rows[id].cap))
	total=Family.incoming(v,total)
	if id==HeavenCut.ID:
		total=clampi(total,0,cut_limit)
		if total==0:_ev(e,"cut_zero",u.id,v.id,id,0);return true
	var reaction=DaoReflect.window(self,e,u,v,id,total)
	# Deflect only the exact primary return. Reflection precedes guard transfer;
	# no owner, guardian or defender loses HP on a successful remote reflection.
	if not reaction.is_empty() and reaction.row.range=="ranged" and DaoReflect.direct(self,e,u,v,reaction,mini(int(v.hp),total),total,false):return false
	var used:=0;var thorn_segments=[];var lethal_received=false;var received=0;var pre_received=0
	var observe_thorns=reaction.is_empty() and not DaoReflect.owns_action(e,u,v) and not PetThorns.state(v).is_empty()
	var paid_guard=BookGuard.plan(self,u,v,id,paid_area) if active_order.is_empty() and total>0 else {}
	for j in n:
		var sum_at_j:=roundi(float(total)*(j+1)/n)
		var chunk:=sum_at_j-used;used=sum_at_j
		if not paid_guard.is_empty():chunk-=BookGuard.transfer(self,e,u,v,paid_guard,id,chunk,paid_area)
		elif active_order.is_empty():chunk-=book.native_traits.guardian.divert(self,e,u,v,id,chunk)
		var protected_amount=BatchEffects.reduce(v,chunk,"direct")
		var actual:=mini(v.hp,protected_amount)
		v.hp-=actual
		received+=actual;pre_received+=protected_amount
		if observe_thorns and actual>0:thorn_segments.append({"actual":actual,"precap":protected_amount})
		_ev(e,"damage",u.id,v.id,id,actual)
		if protected_amount<chunk:e[-1].divine_shield_reduction=chunk-protected_amount;e[-1].divine_shield_rank=int(BatchEffects.state(v,BatchC.SHIELD).get("rank",0))
		if not star_hit.is_empty():e[-1].pet_star_hit=star_hit.duplicate(true)
		if not star_human.is_empty():e[-1].pet_star_human=star_human.duplicate(true)
		if not active_order.is_empty():e[-1].intended_target=active_order.to.id;e[-1].actual_target=v.id;e[-1].active_protection=true
		if not ghost.is_empty():e[-1].merge(ghost,true)
		if not array_adjustment.is_empty():e[-1].formation_damage=array_adjustment.duplicate(true)
		if not batch_boost.is_empty():e[-1].divine_damage_boost=batch_boost.duplicate(true)
		TrioBranch.on_damage(e,u,v,self,actual)
		if v.hp==0:
			lethal_received=true;_defeat(e,u.id,v,id);break # same landing batch stops even if the pet immediately revives
	if not thorn_segments.is_empty():PetThorns.queue(self,u,v,id,thorn_segments,lethal_received)
	if not reaction.is_empty() and reaction.row.range=="melee":DaoReflect.direct(self,e,u,v,reaction,received,pre_received,lethal_received)
	return true
func _damage(u:Dictionary,v:Dictionary,ratio:float,guard_proof:Dictionary={},ignore_defense:int=0,def_rounding:String="nearest")->int:
	var core:=maxf(1.,u.atk*ratio-BatchEffects.defense(v,ignore_defense,def_rounding)*_v.defense_weight)
	if rng.randf()<BatchEffects.crit_chance(u,_v.crit_chance):core*=_v.crit_multiplier
	core*=rng.randf_range(1.-_v.damage_variation,1.+_v.damage_variation)
	if u.formation>0 and Arrays.active(u).is_empty():core*=1.+u.get("formation_rate",_v.formation_bonus)
	if v.weak>0:core*=1.+_v.weak_bonus
	if v.formation>0 and Arrays.active(v).is_empty():core*=1.+v.get("formation_rate",_v.formation_bonus)
	if v.guard:core*=HiddenGuard.basic_factor(guard_proof,core,_v.guard_factor)
	return maxi(1,roundi(core))
# Host enables only on actual ordinary fights; no trial, borrowed roster or quest seed.
func enable_god_power(profile:Dictionary,source:String)->bool:return GP.enable(self,profile,source)
func enable_yuanying(profile:Dictionary,source:String)->bool:
	if not yuan_context.is_empty() or not units.has("hero1") or not result.is_empty() or battle_id.is_empty():return false
	# Interface shared with breeder integration: their active mode keeps exclusive XP.
	var training=preload("res://game/breeder_policy.gd").state(profile)
	if training.is_empty() or training.get("active",false) or preload("res://game/pet_master.gd").active(profile):return false
	var q=Yuan.combat_record(profile,source)
	if q.is_empty():return false
	yuan_context=q;yuan_reserve=Yuan.hero_body(units.hero1,q);Counter.strip_alternate(yuan_reserve);RowSkills.strip_alternate(yuan_reserve)
	# hero_body has reset maxima; preserve only that distinct body’s own active records.
	yuan_reserve.erase(Vital.UNIT)
	Vital.apply_unit(yuan_reserve,vital_snapshot.get("yuan",{}),book.vital_effects.now())
	return true
func _swap_yuan()->bool:
	expire_vitals()
	if yuan_context.is_empty() or int(yuan_reserve.get("hp",0))<=0:return false
	BookGuard.clear_owner(self)
	var recalled=units.hero1
	var had_early=thunder_sorted_round and Followup.ready_release(recalled,round_no)
	var auto_dead=int(recalled.hp)<=0
	# Original release belongs to the charging body, never its reserve; recall
	# relinquishes the local one-opportunity stored charge, not HP or MP.
	Followup.cancel(recalled);Followup.cancel(yuan_reserve)
	Accuracy.note_swap(recalled,yuan_reserve);FrontBack.inherit_position(recalled,yuan_reserve)
	units.hero1=yuan_reserve;yuan_reserve=recalled;yuan_active="hero" if yuan_active=="yuan" else "yuan"
	if had_early and auto_dead:
		# Current action already resolved. Never give the replacement body a
		# previously charged body's priority among still-unacted participants.
		var pending=order.slice(pos+1)
		pending.sort_custom(func(a,b):
			var sa=Followup.initiative(units[a],round_no);var sb=Followup.initiative(units[b],round_no)
			return sa>sb if sa!=sb else str(a)<str(b))
		order=order.slice(0,pos+1)+pending
	return true
func yuan_switch_obstacle()->String:
	if actor!="hero1" or not units.has("hero1") or not thunder_sorted_round or not Followup.ready_release(units.hero1,round_no):return ""
	var base_speed=int(units.hero1.spd)
	for name_ in order.slice(pos+1):
		var v=units[name_]
		if int(v.hp)<=0:continue
		var speed=Followup.initiative(v,round_no)
		if speed>base_speed or (speed==base_speed and str(name_)<"hero1"):
			return "本回合因天雷返蓄气提前。请先释放或防御取消，不能将这次先手交给另一个身体。"
	return ""
func switch_yuanying()->bool:
	# Ordinary free switch preserves HP/MP/status, except the explicitly local
	# charge cannot transfer its damage or an already accelerated turn.
	if actor!="hero1" or result!="" or int(units.hero1.hp)<=0 or yuan_switch_obstacle()!="":return false
	var dropped=Followup.pending(units.hero1)
	if not _swap_yuan():return false
	last_message="元婴参战" if yuan_active=="yuan" else "人物参战"
	if dropped:last_message+=" · 原本体蓄气取消"
	return true
func _check_end():
	# Only one reserve, no repeated resurrection. The existing initiative slot remains.
	if not yuan_context.is_empty() and units.has("hero1") and int(units.hero1.hp)<=0:_swap_yuan()
	var alive_a:=false;var alive_e:=false
	for u in units.values():
		if u.hp<=0:continue
		if u.side=="ally":alive_a=true
		else:alive_e=true
	if not alive_a:result="lose"
	elif not alive_e:result="win"
	if result!="":actor=""
func _advance(e:Array):
	expire_vitals()
	while result=="":
		pos+=1
		if pos>=order.size():
			pos=0;round_no+=1;Traps.expire(self,e)
			# Original next-turn temporary agility; only sort affected round(s).
			# Preserve all old order behavior when nobody used this skill.
			for v in units.values():
				Followup.expire(v,round_no-1);SleepDraught.expire(v,round_no)
			if relief!=null:
				for v in relief.bank.values():SleepDraught.expire(v,round_no)
			var old_thunder=thunder_sorted_round
			thunder_sorted_round=units.values().any(func(x):return Followup.ready_release(x,round_no))
			# Agility effects influence only the next complete initiative round.
			# An expiry or body exchange must not move already acted seats mid-round.
			var treated_speed=units.values().any(func(u):return u.get(Vital.UNIT,{}).has("spd"))
			var recheck_agility=treated_speed or vitality_ordered_speed
			vitality_ordered_speed=treated_speed
			var school_speed_changed=units.values().any(func(x):return x.get(Accuracy.DIRTY,false))
			if thunder_sorted_round or old_thunder or recheck_agility or school_speed_changed or (relief!=null and relief.change_round==round_no-1):
				order.sort_custom(func(a,b):
					var sa=Followup.initiative(units[a],round_no);var sb=Followup.initiative(units[b],round_no)
					return sa>sb if sa!=sb else str(a)<str(b))
			for v in units.values():v.erase(Accuracy.DIRTY)
		if round_no>_v.max_rounds:result="lose";actor="";break
		actor=order[pos];var u:Dictionary=units[actor];ActiveProtect.enter(self,u)
		if u.hp<=0:continue
		if relief!=null and actor=="pet1" and relief.change_round==round_no:continue
		u.guard=false
		Traps.thaw(self,e,u)
		if u.bleed>0:
			u.bleed-=1
			var loss:=mini(u.hp,BatchEffects.reduce(u,core_reduce_damage(u,PetArt.incoming(u,int(u.bleed_power))),"periodic"));u.hp-=loss
			_ev(e,"bleed",u.get("bleed_from",""),u.id,"6101360",loss)
			if u.hp<=0:
				_defeat(e,str(u.get("bleed_from","")),u,"6101360")
				if relief!=null:relief.promote(self,e)
				_check_end();continue
		if ImmortalDamage.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue
		if Injury.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue # lethal periodic wound ends this actor turn, even on immediate revival
		if StarBite.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue
		if PetVenom.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue
		if BatchEffects.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue
		if Poison.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue # lethal toxins cannot grant a bonus turn to an immediately revived body
		if Advanced.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue # actual lethal advanced DOT skips even if Core revives
		if Traps.tick(self,e,u):
			if relief!=null:relief.promote(self,e)
			_check_end();continue # lethal trap tick consumes this opportunity, even on revival
		Core.tick(self,e,u)
		Recovery.tick(self,e,u)
		var new_control=SchoolControl.advance_control(self,e,u)
		var sleep_skill=TrioBranch.sleep_id(u);var sleep_proof=TrioBranch.sleep_state_proof(u).duplicate(true)
		var shura_sleeping=TrioBranch.on_turn(self,e,u)
		var stunned=int(u.get("pet_stun",0))>0
		var stun_proof=u.get("pet_stun_proof",{}).duplicate(true)
		if stunned:
			u.pet_stun=int(u.pet_stun)-1
			if int(u.pet_stun)==0:u.erase("pet_stun_proof")
		if u.get("fatigue_phase",0)>0:
			if u.fatigue_phase==2:
				u.fatigue_phase=1;u.sleep=maxi(0,u.sleep-1);u.bind=maxi(0,u.bind-1)
				Followup.on_control(self,e,u)
				_ev(e,"skip",actor,actor,"600008");_age(u);continue
			u.fatigue_phase=0;u.fatigue_pct=0
		if stunned:
			Followup.on_control(self,e,u)
			u.sleep=maxi(0,u.sleep-1);u.bind=maxi(0,u.bind-1)
			var stun_id=str(stun_proof.get("skill","6101342"))
			_ev(e,"skip",actor,actor,stun_id)
			if not stun_proof.is_empty():e[-1].merge({"rank":stun_proof.rank,"active_skill":stun_id,"status_source_id":stun_proof.source_id,"status_source_body":stun_proof.source_body,"status_source_pet_uid":stun_proof.source_pet_uid,"target_body":u.source_appearance},true)
			_age(u);continue
		if shura_sleeping:
			Followup.on_control(self,e,u)
			u.sleep=maxi(0,u.sleep-1);u.bind=maxi(0,u.bind-1);_ev(e,"skip",actor,actor,sleep_skill);e[-1].merge({"rank":int(sleep_proof.get("rank",1)),"active_skill":sleep_skill,"status_source_id":str(sleep_proof.get("source_id","")),"status_source_body":str(sleep_proof.get("source_body",""))},true);_age(u);continue
		if u.sleep>0 or u.bind>0:
			Followup.on_control(self,e,u)
			u.sleep=maxi(0,u.sleep-1);u.bind=maxi(0,u.bind-1);_ev(e,"skip",actor,actor,"control");_age(u);continue
		var active_stone=SchoolControl.active_id(new_control,"stone")
		var active_confuse=SchoolControl.active_id(new_control,"confusion")
		if active_stone!="":
			Followup.on_control(self,e,u);_ev(e,"skip",actor,actor,active_stone);var proof=new_control[active_stone];e[-1].merge({"rank":int(proof.get("rank",1)),"active_skill":active_stone,"status_source_id":str(proof.get("source_id","")),"status_source_body":str(proof.get("source_body",""))},true);_age(u);continue
		if active_confuse!="":
			Followup.on_control(self,e,u);SchoolControl.forced_attack(self,e,u,new_control[active_confuse],active_confuse);_age(u)
			PetThorns.flush(self,e)
			if relief!=null:relief.promote(self,e)
			_check_end();continue
		break
func _age(u,fresh_array:int=0,fresh_demon:bool=false,fresh_fortitude:bool=false,fresh_batch:String=""):
	# Other consumed actions (medicine, summon) already call this hook.
	Followup.expire(u,round_no)
	Support.age(u)
	BatchEffects.age(u,fresh_batch)
	CapLayer.age(u,PetFortitude.ID if fresh_fortitude else "")
	Accuracy.age(u)
	Dual.age(u)
	ImmortalDemon.age(u,fresh_demon)
	if int(u.get("hg_turns",0))>0:u.hg_turns-=1
	Disarm.age(u)
	if int(u.get("penglai_guardians",0))>0:u.penglai_guardians=maxi(0,int(u.penglai_guardians)-1)
	u.weak=maxi(0,int(u.weak)-1);Arrays.age(u,fresh_array)
func _err(message:String)->Dictionary:return {"ok":false,"message":message,"events":[],"result":result}
func finish_ground_action(e:Array,u:Dictionary,msg:String)->Dictionary:
	_age(u);last_message=msg
	PetThorns.flush(self,e)
	if relief!=null:relief.promote(self,e)
	_check_end()
	if result=="":_advance(e)
	if result!="":_ev(e,"end","","","",0)
	return {"ok":true,"events":e,"result":result,"message":last_message}
func act(id:String,target:String)->Dictionary:
	expire_vitals()
	if not result.is_empty() or not units.has(actor):return _err("战斗未开始或已经结束。")
	if id==BookGuard.ID:return BookGuard.command(self,target)
	if id==Weapons.ID:
		if target!="hero1" or not Weapons.can(self):return _err("本人的第二武器位不可切换。")
		if weapon_pair.cost=="consume_turn" and Followup.ready_release(units.hero1,round_no):
			var pre:Array=[];Followup.abandon(self,pre,units.hero1,"改用换兵器，蓄气取消");var q=Weapons.perform(self);q.events=pre+q.events;return q
		return Weapons.perform(self)
	if id==FrontBack.ID:
		if target!="pet1" or not FrontBack.can(self):return _err("本人或当前出战主将不能换位。")
		if frontback_opts.cost=="consume_turn" and Followup.ready_release(units.hero1,round_no):
			var pre:Array=[];Followup.abandon(self,pre,units.hero1,"改用换位，蓄气取消");var swapped=FrontBack.install(self);swapped.events=pre+swapped.events;return swapped
		return FrontBack.install(self)
	if id==ActiveProtect.ID and ActiveProtect.stale_offer(self,target):
		protect_offer={}
		var foes=targets("attack")
		if foes.is_empty():return _err("原保护对象不在场，且没有合法普攻目标。")
		var origin=actor;var reply=act("attack",str(foes[0]))
		if reply.ok:reply.events.push_front({"kind":"protect_fallback","actor":origin,"target":str(foes[0]),"intended_target":target,"skill":ActiveProtect.ID,"amount":0})
		return reply
	var legal:=targets(id)
	if legal.is_empty() or not target in legal:return _err("技能或目标不合法。")
	var u:Dictionary=units[actor];var sk:=_skill(id)
	if u.mp<sk.cost:return _err("法力不足。")
	if Batch.dispatch(id,sk) and Batch.chosen(self,u,target,sk).is_empty():return _err("原神技实际对象/站位不符，未耗法力。")
	var e:Array=[]
	if id in Traps.IDS:
		if not Traps.place(self,e,u,target,sk):return _err("原陷阱或地格已不可用。")
		GP.recover(self,e,u) # real voluntary accepted ground placement, not a trap interruption
		return finish_ground_action(e,u,str(u.name)+" · 真实空格摆放"+str(sk.name))
	var v:Dictionary=units[target];var who:String=u.name
	if id=="attack" and Traps.approach(self,e,u,v):
		if u.has(Traps.FROZEN):Followup.on_control(self,e,u)
		return finish_ground_action(e,u,str(u.name)+" · 踩陷阱，普通攻击中断。")
	if id=="attack" and RowSkills.before_attack(self,e,u,v):
		return finish_ground_action(e,u,str(u.name)+" · 先发制人已中断旧攻击。")
	var intended:Dictionary=v;var active_order:Dictionary={}
	if id=="attack":
		active_order=ActiveProtect.intercept(self,e,u,v)
		if not active_order.is_empty():v=active_order.by
	var cost:int=sk.cost
	var fresh_support=false;var fresh_limits=false;var fresh_accuracy=false;var fresh_compound=false;var fresh_array=0;var fresh_demon=false;var fresh_fortitude=false;var fresh_batch=""
	if id!="400020" and Followup.ready_release(u,round_no):Followup.abandon(self,e,u,"改用其他行动，蓄气取消")
	u.mp-=cost;_ev(e,"cast",u.id,v.id,id,cost)
	if not active_order.is_empty():e[-1].intended_target=intended.id;e[-1].actual_target=v.id
	if GP.binds(id,sk):
		if not GP.spend(self,e,u,sk):u.mp+=cost;return _err("本场实际神力或原术不符。")
		e[-1].target_count=mini(int(sk.targets),legal.size())
	if id==GhostRev.ID:e[-1].merge({"source_body":u.source_appearance,"target_body":v.source_appearance,"target_type":v.source_type,"target_pet_uid":v.assist_uid,"source_pet_id":v.source_pet_id})
	if id in ["200000","200001","200115","300000","300001"]:e[-1].source_body=u.source_appearance;e[-1].target_body=v.source_appearance
	if id=="400020":Followup.cast_meta(e[-1],u,v,sk)
	if sk.has("route_proof"):
		e[-1].rank=sk.rank;e[-1].source_route=sk.route_proof.duplicate(true)
		if sk.get("kind") in ["core_heal","core_revive_active","core_cleanse"]:e[-1].core_source_type=u.source_type;e[-1].core_actor_appearance=u.source_appearance
		if id in ["400027","400001"]:e[-1].source_body=str(u.source_appearance)
	if id==Sword.ID and sk.get("learned_sword",false):e[-1].learned_sword=true;e[-1].source_camera=sk.source_camera.duplicate(true)
	if PetArt.DEFINITIONS.has(id):e[-1].rank=int(sk.get("level",1))
	if id in ["200022","200005"]:
		e[-1].rank=int(sk.get("rank",1));e[-1].presentation_rank=int(sk.get("presentation_rank",1))
		if e[-1].rank>=3:
			for field in ["source_groups","source_actions","source_sounds"]:e[-1][field]=sk.get(field,{}).duplicate()
	var dispatch_id="owned_divine_batch_strike" if id in BatchC.STRIKES+BatchC.SUPPORT and Batch.dispatch(id,sk) else id
	match dispatch_id:
		"owned_divine_batch_strike":fresh_batch=Batch.cast(self,e,u,target,sk)
		"6197174","6197175":DaoControl.cast(self,e,u,v,sk)
		"6197192","6297192":Core.heal(self,e,u,v,sk)
		"6197191","6197196":Core.cast_recovery(self,e,u,v,sk)
		"6101374","6101342":PetArt.cast(self,e,u,v,id,legal,sk)
		"6101362":PetVenom.cast(self,e,u,target,sk)
		"6101363":fresh_fortitude=PetFortitude.cast(self,e,u,sk)
		"6101365","6101361","6101354","6101359","6101380","6101358":fresh_batch=Batch.cast(self,e,u,target,sk)
		"6100178","6200178":StarBite.cast(self,e,u,v,sk)
		"protect":ActiveProtect.install(self,e,u,v)
		"defend":u.guard=true;u.mp=mini(u.max_mp,u.mp+_v.guard_mana);_ev(e,"guard",u.id,u.id,id)
		"200022","200005":
			# Local formation adjacency, not the original client’s tile footprint.
			var lineup=["hero1","hero2","pet1","pet2"];var center=lineup.find(FrontBack.slot(units[target]))
			legal.sort_custom(func(a,b):
				var ia=lineup.find(FrontBack.slot(units[a]));var ib=lineup.find(FrontBack.slot(units[b]))
				return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
			for uid in legal.slice(0,mini(legal.size(),int(sk.targets))):
				var patient:Dictionary=units[uid]
				if id=="200022":
					var raw=roundi(int(patient.max_hp)*float(sk.percent)*.01)
					var restored=CivilOffice.heal_amount(u,patient,raw)
					var added=maxi(0,restored-mini(int(patient.max_hp)-int(patient.hp),raw))
					patient.hp+=restored;_ev(e,"heal",u.id,uid,id,restored)
					if added>0:e[-1].office_heal_bonus=added;e[-1].office_role="112"
				else:
					patient.penglai_guardians=int(sk.get("turns",2));patient.penglai_guardians_pct=int(sk.percent);_ev(e,"buff",u.id,uid,id,patient.penglai_guardians);e[-1].stat="damage";e[-1].percent=int(sk.percent)
		"100705","100706","100740","100741","100022","100023","100024","100025":
			fresh_array=Arrays.cast(self,e,u,target,legal,sk)
			if u.id=="hero1" and _school_rows.has("100708"):
				formation_used=true
				if _school_rows.has(AdvancedLessons.MONEY):money_formation_used=true
		"100001":
			if u.id=="hero1" and _school_rows.has("100708"):
				formation_used=true
				if u.source_type!="yuan" and _school_rows.has(AdvancedLessons.MONEY):money_formation_used=true
			for uid in legal:
				Arrays.clear(units[uid])
				if sk.has("percent"):units[uid].formation_rate=.01*int(sk.percent)
				else:units[uid].erase("formation_rate")
				units[uid].formation=_v.formation_turns;_ev(e,"buff",u.id,uid,id,_v.formation_turns)
		"300526","300026":TrioBranch.apply_sleep(self,e,u,sk,target,legal,id)
		"300027","300028","300075","300076":SchoolControl.cast(self,e,u,id,target,legal,sk)
		"200020","200007","300067":fresh_support=Support.cast(self,e,u,id,target,legal,sk)
		"300078":GhostRev.cast(self,e,u,v,sk)
		"200032","200024","200012","200083":Recovery.cast(self,e,u,v,id,sk)
		"100007","600007","500052":Assist.cast(self,e,u,id,target,legal,sk)
		"400032":RowSkills.hurricane(self,e,u,target,legal,sk)
		"600006":Immortal.cast(self,e,u,target,legal,sk)
		"400040","500055":ImmortalStrikes.cast(self,e,u,v,sk)
		"400041","500056":ImmortalDamage.cast(self,e,u,v,sk)
		"100027":HeavenCut.cast(self,e,u,v,sk)
		"600004":fresh_demon=ImmortalDemon.cast(self,e,u,sk)
		"300101","300102","300103","200113","200114":fresh_compound=ImmortalCompound.cast(self,e,u,target,legal,sk)
		"200640":PenglaiOffense.cast(self,e,u,target,legal,sk)
		"400001","600003":Injury.cast(self,e,u,v,id,sk)
		"300072","300042":Poison.cast(self,e,u,id,target,legal,sk)
		"300043","500006":Advanced.cast(self,e,u,id,target,legal,sk)
		"200000","200001","300000","300001","200115":fresh_limits=Limits.cast(self,e,u,id,target,legal,sk)
		"200009","200010","200011","300009","300010","300011":fresh_accuracy=AccuracySkills.cast(self,e,u,id,target,legal,sk)
		"400020":
			if sk.phase=="release":Followup.release(self,e,u,v)
			else:Followup.begin(self,e,u,sk)
		"400306","400304":ControlFollowups.strike(self,e,u,v,id,sk)
		"400027","501003":
			# One full source percentage, not the original animation beat count.
			var raw=_damage(u,v,1.);var start_hit=e.size()
			_apply(e,u,v,id,maxi(1,roundi(raw*int(sk.percent)*.01)))
			if id=="400027":RowSkills.annotate(e,start_hit,u,v,id,sk)
		"300005":Disarm.cast(self,e,u,target,legal,sk)
		"300012":GhostCurse.cast(self,e,u,target,legal,sk)
		"100701","600005","400028","501001","300054":
			var picks=[target]
			for uid in legal:
				if uid!=target and picks.size()<int(sk.get("targets",2)):picks.append(uid)
			if id=="300054":
				e[-1].merge(RowSkills.body_metadata(u,v,sk),true)
				e[-1].merge({"wind_targets":picks.duplicate(),"target_count":picks.size()},true)
			for uid in picks:
				var foe:Dictionary=units[uid]
				var ratio=.01*int(sk.percent) if sk.has("percent") else (.55 if id=="400028" else .50)
				var from=e.size()
				_apply(e,u,foe,id,maxi(1,roundi(ratio*_damage(u,foe,1.))))
				if id=="300054":RowSkills.annotate(e,from,u,foe,id,sk)
		"600008":
			var lost=life_cost(u,sk);u.hp-=lost;_ev(e,"self_cost",u.id,u.id,id,lost)
			for i in 3:
				if v.hp<=0:break
				_apply(e,u,v,id,maxi(1,floori(.01*int(sk.get("percent",67))*_damage(u,v,1.))))
			u.fatigue_phase=2;u.fatigue_pct=int(sk.get("fatigue_extra_pct",20))
			_ev(e,"fatigue",u.id,u.id,id,1);e[-1].percent=u.fatigue_pct
		"300077":
			if not ResistBridge.school_negative(self,e,u,v,id):v.weak=_v.weak_turns;_ev(e,"weaken",u.id,target,id,_v.weak_turns)
		"6101364":
			if sk.get("kind")=="owned_divine_heal":PetSpring.cast(self,e,u,target,sk)
			else:
				legal.erase(target)
				legal.sort_custom(func(a,b):return float(units[a].hp)/units[a].max_hp<float(units[b].hp)/units[b].max_hp)
				var patients=[target]
				if not legal.is_empty():patients.append(legal[0])
				for uid in patients:
					var patient=units[uid];var got:=mini(patient.max_hp-patient.hp,BatchEffects.heal(patient,roundi(patient.max_hp*_v.heal_rate)))
					patient.hp+=got;_ev(e,"heal",u.id,uid,id,got)
		"6100321":
			if rng.randf()<_v.bind_chance:
				if not ResistBridge.school_negative(self,e,u,v,id):v.bind=_v.cc_turns;_ev(e,"bind",u.id,v.id,id,v.bind)
			else:_ev(e,"resist",u.id,v.id,id,0)
		"100008":
			var paid_area=BookGuard.area(self,u,legal)
			for uid in legal:
				var enemy=units[uid];var sum_d:=clampi(roundi(enemy.max_hp*_v.hp_wave_ratio),_v.hp_wave_min,_v.hp_wave_max)
				if enemy.guard:sum_d=roundi(sum_d*_v.guard_factor)
				_apply(e,u,enemy,id,sum_d,int(sk.hits),{},paid_area)
		"100003":
			if sk.get("learned_sword",false):Sword.cast(self,e,u,v,sk)
			else:_apply(e,u,v,id,_damage(u,v,_v.sword_power),int(sk.get("hits",1)))
		_:
			var ratio:=1.0
			match id:
				"6100003":ratio=_v.comet_power
				"6102319":ratio=_v.strike_power
				"6100320":ratio=_v.clone_power
				"6101173":ratio=_v.sleep_power
				"6101360":ratio=_v.bite_power
			var guard_proof=HiddenGuard.attempt(u,v) if id=="attack" else {}
			var dmg:=_damage(u,v,ratio,guard_proof)
			var old_hp:int=v.hp
			var first_hit=e.size()
			var landed=_apply(e,u,v,id,dmg,int(sk.get("hits",1)),active_order,{},id=="attack")
			ActiveProtect.finish(self,active_order,landed)
			if id=="attack":
				if landed:HiddenGuard.tag(e,first_hit,guard_proof)
				u.mp=mini(u.max_mp,u.mp+_v.basic_mana)
				if landed and u.hp>0 and old_hp>v.hp:book.native_traits.after_basic(self,e,u,v,dmg)
				if landed and u.hp>0 and u.has("learned_pet_double_strike"):preload("res://game/pet_book_double_strike.gd").after_basic(self,e,u,v,first_hit)
				if landed:
					var answered=DaoReflect.owns_action(e,u,v) or (v.has("earned_dao_counter") and preload("res://game/pet_core_counter.gd").answer(self,e,u,v,first_hit))
					if not answered and v.has(preload("res://game/pet_book_counter.gd").FLAG):answered=preload("res://game/pet_book_counter.gd").after_basic(self,e,u,v,first_hit)
					if not answered:Counter.after_basic(self,e,u,v,first_hit)
			if id=="6100320" and rng.randf()<_v.clone_chance:
				for _i in 2:
					if v.hp>0:_apply(e,u,v,id,_damage(u,v,ratio))
			if landed and id=="6101173" and v.hp>0 and not e.any(func(ev):return ev.kind=="revive" and ev.target==v.id) and rng.randf()<_v.sleep_chance:
				if not ResistBridge.resists(self,e,u,v,id,"sleep"):v.sleep=_v.cc_turns;_ev(e,"sleep",u.id,v.id,id,v.sleep)
			if landed and id=="6101360" and v.hp>0 and not e.any(func(ev):return ev.kind=="revive" and ev.target==v.id) and not ResistBridge.school_negative(self,e,u,v,id):StarBite.clear_if_legacy(v);v.bleed=_v.bleed_turns;v.bleed_power=maxi(1,roundi((old_hp-v.hp)*_v.bleed_ratio));v.bleed_from=u.id;_ev(e,"bleed_apply",u.id,v.id,id,v.bleed)
	# Buff age is by recipient turns. Do not immediately age a freshly self-cast formation.
	var old_formation=int(u.formation);var fresh_guardians=id=="200005" and e.any(func(x):return x.kind=="buff" and x.target==u.id)
	_age(u,fresh_array,fresh_demon,fresh_fortitude,fresh_batch)
	GP.recover(self,e,u)
	if id=="100001":u.formation=old_formation
	if fresh_guardians:u.penglai_guardians=int(sk.get("turns",2))
	if fresh_compound:
		var st=Support.state(u,id)
		if not st.is_empty():st.turns=int(sk.turns)
	if fresh_accuracy:
		var stat_state=Accuracy.state(u,id)
		if not stat_state.is_empty():stat_state.turns=int(sk.turns)
	if fresh_limits:
		var limit_state=Support.state(u,id)
		if not limit_state.is_empty():limit_state.turns=int(sk.turns)
	if fresh_support and id=="200007":
		var status=Support.state(u,id)
		if not status.is_empty():status.turns=int(sk.turns)
	PetThorns.flush(self,e)
	last_message=who+" · "+str(sk.name)+" → "+v.name
	for effect in e:
		if effect.has("local_guard_break"):last_message+=" · 本机防御破坏（仅基础防御动作倍率）"
		if effect.kind=="local_wood_guard":last_message+=" · 单机木甲抵消"+str(effect.amount)+"点"
		if local_boss_armor_pct>0 and effect.kind=="defeat" and effect.target=="enemy2":last_message+=" · 护卫倒下，木甲解除"
		if effect.kind=="book_guard_transfer":last_message+=" · 兽诀忠心护主："+str(effect.amount)+"，主人溢伤"+str(effect.owner_overflow)
		if effect.kind=="book_guard_area_immunity":last_message+=" · 护主宠不重复承受这次群攻"
		if effect.kind=="active_interpose" and units.has(effect.actor) and units.has(effect.target):last_message+=" · "+str(units[effect.actor].name)+"为"+str(units[effect.target].name)+"挡下普攻"
		if effect.kind=="native_cover" and units.has(effect.actor):last_message+=" · "+str(units[effect.actor].name)+"护主分担"+str(effect.amount)+"点"
		if effect.kind=="native_splash" and units.has(effect.target):last_message+=" · 伤及无辜 → "+str(units[effect.target].name)
		if effect.kind=="damage" and effect.skill==PetThorns.ID and effect.get("phase")=="thorns_reflected":last_message+=" · 荆棘反伤 "+str(effect.amount)
	if relief!=null:relief.promote(self,e)
	_check_end()
	if result=="":_advance(e)
	if result!="":_ev(e,"end","","","",0)
	return {"ok":true,"message":last_message,"events":e,"result":result}
func auto_step()->Dictionary:
	expire_vitals()
	if not result.is_empty() or not units.has(actor):return _err("当前不可行动。")
	var custom=AutoOrders.selected(self)
	if not custom.is_empty():return act(custom.skill,custom.target)
	var u:Dictionary=units[actor]
	var templ:=str(u.get("auto_template",actor))
	var priority:Array=book.encounter.player_auto.get(templ,book.encounter.enemy_auto.get(templ,["attack"]))
	if actor=="hero1" and "100001" in _school_rows:
		priority=["100001","attack"] if int(u.formation)<=0 else ["100701","attack"]
		if "100003" in _school_rows and targets("100003").size()==1:priority.push_front("100003")
		if "100007" in _school_rows and int(u.formation)>0 and targets("100007").size()>2:priority.push_front("100007")
	elif actor=="hero1" and "600008" in _school_rows:
		priority=["600005","600008","attack"] if targets("600005").size()>1 else ["600008","600005","attack"]
		if "600007" in _school_rows and targets("600007").size()>3 and _skill("600007").targets>2:priority.push_front("600007")
		# Persistent scarce GP is not auto-spent by the generic policy.
		# A user may intentionally select it in AutoOrders or manual action.
	elif actor=="hero1" and ("300005" in _school_rows or "300526" in _school_rows or "300054" in _school_rows):
		var fresh=targets("300005").any(func(x):return not Disarm.active(units[x]))
		var sleep_fresh=targets("300526").any(func(x):return int(units[x].get("shura_sleep",0))==0)
		priority=[]
		if "300012" in _school_rows and units.values().any(func(x):return not GhostCurse.actual_ghost(x).is_empty()) and targets("300012").any(func(k):return GhostCurse.state(units[k]).is_empty()):priority.append("300012")
		if fresh:priority.append("300005")
		if sleep_fresh:priority.append("300526")
		if targets("300067").any(func(x):return Support.state(units[x],"300067").is_empty()):priority.append("300067")
		if targets("300043").size()>1 and targets("300043").any(func(x):return Support.state(units[x],"300043").is_empty()):priority.append("300043")
		if targets("300054").size()>1:priority.append("300054")
		priority.append("attack")
	elif actor=="hero1" and "400028" in _school_rows:
		priority=["400028","400027","attack"] if targets("400028").size()>1 else ["400027","400028","attack"]
		# Only prefer a status-enhanced strike when a valid living target
		# actually has that condition; ordinary baseline priority remains.
		if "400306" in _school_rows and targets("400306").any(func(x):return ControlFollowups.condition_met(units[x],"sleep")):priority.push_front("400306")
		if "400304" in _school_rows and targets("400304").any(func(x):return ControlFollowups.condition_met(units[x],"stone")):priority.push_front("400304")
		if Followup.ready_release(u,round_no):priority.push_front("400020")
		elif "400020" in _school_rows and targets("400027").size()==1:
			var foe=units[targets("400027")[0]]
			if foe.hp>foe.max_hp*.5:priority.push_front("400020")
	elif actor=="hero1" and "501001" in _school_rows:
		priority=["501001","501003","attack"] if targets("501001").size()>1 else ["501003","501001","attack"]
		if "500006" in _school_rows and targets("500006").size()==1 and targets("500006").any(func(x):return Support.state(units[x],"500006").is_empty()):priority.push_front("500006")
		if "500052" in _school_rows and targets("500052").size()>3 and _skill("500052").targets>2:priority.push_front("500052")
	if actor=="hero1" and "200640" in _school_rows:priority=["200640"]+priority
	if actor=="hero1" and "200007" in _school_rows and targets("200007").any(func(x):return Support.state(units[x],"200007").is_empty()):
		priority=["200007"]+priority
	if actor=="hero1" and "200020" in _school_rows and targets("200020").any(func(x):return units[x].hp<.65*units[x].max_hp):
		priority=["200020"]+priority
	if actor=="hero1" and "200024" in _school_rows and targets("200024").any(func(x):return units[x].hp<.60*units[x].max_hp and Support.state(units[x],"200024").is_empty()):
		priority=["200024"]+priority
	if actor=="hero1" and "200012" in _school_rows and targets("200012").any(func(x):return not Recovery.removable(units[x],_school_rows["200012"].cleanse_bleed).is_empty()):
		priority=["200012"]+priority
	if actor=="hero1" and not targets(GhostRev.ID).is_empty():priority=[GhostRev.ID]+priority
	if actor=="hero1" and not targets("200032").is_empty():priority=["200032"]+priority
	if templ in ["tamed_local_100110","tamed_local_401800"]:priority=[Tamed.SKILL,"attack"]
	if templ=="hatched_catalog":priority=([Tamed.SKILL,"attack"] if Tamed.SKILL in u.skills else ["attack"])
	if u.has(PetSpring.KEY) and PetSpring.ID in u.skills and PetSpring.stamp_ok(u,_skill(PetSpring.ID)):priority=[PetSpring.ID]+priority.filter(func(code):return code!=PetSpring.ID)
	if u.has(PetVenom.KEY) and PetVenom.ID in u.skills and PetVenom.stamp_ok(u,_skill(PetVenom.ID)) and targets(PetVenom.ID).any(func(k):return PetVenom.state(units[k]).is_empty()):priority=[PetVenom.ID]+priority.filter(func(code):return code!=PetVenom.ID)
	if u.has(BatchC.KEY):
		var code=str(u[BatchC.KEY].get("id",""))
		if code in BatchC.IDS and Batch.stamp_ok(u,_skill(code)):priority=[code]+priority.filter(func(k):return k!=code)
	var heal_threshold=int(u.get("core_auto_heal",0))
	if heal_threshold>0:
		var raised=targets("6197191")
		if not raised.is_empty() and u.mp>=int(_skill("6197191").cost):return act("6197191",raised[0])
		var cleanse_pool=targets("6197196")
		if not cleanse_pool.is_empty() and u.mp>=int(_skill("6197196").cost):
			for uid in cleanse_pool:
				if not Recovery.removable(units[uid],true).is_empty():return act("6197196",uid)
		for code in ["6197192","6297192"]:
			var pool=targets(code)
			if not pool.is_empty() and int(_skill(code).cost)<=int(u.mp):
				pool.sort_custom(func(a,b):return float(units[a].hp)/units[a].max_hp<float(units[b].hp)/units[b].max_hp)
				if float(units[pool[0]].hp)/units[pool[0]].max_hp<heal_threshold*.01:return act(code,pool[0])
	for id in priority:
		var sk:=_skill(id);var pool=targets(id)
		if id==PetVenom.ID:pool=pool.filter(func(k):return PetVenom.state(units[k]).is_empty())
		if id in BatchC.POSITIVE+[BatchC.WOUND]:pool=pool.filter(func(k):return BatchEffects.state(units[k],id).is_empty())
		if id==BatchC.PURIFY and Batch.dispatch(id,sk):pool=pool.filter(func(k):return not preload("res://game/pet_batch_dispel.gd").removable(units[k]).is_empty())
		if id==BatchC.MANA_RESTORE and Batch.dispatch(id,sk):pool=pool.filter(func(k):return units[k].mp<units[k].max_mp)
		if id==BatchC.MANA_DRAIN and Batch.dispatch(id,sk):pool=pool.filter(func(k):return units[k].mp>0)
		if id==BatchC.CLEANSE:pool=pool.filter(func(k):return not Recovery.removable(units[k],true).is_empty())
		if id in ["400306","400304"]:pool=pool.filter(func(x):return ControlFollowups.condition_met(units[x],sk.condition))
		if id in ["200007","300067","200024"]:pool=pool.filter(func(x):return Support.state(units[x],id).is_empty())
		if id=="200012":pool=pool.filter(func(x):return not Recovery.removable(units[x],sk.cleanse_bleed).is_empty())
		if id=="attack" and pool.is_empty() and Obst.can_strike(self):return Obst.strike(self,Obst.token(self))
		if pool.is_empty() or sk.cost>u.mp:continue
		pool.sort_custom(func(a,b):return float(units[a].hp)/units[a].max_hp<float(units[b].hp)/units[b].max_hp)
		if id=="6101364" and float(units[pool[0]].hp)/units[pool[0]].max_hp>.80:continue
		return act(id,pool[0])
	return _err("无可执行自动指令。")
