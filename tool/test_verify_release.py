"""Behavior checks for the offline release-artifact gate; no Android SDK needed."""

from contextlib import redirect_stderr, redirect_stdout
from io import StringIO
from pathlib import Path
import tempfile
import unittest
import zipfile

try:
    import verify_release
except ModuleNotFoundError:
    verify_release = None


MANIFEST = """<manifest xmlns:android="http://schemas.android.com/apk/res/android"
 package="ch.nemeda.deadbutton" android:versionName="1.1.0" android:versionCode="110">
 <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="36" />
 <application android:allowBackup="false" android:fullBackupContent="false"
  android:dataExtractionRules="@xml/data_extraction_rules" android:usesCleartextTraffic="false">
  <activity android:name="dev.nemeda.deadbutton.MainActivity" android:exported="true">
   <intent-filter><action android:name="android.intent.action.MAIN" />
    <category android:name="android.intent.category.LAUNCHER" /></intent-filter>
  </activity>
 </application>
</manifest>"""


class ReleaseGateTest(unittest.TestCase):
    def setUp(self):
        self.assertIsNotNone(verify_release, "release verifier is not implemented")
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)

    def inspect(self, xml=MANIFEST, application_id="ch.nemeda.deadbutton"):
        path = self.root / "AndroidManifest.xml"
        path.write_text(xml, encoding="utf-8")
        return verify_release.inspect_manifest(path, application_id)

    def test_offline_release_manifest_passes(self):
        self.assertEqual(self.inspect(), [])

    def test_cli_accepts_final_owner_identity_without_an_override(self):
        path = self.root / "AndroidManifest.xml"
        path.write_text(MANIFEST, encoding="utf-8")
        with redirect_stdout(StringIO()), redirect_stderr(StringIO()):
            result = verify_release.main(["--merged-manifest", str(path)])
        self.assertEqual(result, 0)

    def test_cli_rejects_the_previous_identity_without_an_override(self):
        path = self.root / "AndroidManifest.xml"
        path.write_text(
            MANIFEST.replace('package="ch.nemeda.deadbutton"', 'package="dev.nemeda.deadbutton"'),
            encoding="utf-8",
        )
        with redirect_stdout(StringIO()), redirect_stderr(StringIO()):
            result = verify_release.main(["--merged-manifest", str(path)])
        self.assertEqual(result, 1)

    def test_cli_rejects_the_previous_local_release_by_default(self):
        path = self.root / "AndroidManifest.xml"
        path.write_text(
            MANIFEST.replace('versionName="1.1.0"', 'versionName="1.0.0"')
            .replace('versionCode="110"', 'versionCode="100"'),
            encoding="utf-8",
        )
        with redirect_stdout(StringIO()), redirect_stderr(StringIO()):
            result = verify_release.main(["--merged-manifest", str(path)])
        self.assertEqual(result, 1)

    def test_explicit_version_options_allow_historical_artifact_checks(self):
        path = self.root / "AndroidManifest.xml"
        path.write_text(
            MANIFEST.replace('versionName="1.1.0"', 'versionName="1.0.0"')
            .replace('versionCode="110"', 'versionCode="100"'),
            encoding="utf-8",
        )
        with redirect_stdout(StringIO()), redirect_stderr(StringIO()):
            result = verify_release.main([
                "--merged-manifest", str(path), "--version", "1.0.0", "--version-code", "100",
            ])
        self.assertEqual(result, 0)

    def test_androidx_internal_signature_permission_is_not_a_public_capability(self):
        name = 'ch.nemeda.deadbutton.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
        extra = f'<permission android:name="{name}" android:protectionLevel="signature"/><uses-permission android:name="{name}"/>'
        self.assertEqual(self.inspect(MANIFEST.replace('<application', extra + '<application')), [])
        weakened = extra.replace('protectionLevel="signature"', 'protectionLevel="normal"')
        self.assertTrue(any('permission' in issue for issue in self.inspect(MANIFEST.replace('<application', weakened + '<application'))))

    def test_bundletool_numeric_signature_level_is_accepted(self):
        # bundletool 1.18.3 dumps this compiled value from the real release AAB.
        name = 'ch.nemeda.deadbutton.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
        extra = f'<permission android:name="{name}" android:protectionLevel="0x00000002"/><uses-permission android:name="{name}"/>'
        self.assertEqual(self.inspect(MANIFEST.replace('<application', extra + '<application')), [])

    def test_androidx_signature_permission_allowance_is_package_scoped(self):
        for name in [
            'dev.nemeda.deadbutton.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
            'ch.nemeda.deadbutton.OTHER_PERMISSION',
        ]:
            with self.subTest(name=name):
                extra = f'<permission android:name="{name}" android:protectionLevel="signature"/><uses-permission android:name="{name}"/>'
                self.assertTrue(any('permission' in issue for issue in self.inspect(MANIFEST.replace('<application', extra + '<application'))))

    def test_numeric_non_signature_levels_do_not_bypass_permission_gate(self):
        name = 'ch.nemeda.deadbutton.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
        for level in ['0x00000000', '0x00000001', '0x00000003', '0x00000012']:
            with self.subTest(level=level):
                extra = f'<permission android:name="{name}" android:protectionLevel="{level}"/><uses-permission android:name="{name}"/>'
                self.assertTrue(any('permission' in issue for issue in self.inspect(MANIFEST.replace('<application', extra + '<application'))))

    def test_profileinstaller_receiver_requires_exact_platform_dump_guard(self):
        receiver = '<receiver android:name="androidx.profileinstaller.ProfileInstallReceiver" android:exported="true" android:permission="android.permission.DUMP"/>'
        self.assertEqual(self.inspect(MANIFEST.replace('</application>', receiver + '</application>')), [])
        unguarded = receiver.replace(' android:permission="android.permission.DUMP"', '')
        self.assertTrue(any('exported' in issue for issue in self.inspect(MANIFEST.replace('</application>', unguarded + '</application>'))))

    def test_dump_guard_does_not_allow_other_exported_components(self):
        receiver = '<receiver android:name="androidx.profileinstaller.ProfileInstallReceiver" android:exported="true" android:permission="android.permission.DUMP"/>'
        for changed in [
            receiver.replace('android.permission.DUMP', 'android.permission.VIBRATE'),
            receiver.replace('ProfileInstallReceiver', 'OtherReceiver'),
            receiver.replace('<receiver', '<service'),
        ]:
            with self.subTest(component=changed):
                self.assertTrue(any('exported' in issue for issue in self.inspect(MANIFEST.replace('</application>', changed + '</application>'))))

    def test_internet_permission_from_a_dependency_is_rejected(self):
        xml = MANIFEST.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/><application')
        self.assertTrue(any("INTERNET" in issue for issue in self.inspect(xml)))

    def test_sdk_specific_permission_is_also_rejected(self):
        xml = MANIFEST.replace("<application", '<uses-permission-sdk-23 android:name="android.permission.ACCESS_FINE_LOCATION"/><application')
        self.assertTrue(any("ACCESS_FINE_LOCATION" in issue for issue in self.inspect(xml)))

    def test_unnecessary_exported_component_is_rejected(self):
        xml = MANIFEST.replace("</application>", '<service android:name="example.Service" android:exported="true"/></application>')
        self.assertTrue(any("exported" in issue for issue in self.inspect(xml)))

    def test_api_35_does_not_pass_current_submission_requirement(self):
        xml = MANIFEST.replace('targetSdkVersion="36"', 'targetSdkVersion="35"')
        self.assertTrue(any("targetSdk" in issue for issue in self.inspect(xml)))

    def test_missing_sdk_is_not_treated_as_build_evidence(self):
        xml = MANIFEST.replace(' <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="36" />', "")
        self.assertTrue(any("uses-sdk" in issue for issue in self.inspect(xml)))

    def test_final_application_id_must_match_the_artifact(self):
        self.assertTrue(any("applicationId" in issue for issue in self.inspect(application_id="org.example.finalid")))

    def test_version_name_must_match_the_release(self):
        xml = MANIFEST.replace('versionName="1.1.0"', 'versionName="1.0.0"')
        self.assertTrue(any("versionName" in issue for issue in self.inspect(xml)))

    def test_positive_but_wrong_version_code_is_rejected(self):
        xml = MANIFEST.replace('versionCode="110"', 'versionCode="100"')
        self.assertTrue(any("versionCode" in issue for issue in self.inspect(xml)))

    def test_configured_application_id_keeps_resolvable_launcher(self):
        xml = MANIFEST.replace('package="ch.nemeda.deadbutton"', 'package="org.example.finalid"')
        self.assertEqual(self.inspect(xml, "org.example.finalid"), [])

    def test_relative_launcher_is_rejected_when_id_can_change(self):
        xml = MANIFEST.replace('android:name="dev.nemeda.deadbutton.MainActivity"', 'android:name=".MainActivity"')
        self.assertTrue(any("MainActivity" in issue for issue in self.inspect(xml)))

    def test_backup_or_debug_flags_are_rejected(self):
        for old, new, expected in [
            ('allowBackup="false"', 'allowBackup="true"', "allowBackup"),
            ('fullBackupContent="false"', 'fullBackupContent="true"', "fullBackupContent"),
            ('usesCleartextTraffic="false"', 'usesCleartextTraffic="true"', "usesCleartextTraffic"),
            ("<application", '<application android:debuggable="true"', "debuggable"),
            ("<application", '<application android:testOnly="true"', "testOnly"),
        ]:
            with self.subTest(expected=expected):
                self.assertTrue(any(expected in issue for issue in self.inspect(MANIFEST.replace(old, new))))

    def test_malformed_manifest_reports_failure(self):
        self.assertTrue(self.inspect("<manifest"))

    def bundle(self, extra_entries=()):
        path = self.root / "app-release.aab"
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr("BundleConfig.pb", b"fixture")
            archive.writestr("base/manifest/AndroidManifest.xml", b"fixture protobuf")
            for name in extra_entries:
                archive.writestr(name, b"fixture")
        return path

    def test_unsigned_bundle_container_passes_the_unsigned_gate(self):
        self.assertEqual(verify_release.inspect_unsigned_aab(self.bundle()), [])

    def test_signature_markers_cannot_pass_the_unsigned_gate(self):
        path = self.bundle(["META-INF/OWNER.SF", "META-INF/OWNER.RSA"])
        self.assertTrue(any("signed" in issue for issue in verify_release.inspect_unsigned_aab(path)))

    def test_non_bundle_zip_is_rejected(self):
        path = self.root / "wrong.aab"
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr("readme.txt", "not a bundle")
        self.assertTrue(verify_release.inspect_unsigned_aab(path))

    def test_invalid_bundle_container_reports_failure(self):
        path = self.root / "wrong.aab"
        path.write_text("not a zip", encoding="utf-8")
        self.assertTrue(verify_release.inspect_unsigned_aab(path))


if __name__ == "__main__":
    unittest.main()
