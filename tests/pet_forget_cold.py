"""Compare two genuine isolated saves read-only; validate retirement vs new identity, no grant or rank changes."""
import json,sys
from pathlib import Path
a,b,log=map(Path,sys.argv[1:])
s,t=[json.loads(x.read_text())['profile'] for x in (a,b)]
r=json.loads(next(x.partition(' ')[2] for x in log.read_text().splitlines() if x.startswith('PET_FORGET_HOST '))); e=r['evidence']
ar='local_pet_forgotten_books_v1';learn='local_learned_books_v1';book='local_pet_book_stock_v1';ratio='local_pet_health_tomes_v1'
sku='2000079';k='starter';mail='local_spirit_shop'; old=e['old'];new=e['fresh'];orig=s['pets'][k][learn];end=t['pets'][k][learn];claim=t[ar]['rows'][0];uid=s['pets'][k]['birth6']['uid']
checks=[not r['failed'] and e['slots']==[6,5,6],old!=new and orig[sku]==old and end==orig|{sku:new}, ar not in s and t[ar]['rows']==[{'seq':1,'coupon':old,'book':sku,'uid':uid,'gold_fee':0,'previous_fails':0}], t[book]['tickets']==s[book]['tickets']|{new:t[book]['tickets'][new]} and t[book]['tickets'][new]['recipient']==uid and t[book]['tickets'][old]['recipient']==uid, s['pets'][k]|{learn:end}==t['pets'][k] and all(v==t['pets'][i] for i,v in s['pets'].items() if i!=k),s[ratio]==t[ratio],s['inventory']==t['inventory'] and sku not in t['inventory'],s['gold']==t['gold'] and t[mail]['spent']==s[mail]['spent']+25 and e['before']-e['after']==25,t['wins']==s['wins'] and s['claimed']==t['claimed'],e['mana_icon'] and (isinstance(e['native_remove_button'],bool))]
print('PET_FORGET_COLD',sum(checks),'/',len(checks),'six/five/six, distinct spent-learning tickets');sys.exit(not all(checks))
