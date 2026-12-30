"""Static regression checks for the Studio-validated route manifest."""
import math
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


class StudioValidationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.generator = (ROOT / "studio/BuildMythicSummit.command.lua").read_text(encoding="utf-8")

    def test_connection_manifest(self):
        block = self.generator.split("local routeConnectionSpecs = {", 1)[1].split("\n}", 1)[0]
        rows = re.findall(r'\{"([^"]+)",\s*([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)\}', block)
        self.assertEqual(len(rows), 85)
        self.assertEqual(len({row[0] for row in rows}), 85)
        segments = set()
        for name, x, y, z in rows:
            match = re.fullmatch(r"Connection_(\d{2})_(\d{2})_01", name)
            if name == "Connection_18_SummitApproach":
                segments.add(18)
            else:
                self.assertIsNotNone(match, name)
                segment, link = map(int, match.groups())
                self.assertTrue(1 <= segment <= 18 and 0 <= link <= 5, name)
                segments.add(segment)
            self.assertTrue(all(math.isfinite(float(v)) for v in (x, y, z)), name)
        self.assertEqual(segments, set(range(1, 19)))

    def test_generator_includes_validated_placements(self):
        self.assertIn('folder("RouteConnectionSteps", root)', self.generator)
        self.assertIn('Vector3.new(6, 2, 6), CFrame.new(spec[2], spec[3], spec[4])', self.generator)
        self.assertIn('if checkpointId == 18 then 7.5 else 2.6', self.generator)
        self.assertIn('templateSpawn.Enabled = false', self.generator)

    def test_local_store_selection(self):
        source = (ROOT / "src/server/LocalTestDataStores.lua").read_text(encoding="utf-8")
        self.assertIn('if not RunService:IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then', source)
        self.assertIn('return game:GetService("DataStoreService")', source)


if __name__ == "__main__":
    unittest.main()
