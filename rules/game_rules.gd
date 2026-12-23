extends Resource
## 本地回合、奖励、幻化规则。默认资源可在 Godot Inspector 编辑。
## 仅在副宠该项更高时的吸收比例；用户确认75%；历史资料指初始属性，应用到战斗面板是单机适配
@export_range(0,1,0.01) var fusion_rate: float = 0.75
## 正差×比例；或剩余差额递减的折减曲线；单机推断：用户未指定公式
@export_enum("difference", "diminishing") var fusion_formula: String = "difference"
## 整数舍入；单机补充
@export_enum("floor", "nearest", "ceil") var fusion_rounding: String = "floor"
## 折减曲线尺度；单机补充
@export_range(1,100000,1) var fusion_curve_scale: int = 100
## 确认后消耗副宠；单机补充
@export var fusion_consume: bool = true
## 底伤扣除防御系数；单机补充
@export_range(0.0,1.5,0.01) var defense_weight: float = 0.38
## 暴击概率；单机补充
@export_range(0,1,0.01) var crit_chance: float = 0.1
## 暴击伤害倍率；单机补充
@export_range(1,5,0.01) var crit_multiplier: float = 1.5
## 随机浮动幅度；单机补充
@export_range(0,0.5,0.01) var damage_variation: float = 0.04
## 防御姿态受伤倍率；单机补充
@export_range(0,1,0.01) var guard_factor: float = 0.5
## 普攻回蓝；单机补充
@export_range(0,1000,1) var basic_mana: int = 60
## 防御回蓝；单机补充
@export_range(0,2000,1) var guard_mana: int = 160
## 基础最大法力池倍率，不修改原技能消耗；单机补充
@export_range(0.25,20,0.01) var mana_pool_scale: float = 4.0
## 彗星乱舞无原表明确倍率，演示默认115%；单机补充
@export_range(0.1,5,0.01) var comet_power: float = 1.15
## 飞仙剑阵本地持续行动数；单机补充
@export_range(1,12,1) var formation_turns: int = 3
## 飞仙剑阵1级增伤/受伤；来源 MagicExplain[100001] Lv1
@export_range(0,1,0.01) var formation_bonus: float = 0.02
## 御剑术总倍率，三段均分；来源 MagicExplain[100003] Lv1；分段是单机决定
@export_range(0.1,5,0.01) var sword_power: float = 1.05
## 剑气千秋按总生命比例；来源 MagicExplain[100008] Lv1
@export_range(0.001,1,0.01) var hp_wave_ratio: float = 0.02
## 剑气千秋单目标下限；来源 MagicExplain[100008] Lv1
@export_range(0,100000,1) var hp_wave_min: int = 100
## 剑气千秋单目标上限；来源 MagicExplain[100008] Lv1
@export_range(1,100000,1) var hp_wave_max: int = 1000
## 催眠概率；来源 MagicExplain[6101173] Lv1
@export_range(0,1,0.01) var sleep_chance: float = 0.25
## 束缚概率；来源 MagicExplain[6100321] Lv1
@export_range(0,1,0.01) var bind_chance: float = 0.25
## 春风拂体恢复比例；来源 MagicExplain[6101364] Lv1；以上限作基数是单机决定
@export_range(0,1,0.01) var heal_rate: float = 0.15
## 血煞易伤比例；来源 MagicExplain[300077] Lv1
@export_range(0,3,0.01) var weak_bonus: float = 0.1
## 血煞持续；来源 MagicExplain[300077] Lv1
@export_range(1,12,1) var weak_turns: int = 3
## 分身追加概率；来源 MagicExplain[6100320] Lv1
@export_range(0,1,0.01) var clone_chance: float = 0.15
## 分身伤害倍率；来源 MagicExplain[6100320] Lv1
@export_range(0,5,0.01) var clone_power: float = 0.98
## 强力打击倍率；来源 MagicExplain[6102319] Lv1
@export_range(0.1,5,0.01) var strike_power: float = 1.05
## 催眠倍率；来源 MagicExplain[6101173] Lv1
@export_range(0,5,0.01) var sleep_power: float = 0.5
## 催眠/束缚跳过行动轮数；来源 MagicExplain[6101173/6100321]，行动扣减时点单机决定
@export_range(1,12,1) var cc_turns: int = 3
## 绝命撕咬倍率；来源 MagicExplain[6101360] Lv1
@export_range(0.1,5,0.01) var bite_power: float = 1.2
## 每次流血比例；来源 MagicExplain[6101360] Lv1
@export_range(0,1,0.01) var bleed_ratio: float = 0.15
## 流血轮数；来源 MagicExplain[6101360] Lv1
@export_range(1,12,1) var bleed_turns: int = 2
## 每次胜利金币；单机补充
@export_range(0,99999,1) var reward_gold: int = 72
## 每次胜利角色经验；单机补充
@export_range(0,99999,1) var reward_xp: int = 45
## 每次胜利出阵幻兽经验；单机补充
@export_range(0,99999,1) var pet_xp: int = 40
## 官网：宠物高过主人5级即停战斗经验。适用于冒险档；旧/体验保留教学收益。
## 单机在结算前的人物等级核对，合法配置可明确调整。
@export_range(1,10,1) var adventure_pet_xp_stop_lead: int = 5
## 角色升一级经验；单机补充
@export_range(1,10000,1) var level_xp: int = 100
## 新冒险角色可显式选择依据客户端经验表第2字段解释的单机曲线；旧档不切换
@export_enum("flat", "interpreted_source") var initial_xp_curve: String = "flat"
@export_range(1,10000,1) var source_xp_numerator: int = 1
@export_range(1,10000,1) var source_xp_denominator: int = 20
## 幻兽升一级经验；单机补充
@export_range(1,10000,1) var pet_level_xp: int = 80
## 升一级加攻击；单机补充
@export_range(0,300,1) var pet_growth_atk: int = 3
## 升一级加生命；单机补充
@export_range(0,3000,1) var pet_growth_hp: int = 18
## 确定掉落；来源物品ID，发放为单机决定；单机补充
@export_enum("110010", "111010") var reward_item: String = "110010"
## 胜利时若无副宠补发一只；单机补充
@export var reward_feed: bool = true
## 初始角色等级；单机补充
@export_range(1,100,1) var hero_initial_level: int = 13
## 回合上限判负；单机补充
@export_range(1,300,1) var max_rounds: int = 60

@export_group("装备结算 · 单机")
@export_enum("sum_round_once","round_per_slot") var accessory_stack: String = "sum_round_once"
