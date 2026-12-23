"""Write a deliberately artificial C3/INI/DDS fixture, never real graphics or proprietary resources."""
import struct,sys,csv
from pathlib import Path
r=Path(sys.argv[1])
def put(path,data):
 p=r/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
def name(s):
 b=s.encode();return struct.pack('<I',len(b))+b
def chunk(tag,blob):return tag+struct.pack('<I',len(blob))+blob
def motion(x):
 # Two simple rigid transforms, not an original action.
 return struct.pack('<II4sI',1,2,b'ZKEY',2)+b''.join(struct.pack('<H7f',i,0,0,0,1,x+i,0,0) for i in (0,1))
def mesh(avatar=False):
 pts=[(0,0,-10),(4,0,0),(-4,0,0)]
 data=name('v_body')+struct.pack('<III',0,3,0)
 for i,(x,y,z) in enumerate(pts):
  data+=struct.pack('<6f2I2f',x,y,z,float(i==1),float(i==2),0,0,0,1,0)
 data+=struct.pack('<II3H',1,0,0,1,2)
 return b'MAXFILE C3 00001'+chunk(b'PHY4',data)+(chunk(b'PHY4',name('v_r_weapon')) if avatar else b'')+chunk(b'MOTI',motion(0))+(chunk(b'MOTI',motion(3)) if avatar else b'')
def dds():
 h=[124,0x100f,4,4,16,0,0]+[0]*11+[32,0x41,0,32,0xff0000,0xff00,0xff,0xff000000]+[0x1000,0,0,0,0]
 return b'DDS '+struct.pack('<31I',*h)+bytes([110,180,240,255])*16
for body,face in [('1','117100'),('3','117000')]:
 for path,avatar in [(f'c3/body/100{body}000100',True),(f'c3/head/00{body}{face}',False),(f'c3/hair/00{body}119000',False)]:
  put(path+'.c3',mesh(avatar));put(path+'.dds',dds())
 for code in [100,110,120,320,330,401,520]:
  put(f'c3/000{body}/420/{code}.c3',b'MAXFILE C3 00001'+chunk(b'MOTI',motion(0))+chunk(b'MOTI',motion(3)))
for item in ['420000','420010']:
 put(f'c3/weapon/{item}.c3',mesh());put(f'c3/weapon/{item}.dds',dds())
put('ini/weaponadjustbylook.ini',b'420000.1=420000\n420000.3=420010\n')
put('ini/shop.dat','[Header]\nAmount=1\n[Shop1]\nID=2\nName=武器商\nType=1\nItemAmount=56\nItem7=420000\n'.encode('gb18030'))
put('ini/RoleCreateSel.dat',b'[0]\n1=3\n')
put('ini/RoleDIYLook.dat',b'[@3]\nsex=1\n')
fields={'uID':'420000','szName':'铁剑','strTypeDesc':'剑','ucRequiredProfession':'1','usRequiredLevel':'1','ucRequiredSex':'0','uReqWeaponSkillLev':'1','uPrice':'31','unAttrPercentAdd_2':'2','unAttrValueAdd_2':'6'}
for key in ['uIDAction','unReqStatus','unMonopoly','uEmoneyPrice','uGodBillPrice','unArenaTLPrice','uIntegralPrice','unMedalPrice','unContributionPrice','unExploitPrice']:fields[key]='0'
put('ini/sdb_tsv/ItemType.tsv',('\t'.join(fields)+'\n'+'\t'.join(fields.values())+'\n').encode('utf-8'))
