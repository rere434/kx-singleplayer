"""Compare the untouched original, real final slot, and an actual completed runtime transcript, without writing them."""
import json,sys
from pathlib import Path
def profile(x): return json.loads(Path(x).read_text(encoding='utf-8-sig'))['profile']
a,b=map(profile,sys.argv[1:3])
rows=[json.loads(s.split(' ',1)[1]) for s in Path(sys.argv[3]).read_text().splitlines() if s.startswith('SECOND_WEAPON_HOST ')]
assert len(rows)==1 and rows[0]['passed']>=16 and not rows[0]['failed']
r=rows[0]['evidence']; m,s=r['primary'],r['secondary']; item=b['singleplayer_second_weapon_slot_v1']; aj=a.get('singleplayer_item_additions_v1',{}).get('pieces',{}); bj=b['singleplayer_item_additions_v1']['pieces']; src='singleplayer_school_weapon_receipts_v1'; uid=r['wear_uid'];tag=r['battle_id']
g={
 'same_actual_shura':a['created_role']==b['created_role'] and b['created_role']['school_id']==3,
 'true_paid_distinct_items':m!=s and a[src]==b[src] and all(a[src][i]==b[src][i]==1 and a['inventory'][i]==b['inventory'][i]==1 for i in (m,s)),
 'one_real_victory':b['wins']==a['wins']+1 and tag not in a['claimed'] and b['claimed']==a['claimed']+[tag] and r['wins']==[a['wins'],b['wins']],
 'no_equip_fee_or_extra_reward':r['money']==[a['gold'],b['gold']] and b['gold']>a['gold'],
 'temporary_order_and_durable_registration':b['singleplayer_right_hand']==m and item['item']==s and item['proof']=='school_receipt' and item['owner'][0]==a['created_role']['name'],
 'real_reserve_wear_uid':uid==item['uid']==bj[s]['uid'] and bj[s]['wear']==r['wear']>aj.get(s,{}).get('wear',0) and bj.get(m,{}).get('wear',0)==aj.get(m,{}).get('wear',0),
 'unstacked_stat_and_actual_damage':len(r['stat'])==3 and r['stat'][0]==r['stat'][2]>r['stat'][1] and r['ordinary_dealt']>0 and r['melee']==[False,True,False] and r['count']==3,
 'no_preserved_combat_override':'weapon_pair' not in b and 'battle_weapon_item' not in b and 'weapon_exchange' not in b
}
print(json.dumps(g,ensure_ascii=False));raise SystemExit(0 if all(g.values()) else 1)
