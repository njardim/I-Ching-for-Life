"""The checks must fail when they should: `python3 -m unittest tools/test_checks.py`."""

import re
import unittest

import tools.check_android_release as android
import tools.check_no_network as network

GOOD_PERMISSIONS = """package: com.cristallumnis.iching
permission: com.cristallumnis.iching.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
uses-permission: name='com.cristallumnis.iching.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
"""
GOOD_MANIFEST = """
  A: http://schemas.android.com/apk/res/android:allowBackup(0x01010280)=false
  A: http://schemas.android.com/apk/res/android:dataExtractionRules(0x0101063e)=@0x7f0d0000
"""


class AndroidRelease(unittest.TestCase):
    def test_accepts_a_clean_build(self):
        self.assertEqual(android.problems(GOOD_PERMISSIONS, GOOD_MANIFEST), [])

    def test_rejects_every_other_permission(self):
        for name in ("INTERNET", "ACCESS_NETWORK_STATE", "CAMERA"):
            dump = GOOD_PERMISSIONS + f"uses-permission: name='android.permission.{name}'\n"
            with self.subTest(name):
                self.assertEqual(
                    android.problems(dump, GOOD_MANIFEST),
                    [f"permission not allowed: android.permission.{name}"],
                )

    def test_rejects_a_permission_limited_to_some_versions(self):
        dump = GOOD_PERMISSIONS + "uses-permission-sdk-23: name='android.permission.INTERNET'\n"
        self.assertTrue(android.problems(dump, GOOD_MANIFEST))

    def test_rejects_automatic_backup_and_debug_builds(self):
        self.assertEqual(len(android.problems(GOOD_PERMISSIONS, "")), 2)
        self.assertTrue(
            android.problems(GOOD_PERMISSIONS, GOOD_MANIFEST + "debuggable(0x0101000f)=true")
        )

    def test_rejects_another_application_id(self):
        self.assertTrue(android.problems(GOOD_PERMISSIONS.replace("package: com.", "package: org."), GOOD_MANIFEST))


class NetworkCode(unittest.TestCase):
    def test_finds_network_code(self):
        for suffix, line in (
            (".dart", "final client = HttpClient();"),
            (".dart", "import 'package:http/http.dart';"),
            (".dart", "Image.network(url)"),
            (".kt", "import java.net.URL"),
            (".swift", "URLSession.shared.dataTask(with: url)"),
        ):
            with self.subTest(line):
                self.assertTrue(re.search(network.NETWORK_API[suffix], line))

    def test_ignores_ordinary_code(self):
        self.assertFalse(re.search(network.NETWORK_API[".dart"], "Image.asset('coin.png')"))


if __name__ == "__main__":
    unittest.main()
