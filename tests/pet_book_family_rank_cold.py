"""Re-open on disk; never runs the game or writes either slot."""
from pathlib import Path
import json,hashlib,sys
s,t,l=map(Path,sys.argv[1:]); a,b=(json.loads(p.read_text())['profile'] for p in (s,t))
line=next(i for i in l.read_text().splitlines() if i.startswith("PET_FAMILY_RANK_HOST "));doc=json.loads(line.split(' ',1)[1]);e=doc['evidence'];key='local_pet_health_tomes_v1';study='local_learned_books_v1';q='2000072';curr='local_spirit_shop'
uid=a['pets']['starter']['birth6']['uid'];start=a[key]['used'];end=b[key]['used'];suffix=end[len(start):];n=len(suffix)
checks=[
(not doc['failed'] and e['wins']==[24,25], 'actual live victory'),
(start==end[:len(start)] and all('book' not in r for r in start), 'legacy three health attempts not rewritten'),
(n in range(1,6) and suffix==e['attempts'] and e['paid']==[r['coupon'] for r in suffix] and len(set(e['paid']))==n, 'unique actual payment tickets'),
(all(r['book']==q and r['uid']==uid and r['learn']==a['pets']['starter'][study][q] and b[key]['bought'][r['coupon']]['sku']=='2005100' for r in suffix), 'all original material paid for same previously learned defense'),
(all(r['chance']==min(1000,(i+1)*200) and r['base']==200 and r['step']==200 and r['failures']==i and r['won']==(i==n-1) and r['draw']==int(hashlib.sha256(f"{r['coupon']}|{r['learn']}|1|{i}|kx-local-pet-skill-1".encode()).hexdigest()[:8],16)%1000 and (r['draw']<r['chance'])==r['won'] for i,r in enumerate(suffix)), 'local formula per defense; health failures not inherited'),
(b['pets']['starter'][study]==a['pets']['starter'][study] and b['pets']['starter']['birth6']==a['pets']['starter']['birth6'],'no new study charge or birth changes'),
(b[curr]['spent']-a[curr]['spent']==48*n and b[curr]['balance']==a[curr]['balance']-48*n+e['postbattle_award'], 'stored amount and unchanged earned accounting'),
(not b['inventory'].get('2005100') and b['claimed'].count(e['ticket'])==1 and e['ticket'] not in a['claimed'],'stock zero, one actual ordinary award'),
(e['effect']['percent']==12 and e['effect']['rank']==2 and e['effect']['uid']==uid and e['prior_health']['rank']==2,'two distinct entry passives and same source UID'),
(e['controls']['native_rate_field']==500 and e['controls']['local_base']==200, 'independent source value and chosen local simulation setting')]
for ok,label in checks: print(('OK ' if ok else 'FAIL ')+label)
print("PET_FAMILY_RANK_COLD",sum(x for x,_ in checks),"/",len(checks));sys.exit(not all(x for x,_ in checks))
