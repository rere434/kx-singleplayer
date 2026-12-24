# Shared original pet support and resource arts (M108)

This extends the same-owned-UID lesson and battle contract, not a new
acquisition or flight system. The actual client 5670 MagicType,
MagicExplain, SkillStatus, EudemonType, PetBuyPriceInfo, BuyEggType,
SynPetEgg where present, and ItemType are checked against the official
compendium ([official dictionary](https://kx.99.com/guide/petbd/mulu.shtml)).
The 63 added source ranks are from seven complete nine-stage roots;
the common index now recognizes twenty roots / 180 source ranks.
None of these counts promises that a player already owns, has learned or
can render all of them on a particular resource installation.

| Original root | Verified source / role | Actual source facts and local policy |
|---|---|---|
|6101349 灵魂净化|伏水麒麟 type111300, PID39, body440|Player chance 40,43,46,49,53,57,61,65,70%; source-proven ordinary monster 70,73,76,79,82,85,88,91,94%. Compendium all 3 targets; original explanation 3,3,3,4,4,4,5,5,5. Default compendium 3; client_explain alternate, or strict IV–IX locked. Real known temporary positive effects only.|
|6101352 佛光普照|小天使 type211200 PID44 body427|25–50% received healing, 2–5 allies, two receiver actions; skill/regen consumers before missing-health cap; optional broader recovery scope.|
|6101369 神之庇护|灯神蓝波 type201800 PID46 body448|15–30% effective defense of 2–5 allies, 2 turns. Uses current effective defense, not a permanent base rewrite.|
|6101372 锐不可挡|蝴蝶宠 type403100 PID40 body468|10–30 percentage-point critical probability boost, 2–4 allies, 2 turns; existing single critical draw only, probability capped at 100%.|
|6101353 凝神静心|诸葛亮 type211700 PID73 body176|2000–4200 source MP spend; other 3–5 living teammates restore fixed 1500–3000. Actual deficit to current max MP, no caster refund or HP/god-power refill.|
|6101382 天罡秘诀|丹童子 type202040 PID59 body495|10–20% direct outgoing damage, 2–5 allies, 2 turns. Once in enemy direct damage pipeline before remaining reductions; excludes literal-current-HP cut, HP costs, heal, same-side attacks, periodic/independent reflect. Alternate narrower normal-only scope.|
|6101384 法力削弱|无常 type300900 PID43 body138, 夜叉 type301200 PID10 body454|700–3000 depleted current MP. Official and Explain VI–IX 1400/1700/2200/3000; original zero-turn status row1350/1500/1700/2000. Default compendium, explicit client_status, strict VI–IX locked. No timed effect or HP damage.|

Every source stage has one original visual hit marker, no target-hit
action and no source audio. The four original lasting groups are
double_circle, magic608_2, button_strike1, magic605_2; two mana spells
and purification never create a persistent group. Actual raw actions:
heal boost 901/1800 ms, mana restore 612/1800 ms, other five 950/0 ms.
Restore preserves source Camera2 and EnterBattle metadata without claiming
the original camera behavior. All eight exact body models are absent
in current cloud sample. Original presentation is separately verified;
no source look/texture/similar sound or fabricated animation substitutes.

## Identity and transactions

Eight additional exact name/PID/skill/root/look/initial-bound fingerprints
and independently matching actual price and egg item rows pass the source
check. Each still needs EggPackage's precise admitted source, unique
birth UID, intact receipt/real individual ledger, original identity,
legal previous rank and actual payment/wins under the original
source-rechecked one-candidate save transaction.

Current integrated ordinary egg acquisition supports the three prior
actual obtained species below, plus reviewed real egg sources for
伏水麒麟50, 小天使20, 无常2 and 夜叉2 spirit stones. 诸葛亮3 is a
reviewed ordinary amount-limit-one source whose optional policy is off
by default, not opened by this mechanism. The latter five are conditional
source/acquisition paths, not claimed newly acquired. 飞毯 and 贪官 share
raw skill numbers but do not match official assignments. No lesson is
added for them and previous ordinary actions remain unchanged.

Compendium priority applies only to verified conflicting fields. Strict
alternate modes refuse the specific inconsistent grade before MP/silver;
prior valid rank remains. Client explanation and zero-turn status fields
are retained separately. The menu exposes the effective selected version.
The strict source stamp is checked before UI decoration; insufficient
cost, invalid owner or no actual living teammate remains unavailable.

## Positive removal and configurable semantics

Purification removes supported actual temporary positive gains via the
existing cap/accuracy/dual-stat/formation/status consumers and their
recomposition, never indiscriminately wiping a status dictionary. Unknown
statuses, innate passives/acquisition, paid protection, held equipment
or medicine ledger, temporary negative statuses, ordinary defend action,
and in-flight resource charges are not equated with removable original
effects. Removing a max cap clamps current resource only as required
by the existing cap system, never inventing damage or healing. The normal
and independently source-proven monster chances use per-target draws by
default; explicit shared draw uses one percentage roll, but each receiver's
applicable chance remains separate.

The five new editable fields in pet_batch_arts.local.json leave the
previous shared thirteen-family defaults intact: purify_mode, purify_chance,
mana_drain_mode, heal_boost_scope, direct_boost_scope. Refresh and rounding
retain existing policy.

## QA

One source + controlled engine batch validates every stage, all explicit
source conflict modes, actual positive/negative/core-layer distinction,
original monster provenance, real selected MP changes (17 MP remaining,
zero floor, 20 MP deficit cap), recipient action expiry, original naked
armor, same real RNG advance with critical boost, and actual direct-damage
receipt. Actual menus tested at each new source rank. Three prior true
obtained UID records in the same old 10-win/702-silver archive
(丹童子、蝴蝶宠、灯神蓝波) each quote I 36 silver; actual personal 0 wins
blocks II. Writer refusal/acceptance only on disposable in-memory
candidates, original archive untouched. No new real account/battle/body.

Run tests/pet_batch_support_guard.gd with fresh isolated
HOME=/tmp/kx-batch-support-*, --asset-root=<actual sample> and
--archive-profile=<verified previous acquisition archive>.
The independent source-stamp menu guard from M107.1 remains as well.
