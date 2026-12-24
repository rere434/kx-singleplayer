"""Read a previously prepared local text config if present, then the base.
No decoding of protected data, resource copies, extraction, network or writes.
Ambiguities, links/reparse points, cloud placeholders and invalid objects refuse
the selection, rather than silently using a different input.
"""
import os, stat, unicodedata
from pathlib import Path
OVERLAY='ini_明文'
def fold(s):return unicodedata.normalize('NFC',s).casefold()
def linkish(s):return stat.S_ISLNK(s.st_mode) or bool(getattr(s,'st_file_attributes',0)&(0x400|0x1000|0x40000|0x400000))
def logical(rel):
 parts=rel.split('/')
 return ('ini/'+'/'.join(parts[1:])) if len(parts)>1 and fold(parts[0]) in ('ini',OVERLAY) else rel
def choose(root,rel):
 parts=rel.split('/')
 if len(parts)<2 or len(parts)>18 or fold(parts[0])!='ini' or any(x in ('','.','..') or any(c in x for c in (':','\\','\x00')) for x in parts):
  raise ValueError('无效的逻辑配置路径：'+rel)
 root=Path(root)
 for d in (OVERLAY,'ini'):
  parent=root
  for i,component in enumerate([d]+parts[1:]):
   if not parent.is_dir():raise ValueError('配置路径不是目录：'+str(parent))
   matches=[p for p in parent.iterdir() if fold(p.name)==fold(component)]
   if not matches:break
   if len(matches)>1:raise ValueError('配置路径大小写/Unicode含歧义：'+str(parent/component))
   parent=matches[0];st=parent.lstat()
   if linkish(st):raise ValueError('配置路径含链接/重解析点或离线文件：'+str(parent))
   if i==len(parts)-1:
    if not stat.S_ISREG(st.st_mode):raise ValueError('配置非普通文件：'+str(parent))
    return parent
 return None
