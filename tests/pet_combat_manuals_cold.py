"""Read two closed slots and the actual UI log. Never write game state."""
import json, sys
from pathlib import Path
o,n,l=map(Path,sys.argv[1:4])
a,b=[json.loads(x.read_bytes())['profile'] for x in (o,n)]
logs=[json.loads(row.split(' ',1)[1]) for row in l.read_text().splitlines() if row.startswith('PET_COMBAT_MANUALS_HOST ')]
if not logs: raise SystemExit('missing completed live host receipt')
h=logs[-1]; e=h['evidence']; old=a['pets']['starter']; new=b['pets']['starter']; uid=old['birth6']['uid']
spirit=a['local_spirit_shop']; now=b['local_spirit_shop']; known=new['local_learned_books_v1']; tickets=b['local_pet_book_stock_v1']['tickets']
m={'2000079':('6101084',25),'2000071':('6100085',70),'2000072':('6100086',70)}
def samefloat(q): return int(q['after'])==int(q['before'])+(int(q['before'])*int(q['percent'])+50)//100
checks={
'no host failure':not h['failed'],
'one genuine ordinary win':b['wins']==a['wins']+1 and set(b['claimed'])-set(a['claimed'])=={e['ticket']},
'existing real accelerated earnings':spirit['balance']==1544 and spirit['earned']==2524 and spirit['spent']==980,
'debits':e['spirit_at_purchase']==[1519,1449,1379] and now['spent']==spirit['spent']+165,
'three paid once':set(known)==set(m) and len(set(known.values()))==3 and all(tickets[x]['book']==i and tickets[x]['recipient']==uid and not b['inventory'].get(i,0) for i,x in known.items()),
'3 consecutive purchases':sorted(tickets[x]['purchase'] for x in known.values())==list(range(int(spirit['count'])+1,int(spirit['count'])+4)),
'same individual same original birth':old['birth6']==new['birth6'] and e['uid']==uid and e['pet']=='雪猿',
'no other pet learned':all(b['pets'][k].get('local_learned_books_v1')==v.get('local_learned_books_v1') for k,v in a['pets'].items() if k!='starter'),
'no low-level achievement':old['level']==12 and 'local_pet_skill_achievements_v1' not in new,
'source spell not alias':set(e['proof'])=={s[0] for s in m.values()} and '6100084' not in e['proof'],
'entry proofs on stable UID and exact items':all(e['proof'][s[0]]['book']==bid and e['proof'][s[0]]['uid']==uid and samefloat(e['proof'][s[0]]) for bid,s in m.items()),
'no free current mana':e['proof']['6101084']['policy']=='keep_current' and e['proof']['6101084']['current_mp']<=e['proof']['6101084']['before'],
}
print('PET_COMBAT_MANUALS_COLD',sum(checks.values()),'/',len(checks),'failed:',[k for k,v in checks.items() if not v]); sys.exit(0 if all(checks.values()) else 1)
