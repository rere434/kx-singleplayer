"""Read-only evidence check; native source models and player files are not distributed."""
import sys, json
from pathlib import Path
src, end, log=map(Path,sys.argv[1:4]);p=json.loads(src.read_bytes())['profile'];q=json.loads(end.read_bytes())['profile']
line=next(x for x in log.read_text().splitlines() if x.startswith('FIELD_OBSTACLE_HOST '));r=json.loads(line.split(' ',1)[1]);e=r['evidence'];hits=e['strikes']
checks=[not r['failed'] and r['passed']>=14,p['created_role']==q['created_role'],p['wins']==q['wins']==3 and p['gold']==q['gold']==30,p['claimed']==q['claimed'] and p['pets']==q['pets'],e['unchanged_bytes'] and {k:v for k,v in p.items() if k!='local_person_achievements'}=={k:v for k,v in q.items() if k!='local_person_achievements'} and ('local_person_achievements' not in p or p['local_person_achievements']==q['local_person_achievements']),e['source_max']==99999 and e['initial']==180 and not e['original_appearance_proven'],hits[-1]['after']==0 and all(n['kind']=='local_obstacle_strike' for n in hits) and sum(n['amount'] for n in hits)==e['initial'],e['mp'][0]-e['mp'][1]==150 and e['spell_hp'][0]>e['spell_hp'][1] and e['end'] in ('win','lose','draw')]
print('FIELD_OBSTACLE_COLD',sum(checks),'/',len(checks));sys.exit(0 if all(checks) else 1)
