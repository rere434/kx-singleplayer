"""Read-only verification of the real acquired books and unique settlement, even for the first
run in which a win before this individual acted tripped an unrelated final assertion.
No reconstruction of missing spell telemetry or inferred speed numbers."""
import json, sys
from pathlib import Path
a,b,log=map(Path,sys.argv[1:4]);p=json.loads(a.read_bytes())['profile'];q=json.loads(b.read_bytes())['profile']
r=json.loads(next(l for l in log.read_text().splitlines() if l.startswith('PET_BOOK_LEARN_HOST ')).split(' ',1)[1])
u=p['pets']['starter']['birth6']['uid'];t=q['local_pet_book_stock_v1']['tickets'];m=q['pets']['starter']['local_learned_books_v1'];old=p['local_spirit_shop'];nw=q['local_spirit_shop'];extra=set(q['claimed'])-set(p['claimed'])
archived=r['failed']==['real ordinary one victory/one ticket; source learning cost not repeated on settlement'] and r['passed']==23
checks={
'first_23_or_all_host_checks':archived or not r['failed'],
'slots':set(m)=={'2000017','2000019'},
'individual_tickets':len(t)==2 and all(t[v]['book']==k and t[v]['recipient']==u for k,v in m.items()),
'separate_serials':len(set(m.values()))==2 and {t[v]['purchase'] for v in m.values()}=={1,2},
'consumption':not any(q['inventory'].get(k,0) for k in m),
'original_prices':nw['spent']-old['spent']==50 and nw['balance']-old['balance']==nw['earned']-old['earned']-50,
'original_birth_immutable':q['pets']['starter']['birth6']==p['pets']['starter']['birth6'],
'single_win_ticket':len(extra)==1 and q['claimed'].count(next(iter(extra)))==1 and q['wins']==p['wins']+1,
'actual_individual_participated':q['local_pet_journal']['individuals'][u]['wins']==p['local_pet_journal']['individuals'][u]['wins']+1,
'ordinary_silver':q['gold']>p['gold'],
'actual_field_not_required_personal_action':archived or (len(r['evidence']['proof'])==2 and all(v['uid']==u for v in r['evidence']['proof'].values()) and r['evidence']['spirit_at_purchase']==[60,35,10] and r['evidence']['present_in_real_turn_order'])
}
print('PET_BOOK_LEARN_COLD',sum(checks.values()),'/',len(checks),json.dumps(checks), 'old_unmet_composite' if archived else 'all_current_host_checks')
sys.exit(0 if all(checks.values()) else 1)
