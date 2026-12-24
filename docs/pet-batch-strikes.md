# Shared original pet strikes (M107)

This extends M106's six families, not the general ordinary attack catalogue.
The actual 5670 `MagicType.tsv`, `SkillStatus.tsv`, `MagicExplain.ini`,
`EudemonType.ini`, `PetBuyPriceInfo.dat`, `BuyEggType.ini`,
`SynPetEgg.ini` (where present), and `ItemType.tsv` are checked independently.
The official pet compendium's actual species associations, initial attribute
ranges and nine descriptions were reviewed against the locally supplied
compendium (https://kx.99.com/guide/petbd/mulu.shtml). No source assets, full
original data tables or archive saves are distributed.

## Verified source vs actual ability to obtain/use

All seven roots have nine original rows and their matching original stages.
This is 63 additional source ranks, 117 across the shared thirteen-root
index. It is **not** 63 newly obtained player skills. There are 22 additional
exact name/type/body/official-skill identity candidates; 15 meet the raw
birth-range fingerprint, trade-index and independent price/item conditions.
The two unknown purchase links (斧王/矿工锤锤) remain candidates; the two
initial attribute disagreements (仙鹿/魔法精灵鼠), two special storage
mounts (骨龙/暖羊羊), and 奔云兽's BuyEggType 35 versus ItemType 27 stay
locked. In particular, 神圣一击 and 闪电风暴 have validated stage/mechanism
definitions but no currently admitted owning body. Do not use them to
convert a mount into a fighting pet, or open the conflicting-price egg.
No conflict is resolved by resemblance or raw look alone.

The current source-acquisition model also requires a matching current
EggPackage source, unique same birth UID, exact hatch receipt/proof, original
individual's entry/win ledger, ordinary player's learned rank and actual
matching deployed body. No egg route or property is created by this feature.
Where the larger current reviewed egg catalogue enables the source,
兔斯基 (原202100/PID63), 招财猪 (412100/55), 洛奇 (401900/36),
炒王 (200600/60), 霸王鳄 (100200/12), 陆行龙 (402400/50),
火麒麟 (402200/57) are relevant ordinary candidates. The lower-level
price/index check alone is not an available shop listing. Other powdered
candidate species require their own actual admitted acquisition route.
Alternative skill assignments in client rows, including any not matching the
official species, do not authorize a lesson.

| Original ID | Name | Exact rank facts, I→IX | Local policy (not historical server formula) |
|---|---|---|---|
|6101355|粉碎打击|135–160% damage, 20–30% defense reduction, 2 turns|Actual ordinary hit baseline times exact percentage, reduction modifies effective armor only; two-family overlap takes strongest by default|
|6101367|神圣一击|138–165%, same 20–30% defense reduction for 2 turns|Same shared reducer; alternative multiplicative stacking is explicit|
|6101383|三重连斩|50–75% activation; three 80–100% blows|One probability roll, only actual living target; stops at actual defeat even with revival; default failure zero damage, alternate basic-strength single hit|
|6101360|绝命撕咬 (owned 霸王鳄 only)|120–145%; 15–25% of initial damage each subsequent turn, 2/3 turns|The actual selected body's HP loss, not requested damage, fixes the periodic basis. Grade V official compendium/current text says 3 turns, raw status says 2. Default 3; explicit raw 2 or strict locked V|
|6101345|锥心刺骨|20–75% ignore defense; 10–15% max-life each turn, 2 turns|Initial damage strength not specified: local configurable 100%; optional 1–200%; ignore applies only to initial effective armor; periodic current max by default|
|6101373|灼热吐息|front 100–140%, rear 50–70%, 10–15% max-life per turn, 2 turns|Local position mapping: actual front (last physical depth row) and at most one nearest living target in immediately prior row; no substitute corpse or arbitrary rear. Official I/II wording omits explicit rear count; actual client explicitly says one. Conservative default one, strict I/II lock; III–IX one|
|6101371|闪电风暴|110–130%, 50% continuation and 50→10% attenuation; caps 2,2,3,3,4,3,4,4,5|Real random remaining alive unique target, previous percentage multiplied by (1-attenuation); default cap includes initial target and positive prior damage required; optional explicit different interpretation|

The original formulas and inferred baseline/selection/rounding/refresh
policies are separate. Changes to parameter settings cannot rewrite the
source skill percentage, raw action/route, original cap or recorded UID.
The strict/version conflict modes reject a new inconsistent stage before MP
or silver and do not remove prior valid acquired rank records. These switches
are exposed with other editable `pet_batch_arts.local.json` fields; old
M106 fields retain their default behavior. Raw group/stage metadata is not
an assertion that the corresponding source texture/model/animation exists.

The old ordinary `6101360` action already used by sea lion/chief/monster
remains the original old catalogue branch with its old separate bleed
state. Only a checked currently paid `kind=owned_divine_batch` row tied to
the actual 霸王鳄 UID uses the new mechanism. No new pet/skill alias is
inferred from that raw ID. The other paired state reducers participate
in the same live battle, status expiry and allowed negative cleanse.
Periodic ticks do not recast, consume action/Mana or change the raw
naked attributes. Original raw missing `SkillStatus` for 锥心 remains
explicit NULL. None of these skills changes underlying initial six-stat
data, acquired origin, star metrics, payments or existing learned abilities.

## Validation

`tests/pet_batch_strikes_guard.gd`, Godot 4.6 headless, one controlled
batch: **309/309**, no failures. Checked all actual 63 source stages against
the original input, complete issued source/actual stage and MP debit
contracts, actual ordinary fallback same-ID bite, three real engine damage
packets under one proc, failed proc alternatives, five actual distinct
random targets with attenuation, exact grade VI cap, selected front/rear
and dead rear exclusion, effective-defense layering/expiry, full real
selected-body periodic damage, both maximum-HP modes, cleanse and strict
source rejection. Tests instantiate explicit controlled seats to exercise
mechanisms even for locked original acquisition candidates, never teach
a storage mount or present it as actual combat. There is no claimed new
real player combat, new real payment or functioning new original body.

Read-only two prior true acquisition archives: 炒王 hatched_30 owner 10
wins/384 silver (original acquisition UID retained); 霸王鳄 hatched_31
owner 10 wins/374 silver (original secret reward egg, not a new mall
purchase). Both actual own personal wins = 0; exact I quote 36 silver.
Writer refusal/acceptance tested solely on disposable in-memory copies;
original archive bytes remained unchanged. Cloud lacks both real original
body files (as it lacks the other 22 candidate bodies). Do not interpret
source/controlled grade coverage as real visual completion.

Validation command uses a fresh isolated HOME, `--asset-root=<real
sample>`, `--chef-profile=<authorized immutable genuine prior profile>`
and `--croc-profile=<authorized immutable genuine prior profile>`. It
does not write either input save. The companion old M106 test now
explicitly enumerates only its original six roots, so adding new source
families never changes its historical expected count.
