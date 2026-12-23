import hashlib,json,sys,tempfile,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"tools"))
import audit_pet_candidates as a

def local_row(ident,name,bounds,look="100"):
    vals=["0"]*81;vals[0]=ident;vals[1]=name
    for k,j in a.STATS.items():vals[j:j+2]=map(str,bounds[k])
    vals[79:81]=[look,look]
    return "\t".join(vals).encode("gb18030")
def record(pid,name,bounds):
    return {"pid":pid,"name":name,"initial":{k:dict(zip(("min","max"),v)) for k,v in bounds.items()}}
class Audit(unittest.TestCase):
    def test_read_only_and_no_auto_bridge(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/"source";(root/"ini").mkdir(parents=True)
            ordinary={k:[1,2] for k in a.STATS};zero={k:[0,0] for k in a.STATS};conflict={**ordinary,"mp":[3,4]}
            raw=b"\r\n".join([local_row("100100","甲",ordinary),local_row("100101","甲",zero),local_row("100102","乙",ordinary),local_row("100103","丙",ordinary),local_row("100104","丙",ordinary),local_row("100105","重复",ordinary),local_row("100105","重复",ordinary)])
            (root/"version.dat").write_bytes(b"5670\n");typ=root/"ini/EudemonType.ini";typ.write_bytes(raw)
            pets=[record(1,"甲",ordinary),record(2,"乙",conflict),record(3,"丙",ordinary),record(4,"无",ordinary),record(5,"重复",{**ordinary,"hp":[None,2]})]
            idx=Path(tmp)/"catalog.json";idx.write_text(json.dumps({"schema":"kx.codex/1","pet_count":len(pets),"pets":pets}),encoding="utf-8")
            before=idx.read_bytes()
            result=a.run(root,idx,True)
            self.assertEqual(result["summary"],{"same_name":3,"one_exact_candidate":1,"single_same_name":1,"different_or_placeholder":1,"ambiguous_exact_candidates":1,"no_same_name":2})
            self.assertEqual(result["client"]["duplicate_type_ids"],1)
            self.assertEqual(result["candidates"][0]["candidates"][0]["row_sha256"],hashlib.sha256(raw.split(b"\n")[0]).hexdigest())
            self.assertEqual(result["proven_bridges"],0);self.assertFalse(any(c["identity_proven"] for c in result["candidates"]))
            self.assertEqual(result["candidates"][0]["candidates"][1]["all_zero"],True)
            self.assertEqual(result["candidates"][1]["candidates"][0]["differing_known_bounds"]["mp"],{"official":[3,4],"client":[1,2]})
            self.assertEqual(typ.read_bytes(),raw);self.assertEqual(idx.read_bytes(),before)
    def test_bad_source_and_unknown_are_not_zero(self):
        b={k:[1,2] for k in a.STATS};p={"pid":1,"name":"甲","bounds":{**b,"hp":[None,2]}}
        raw=local_row("1","甲",b);raw=raw.replace(b"	1	2	",b"	  1	2	",1)
        rows,counts2=a.type_rows(raw)
        self.assertEqual(counts2["numeric_whitespace_rows"],1)
        counts,det=a.audit([p],rows)
        self.assertEqual(counts["official_incomplete"],1);self.assertFalse(det[0]["candidates"][0]["exact_six_ranges"])
        with tempfile.TemporaryDirectory() as tmp:
            r=Path(tmp);(r/"version.dat").write_bytes(b"unknown")
            with self.assertRaises(ValueError):a.run(r,r/"no.json")
if __name__=="__main__":unittest.main()
