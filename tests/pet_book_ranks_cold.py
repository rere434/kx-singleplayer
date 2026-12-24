"""Read-only compare authentic save and isolated finished play; no writes."""
import json,sys,hashlib
from pathlib import Path
start,end,log=map(Path,sys.argv[1:])
a,b=(json.loads(f.read_text())['profile'] for f in (start,end))
t=json.loads(next(x.split('PET_BOOK_RANKS_HOST ',1)[1] for x in log.read_text().splitlines() if x.startswith('PET_BOOK_RANKS_HOST ')))
e=t['evidence'];n=len(e['attempts']);uid=a['pets']['starter']['birth6']['uid'];rec=b['local_pet_health_tomes_v1'];spent=rec['used'];bought=rec['bought'];before=a['local_spirit_shop'];after=b['local_spirit_shop'];q='local_learned_books_v1';sk='2000017'
tests={
'live success and own original M102 save':not t['failed'] and a['wins']==23 and before['balance']==1379 and sk not in a['pets']['starter'][q],
'same nonempty birth6 pet':uid==e['uid'] and a['pets']['starter']['birth6']==b['pets']['starter']['birth6'],
'actual 1–5 distinct paid original materials':1<=n<=5 and len(bought)==len(spent)==n and len({j['coupon'] for j in spent})==n and all(bought[j['coupon']]['sku']=='2005100' for j in spent),
'original level-one voucher kept':b['pets']['starter'][q][sk]==e['paid_learning'] and b['local_pet_book_stock_v1']['tickets'][e['paid_learning']]['recipient']==uid,
'previous three learned through actual game preserved':all(b['pets']['starter'][q][k]==v for k,v in a['pets']['starter'][q].items()),
'costs exactly 25 and 48 each':after['spent']-before['spent']==25+48*n and e['balances']==[1354-48*i for i in range(1,n+1)],
'one outcome per paid coupon, no other source':spent==e['attempts'] and all(int(j['rank'])==1 and j['uid']==uid and j['learn']==e['paid_learning'] for j in spent),
'failure advances just this stage; actual last success':all(j['won']==(i==n-1) and j['chance']==min(1000,300+i*200) and j['failures']==i and j['draw']==int(hashlib.sha256(f"{j['coupon']}|{j['learn']}|1|{i}|kx-local-pet-skill-1".encode()).hexdigest()[:8],16)%1000 and j['won']==(j['draw']<j['chance']) for i,j in enumerate(spent)),
'no extra stock':not b['inventory'].get('2005100') and not b['inventory'].get(sk),
'unit entry from actual ordinary fight':e['effect']['rank']==2 and e['effect']['uid']==uid and e['effect']['percent']==12 and e['effect']['after']>e['effect']['before'],
'one actual victory, one new token':int(b['wins'])==int(a['wins'])+1 and e['ticket'] not in a['claimed'] and b['claimed'].count(e['ticket'])==1,
'no earned point/upgrade cost on settlement':after['balance']==before['balance']-(25+48*n)+e['postbattle_award']}
for k,v in tests.items():print(('OK ' if v else 'FAIL ')+k)
print('PET_BOOK_RANKS_COLD',sum(tests.values()),'/',len(tests));sys.exit(not all(tests.values()))
