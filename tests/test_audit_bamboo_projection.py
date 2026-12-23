"""Synthetic anchor check only; original map audit uses the separate --root CLI."""
import unittest
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from audit_bamboo_projection import fit_anchors

GOOD=[[12,10,540,120],[28,15,760,330],[18,30,260,380]]
class Check(unittest.TestCase):
    def test_two_has_no_heldout(self):
        r=fit_anchors(GOOD[:2]);self.assertEqual(r["status"],"two_points_no_independent_validation");self.assertFalse(r["safe_to_apply"])
    def test_three_screen_only(self):
        r=fit_anchors(GOOD)
        self.assertEqual(r["status"],"small_screen_candidate_not_map_calibration");self.assertFalse(r["safe_to_apply"])
        self.assertTrue(all(x["error_pixels"]<.001 for x in r["leave_one_out"]))
    def test_wrong_third(self):
        b=[p[:] for p in GOOD];b[-1][-1]+=20
        r=fit_anchors(b);self.assertEqual(r["status"],"inconsistent")
        self.assertGreater(max(x["error_pixels"] for x in r["leave_one_out"]),4)
    def test_bad_spread(self):
        p=[[20,20,400,400],[22,22,400,450]]
        self.assertEqual(fit_anchors(p)["status"],"insufficient_spread_or_axis_mismatch")
    def test_registered_is_still_candidate(self):
        self.assertEqual(fit_anchors(GOOD,"picture")["status"],"small_registered_candidate_needs_more_landmarks")
    def test_duplicate_cell_rejected(self):
        with self.assertRaises(ValueError):fit_anchors([GOOD[0],GOOD[0]])
    def test_bounds_rejected(self):
        bad=[p[:] for p in GOOD];bad[-1][2]=1536
        with self.assertRaises(ValueError):fit_anchors(bad,"picture")
        bad[-1][2]=-1
        with self.assertRaises(ValueError):fit_anchors(bad)
    def test_nonfinite_rejected(self):
        bad=[p[:] for p in GOOD];bad[-1][2]=float("nan")
        with self.assertRaises(ValueError):fit_anchors(bad)
        with self.assertRaises(ValueError):fit_anchors(GOOD,tol=float("inf"))

if __name__=="__main__":unittest.main()
