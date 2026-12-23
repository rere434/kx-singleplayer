"""Reproduce the curated battle slice. Only reads known plaintext ini / tsv data."""
import json,csv,re,sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]; src=Path(sys.argv[1]); out=root/'rules'
def doc(n):
 b=(src/n).read_bytes()
 for enc in ['utf-8-sig','gb18030']:
  try:return b.decode(enc)
  except UnicodeDecodeError:pass
 raise ValueError(n)
def rows(n):return csv.DictReader(doc('sdb_tsv/'+n+'.tsv').splitlines(),delimiter='\t')
def dump(n,o):(out/n).write_text(json.dumps(o,ensure_ascii=False,indent=2)+'\n')
ids='100001 100003 100008 300077 6100003 6102319 6100320 6101173 6101364 6100321 6101360 760023'.split()
# mode targets below are explicit interpretations of the original descriptions.
modes=['allies','enemy','enemies','enemy','enemy','enemy','enemy','enemy','ally','enemy','enemy','enemy']
ex=doc('MagicExplain.ini')
descs=['己方全体输出和承伤均增2%。', '单体三段，合计105%攻击。', '全体受总生命2%的伤害，有上下限。', '单个敌人三回合内多受10%伤害。', '彗星单体攻击；单机补充倍率。', '单体105%伤害。', '98%伤害，15%概率再击两次。', '50%伤害，25%概率睡眠三回合。', '选择两名队友恢复15%生命。', '25%概率束缚敌人三回合。', '120%伤害，随后两次流血。', '单体近战演示，名称和攻击倍率为单机补充，消耗与音画资源ID来自原表。']
skills={}
for r in rows('MagicType'):
 k=r['idType']
 if k not in ids or r['uLevel']!='1':continue
 section=re.search(r'(?ms)^\['+k+r'\]\s*$(.*?)(?=^\[|\Z)',ex)
 t=section[1] if section else 'Name=雷刃式·试演'
 fields=dict(l.split('=',1) for l in t.strip().splitlines() if '=' in l)
 skills[k]=dict(name=fields['Name'],description=descs[ids.index(k)],cost=int(r['dwCostMp']),hits=int(r['uHitCount']),target_kind=modes[ids.index(k)],source={f:r[f] for f in ['idType','uLevel','uTarget','uArea','uHitInterval','strAtkEffect','strHitEffect','strAtkSound','strIntoneEffect','strIntoneSound','dwCostHp','dwCostGp']})
# No decoding of proprietary binary formats; keep original field names & strings.
items={r['uID']:{k:r[k] for k in ['szName','usRequiredLevel','uPrice','unAttrValueAdd_0','unAttrValueAdd_1','unAttrPercentAdd_0','unAttrPercentAdd_1']} for r in rows('ItemType') if r['uID'] in ['110010','111010']}
statuses={r['dwSkillID']:{k:r[k] for k in ['strStatusName','dwTurnAmount']} for r in rows('SkillStatus') if r['dwSkillID'] in ['20011401','30007701']}
pet_growth={r['uTypeID']:{k:r[k] for k in ['ucCanBeImprove','ucInitAddValue_0','ucGrowAddValue_0']} for r in rows('EudemonExceedAttr') if r['uTypeID'] in ['200110','311700','300800','412600']}
names={l.split()[0]:l.split()[1] for l in doc('EudemonType.ini').splitlines() if l.strip() and l.split()[0] in ['200110','311700','300800','412600']}
appearance={l.split()[0]:l.split()[-7:-5] for l in doc('EudemonType.ini').splitlines() if l.strip() and l.split()[0] in names}
dump('source_catalog.json',dict(appearance_pairs=appearance,skills=skills,items=items,statuses=statuses,pet_growth=pet_growth,pet_names=names,source_paths=['ini/MagicExplain.ini','ini/sdb_tsv/MagicType.tsv','ini/sdb_tsv/ItemType.tsv','ini/sdb_tsv/SkillStatus.tsv','ini/sdb_tsv/EudemonExceedAttr.tsv','ini/EudemonType.ini'],note='明文来源节选。target_kind是描述的本地解释；mode数值、站位与裁定另见可调默认规则。'))
