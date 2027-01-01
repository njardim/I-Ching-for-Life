"""The checks must fail when they should: `python3 -m unittest tools/test_checks.py`."""

import re
import unittest

import tools.check_android_release as android
import tools.check_no_network as network
import tools.check_store_version as store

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

    def test_wants_the_database_for_every_processor(self):
        names = ("libapp.so", "libflutter.so", "libsqlite3.so")
        files = [f"lib/{abi}/{name}" for abi in ("arm64-v8a", "x86_64") for name in names]
        self.assertEqual(android.missing_libraries([*files, "classes.dex"]), [])
        files.remove("lib/x86_64/libsqlite3.so")
        self.assertEqual(
            android.missing_libraries(files), ["libsqlite3.so is missing for x86_64"]
        )
        self.assertTrue(android.missing_libraries(["classes.dex"]))


class StoreVersion(unittest.TestCase):
    def test_tells_a_test_version_from_one_for_the_stores(self):
        words = store.mark(store.PREVIEW.read_text(encoding="utf-8"))
        test, good = {"libapp.so": b"\0" + words + b"\0"}, {"libapp.so": b"\0other words\0"}
        self.assertEqual(store.problems(good, words, False), [])
        self.assertEqual(store.problems(test, words, True), [])
        self.assertTrue(store.problems(test, words, False))
        self.assertTrue(store.problems(good, words, True))
        self.assertTrue(store.problems({}, words, False))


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

    def test_reads_what_was_compiled(self):
        files = (
            "app.dill: /root/.pub-cache/hosted/pub.dev/sqlite3-3.9.4/lib/sqlite3.dart "
            "/root/.pub-cache/hosted/pub.dev/path-1.9.1/lib/path.dart /home/me/app/lib/main.dart"
        )
        self.assertEqual(network.compiled_packages(files), {"sqlite3", "path"})

    def test_ignores_ordinary_code(self):
        self.assertFalse(re.search(network.NETWORK_API[".dart"], "Image.asset('coin.png')"))


if __name__ == "__main__":
    unittest.main()
