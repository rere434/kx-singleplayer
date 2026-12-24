"""Read-only witness for the native pet roster user entry. No original files distributed."""
import json,sys
from pathlib import Path
seed,final,trace=map(Path,sys.argv[1:4]);p=json.loads(seed.read_bytes())['profile'];q=json.loads(final.read_bytes())['profile']
r=json.loads(next(l for l in trace.read_text().splitlines() if l.startswith('PET_NICKNAME_HOST ')).split(' ',1)[1]);e=r['evidence'];a,b=e['a'],e['b']
old=p['pets'][a];new=dict(q['pets'][a]);meta=new.pop('local_pet_nickname_v1')
cs=[not r['failed'] and r['passed']>=11,new==old,old['name']==q['pets'][b]['name']=='雪猿',q['pets'][b]==p['pets'][b] and 'local_pet_nickname_v1' not in q['pets'][b],meta['uid']==old['birth6']['uid']!=q['pets'][b]['birth6']['uid'],meta['text']==e['nickname']=='云间小白' and meta['seq']==1 and meta['paid']==0,p['claimed']==q['claimed'] and p['gold']==q['gold'] and p['wins']==q['wins'],e['unchanged_non_name_fields'] and e['missing_exact_DDS']]
print('PET_NICKNAME_COLD',sum(cs),'/',len(cs));sys.exit(0 if all(cs) else 1)
