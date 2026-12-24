"""Read-only proof of the actual purchase, original matching UID, non-persistent stance and one payout."""
import json,sys
from pathlib import Path
a,b,log=map(Path,sys.argv[1:]);s,t=[json.loads(x.read_text())['profile'] for x in [a,b]]
r=json.loads(next(x.partition(' ')[2] for x in log.read_text().splitlines() if x.startswith('PAID_GUARD_HOST ')));e=r['evidence']
i='2000001';mark='local_learned_books_v1';book='local_pet_book_stock_v1';w='local_spirit_shop';uid=e['uid'];k='starter';z=e['seen'][0];fresh=e['coupon']
v=[not r['failed'] and e['paid_balance']==e['old_balance']-270,uid==s['pets'][k]['birth6']['uid'] and s['pets'][k]['birth6']==t['pets'][k]['birth6'],t['pets'][k][mark]==s['pets'][k][mark]|{i:fresh} and t[book]['tickets'][fresh]['recipient']==uid,i not in t['inventory'] and t[w]['spent']==s[w]['spent']+270,not any('learned_paid_guardian' in p for p in t['pets'].values()),z['loss']>0 and z['raw']==z['loss']+z['overflow'] and z['pet_hp'][0]-z['pet_hp'][1]==z['loss'] and z['owner_hp'][0]-z['owner_hp'][1]==z['overflow'], e['battle_id'] not in s['claimed'] and t['claimed'].count(e['battle_id'])==1 and t['wins']==s['wins']+1,s.get('local_pet_health_tomes_v1')==t.get('local_pet_health_tomes_v1')]
print('PAID_GUARD_COLD',sum(v),'/',len(v),'pet loss',z['loss'],'owner overflow',z['overflow']);sys.exit(not all(v))
