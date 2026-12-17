import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"Tools"))
from check_update import verify, expected_package as p, expected_cert as c

class UpdateGate(unittest.TestCase):
    def setUp(self): self.base=(p,2015,[c])
    def test_good_candidate(self): verify(self.base,(p,2016,[c]))
    def test_wrong_app(self):
        with self.assertRaisesRegex(ValueError,"application ID"): verify(self.base,(p+".preview",2016,[c]))
    def test_wrong_key(self):
        with self.assertRaisesRegex(ValueError,"signing certificate"): verify(self.base,(p,2016,["00"]))
    def test_same_or_older_version(self):
        for old in [2015,2007]:
            with self.assertRaisesRegex(ValueError,"version code"): verify(self.base,(p,old,[c]))
    def test_old_baseline(self):
        with self.assertRaisesRegex(ValueError,"version code"): verify((p,2014,[c]),(p,2016,[c]))
