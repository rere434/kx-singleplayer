import csv, io, json, tempfile, sys, unittest, zipfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
import import_codex as imp

def synthetic(path):
 with zipfile.ZipFile(path,'w',zipfile.ZIP_DEFLATED) as z:
  for n,key in imp.KEYS.items():
   rows=[]
   if n=='幻兽总表':
    head=['PID','幻兽名称','类别','初始生命','可选形态数'];rows=[['1','试验甲','合成样本','0-5','0'],['2','试验乙','合成样本','','']]
   elif n=='初始属性上下限':
    head=['PID','初始生命下限','初始生命上限'];rows=[['1','0','5'],['2','','']]
   else:head=list(key)
   b=io.StringIO(newline='');w=csv.writer(b);w.writerow(head);w.writerows(rows);z.writestr(n+'.csv',b.getvalue().encode('utf-8-sig'))
class Cases(unittest.TestCase):
 def test_synthetic_priority_and_namespace(self):
  with tempfile.TemporaryDirectory() as t:
   d=Path(t);f=d/'book.zip';synthetic(f);out=d/'out';bridge=d/'bridge.tsv'
   bridge.write_text('official_codex_pid\tsource_ref\tmodel_id\tname\tinitial_hp_min\tinitial_hp_max\n1\tsynthetic fixture row 1\t99\t冲突名\t8\t8\n2\tsynthetic fixture row 2\t\t试验乙\t2\t6\n',encoding='utf-8')
   imp.build([f],out);pre=json.loads((out/'catalog.json').read_text())
   self.assertIsNone(pre['pets'][0]['model_id']);self.assertEqual(pre['pets'][0]['initial']['hp']['min'],0);self.assertIsNone(pre['pets'][1]['initial']['hp']['min'])
   imp.build([f],out,bridge=bridge);after=json.loads((out/'catalog.json').read_text())
   self.assertEqual(after['pets'][0]['name'],'试验甲');self.assertEqual(after['pets'][0]['model_id'],'99')
   self.assertEqual(after['pets'][0]['initial']['hp'],{'min':0,'max':5});self.assertEqual(after['pets'][1]['initial']['hp'],{'min':2,'max':6})
   self.assertEqual(len((out/after['conflicts_file']).read_text().splitlines()),3)
   self.assertTrue((out/pre['snapshot']).is_dir())
 def test_xlsx_wins_and_csv_fills_null(self):
  import xml.etree.ElementTree as E
  with tempfile.TemporaryDirectory() as t:
   d=Path(t);f=d/'book.zip';w=d/'book.xlsx';out=d/'out';synthetic(f)
   wb=E.Element('workbook');ss=E.SubElement(wb,'sheets');rel=E.Element('Relationships')
   with zipfile.ZipFile(f) as src, zipfile.ZipFile(w,'w') as dst:
    for i,fn in enumerate(src.namelist(),1):
     name=Path(fn).stem;k='r'+str(i);E.SubElement(ss,'sheet',{'name':name,'{urn:test}id':k});E.SubElement(rel,'Relationship',{'Id':k,'Type':'urn:test/worksheet','Target':f'worksheets/s{i}.xml'})
     sheet=E.Element('worksheet');sd=E.SubElement(sheet,'sheetData');rows=list(csv.reader(io.StringIO(src.read(fn).decode('utf-8-sig'))))
     if name=='幻兽总表':rows[1][1]='甲方书名';rows[1][2]=''
     for rn,record in enumerate(rows,1):
      row=E.SubElement(sd,'row',r=str(rn))
      for j,value in enumerate(record):
       cell=E.SubElement(row,'c',r=chr(65+j)+str(rn),t='inlineStr');E.SubElement(E.SubElement(cell,'is'),'t').text=value
     dst.writestr(f'xl/worksheets/s{i}.xml',E.tostring(sheet,encoding='utf-8'))
    dst.writestr('xl/_rels/workbook.xml.rels',E.tostring(rel));dst.writestr('xl/workbook.xml',E.tostring(wb,encoding='utf-8'))
   imp.build([f,w],out);c=json.loads((out/'catalog.json').read_text());self.assertEqual(c['conflict_count'],1)
   self.assertEqual(c['pets'][0]['name'],'甲方书名');self.assertEqual(c['pets'][0]['category'],'合成样本')
 def test_malformed_archive_preserves_existing(self):
  with tempfile.TemporaryDirectory() as t:
   d=Path(t);f=d/'book.zip';out=d/'out';synthetic(f);imp.build([f],out);before=(out/'catalog.json').read_bytes()
   for name in ['../outside.csv','/absolute.csv','C:/fake.csv','bad\\path.csv','xl/vbaProject.bin']:
    with zipfile.ZipFile(f,'w') as z:z.writestr(name,'x')
    with self.assertRaises(imp.Invalid):imp.build([f],out)
    self.assertEqual((out/'catalog.json').read_bytes(),before)
   with zipfile.ZipFile(f,'w',zipfile.ZIP_DEFLATED) as z:z.writestr('one.csv',b'a'*1000000)
   with self.assertRaises(imp.Invalid):imp.build([f],out)
   self.assertEqual((out/'catalog.json').read_bytes(),before)
 def test_xml_declarations_blocked(self):
  with tempfile.TemporaryDirectory() as t:
   f=Path(t)/'bad.xlsx'
   with zipfile.ZipFile(f,'w') as z:z.writestr('xl/_rels/workbook.xml.rels','<!DOCTYPE Doc [<!ENTITY fixture "not evaluated">]><x/>')
   with self.assertRaises(imp.Invalid):imp.build([f],Path(t)/'out')
if __name__=='__main__':unittest.main()
