import importlib.util
import plistlib
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location('branding', Path(__file__).resolve().parents[1] / 'scripts/set_app_branding.py')
branding = importlib.util.module_from_spec(spec)
spec.loader.exec_module(branding)

class OrientationExportTests(unittest.TestCase):
    def test_iphone_and_ipad_stay_upright(self):
        source = plistlib.dumps({'CFBundlePackageType':'APPL', 'UISupportedInterfaceOrientations':['UIInterfaceOrientationLandscapeLeft']})
        result = plistlib.loads(branding.branded_plist(source, ios=True))
        for key in ('UISupportedInterfaceOrientations','UISupportedInterfaceOrientations~ipad'):
            self.assertEqual(result[key], ['UIInterfaceOrientationPortrait'])

    def test_godot_requests_upright_portrait(self):
        config = (Path(__file__).resolve().parents[1] / "project.godot").read_text()
        self.assertIn("window/handheld/orientation=1", config.splitlines())

    def test_macos_and_extensions_keep_their_own_settings(self):
        source = plistlib.dumps({'CFBundlePackageType':'APPL'})
        self.assertNotIn('UISupportedInterfaceOrientations',plistlib.loads(branding.branded_plist(source)))
        extension = plistlib.dumps({'CFBundlePackageType':'XPC!'})
        self.assertIsNone(branding.branded_plist(extension, ios=True))

if __name__=='__main__': unittest.main()
