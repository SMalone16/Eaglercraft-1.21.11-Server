import unittest
from check_dependency_updates import update_pair, verified_asset

PINS = """VIAVERSION_VERSION="5.12.3"
VIAVERSION_URL="old"
VIAVERSION_SHA256="old"
VIABACKWARDS_URL="old"
VIABACKWARDS_SHA256="old"
"""

def release(artifact, tag="5.12.4", digest="sha256:" + "a"*64):
    repo = "ViaVersion/" + artifact
    name = f"{artifact}-{tag}.jar"
    return {"tag_name": tag, "assets": [{"name": name, "digest": digest,
        "browser_download_url": f"https://github.com/{repo}/releases/download/{tag}/{name}"}]}

class TestPair(unittest.TestCase):
    def test_update(self):
        result = update_pair(PINS, release("ViaVersion"), release("ViaBackwards"))
        self.assertIn('VIAVERSION_VERSION="5.12.4"', result)
        self.assertIn('VIABACKWARDS_SHA256="' + "a"*64 + '"', result)
    def test_mismatch(self):
        self.assertEqual(PINS, update_pair(PINS, release("ViaVersion"), release("ViaBackwards", "5.12.5")))
    def test_downgrade(self):
        self.assertEqual(PINS, update_pair(PINS, release("ViaVersion", "5.12.2"), release("ViaBackwards", "5.12.2")))
    def test_missing_digest(self):
        with self.assertRaises(ValueError):
            update_pair(PINS, release("ViaVersion", digest=None), release("ViaBackwards"))
    def test_unsafe_url(self):
        bad = release("ViaVersion")
        bad["assets"][0]["browser_download_url"] = "https://example.com/malicious.jar"
        with self.assertRaises(ValueError):
            verified_asset(bad, "ViaVersion/ViaVersion", "ViaVersion")

if __name__ == "__main__":
    unittest.main()
