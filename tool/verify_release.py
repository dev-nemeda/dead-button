#!/usr/bin/env python3
"""Read-only release preflight. No key creation, signing, uploads, or SDK calls.

Default: inspect source manifests, store copy limits, and graphic templates.
Optional: inspect a merged release XML manifest and unsigned AAB container.
This is not a substitute for bundletool validation or native device tests.
"""

import argparse
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET
import zipfile


ANDROID = "{http://schemas.android.com/apk/res/android}"
MINIMUM_TARGET = 36  # Official requirement checked on 2026-11-10; docs/release/1.1/requirements.md.
LAUNCHER = "dev.nemeda.deadbutton.MainActivity"
FALSE_VALUES = {"false", "0", "0x0"}
ALLOWED_PERMISSIONS = {"android.permission.VIBRATE"}
# The merge XML uses the enum name; bundletool dumps PROTECTION_SIGNATURE as hex.
SIGNATURE_LEVELS = {"signature", "0x00000002"}


def inspect_manifest(path, application_id=None, *, require_sdk=True, version="1.1.0", version_code=110):
    """Return findings from a source/merged XML manifest, including dependencies."""
    issues = []
    try:
        manifest = ET.parse(path).getroot()
    except (OSError, ET.ParseError) as error:
        return [f"Cannot read manifest XML: {error}"]
    if manifest.tag != "manifest":
        return ["Expected a manifest root element."]
    if application_id is not None and manifest.get("package") != application_id:
        issues.append("Manifest applicationId does not match the owner-selected applicationId.")
    if require_sdk:
        sdk = manifest.find("uses-sdk")
        if sdk is None:
            issues.append("Merged release manifest has no uses-sdk build evidence.")
        else:
            try:
                if int(sdk.get(ANDROID + "targetSdkVersion", "0")) < MINIMUM_TARGET:
                    issues.append(f"targetSdk must be at least {MINIMUM_TARGET} for this submission date.")
                if int(sdk.get(ANDROID + "minSdkVersion", "0")) <= 0:
                    issues.append("minSdkVersion must be a positive API level.")
            except ValueError:
                issues.append("Manifest SDK levels must be explicit numeric release API levels.")
        if manifest.get(ANDROID + "versionName") != version:
            issues.append(f"versionName must match the intended release {version}.")
        try:
            observed_code = int(manifest.get(ANDROID + "versionCode", "0"))
            if observed_code <= 0:
                issues.append("versionCode must be positive and unused in Play Console.")
            elif observed_code != version_code:
                issues.append(f"versionCode must match the intended build {version_code}; observed {observed_code}.")
        except ValueError:
            issues.append("versionCode must be a positive integer.")
    internal_receiver_permission = (
        manifest.get("package", "") + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"
    )
    declared_internal = any(
        node.get(ANDROID + "name") == internal_receiver_permission
        and node.get(ANDROID + "protectionLevel") in SIGNATURE_LEVELS
        for node in manifest.findall("permission")
    )
    for permission in manifest:
        if permission.tag.startswith("uses-permission"):
            name = permission.get(ANDROID + "name", "<unnamed permission>")
            is_internal = declared_internal and name == internal_receiver_permission
            if name not in ALLOWED_PERMISSIONS and not is_internal:
                issues.append(f"Unexpected release permission: {name}")
    if manifest.find("instrumentation") is not None:
        issues.append("A release manifest must not contain instrumentation.")
    applications = manifest.findall("application")
    if len(applications) != 1:
        return issues + ["Expected exactly one application element."]
    application = applications[0]
    for flag in ("allowBackup", "fullBackupContent", "usesCleartextTraffic"):
        if application.get(ANDROID + flag) not in FALSE_VALUES:
            issues.append(f"Application {flag} must be explicitly false.")
    if not application.get(ANDROID + "dataExtractionRules"):
        issues.append("Application dataExtractionRules must explicitly exclude local data from transfer.")
    for flag in ("debuggable", "testOnly"):
        if application.get(ANDROID + flag, "false") not in FALSE_VALUES:
            issues.append(f"Application {flag} must not be enabled.")
    launchers = []
    for component in application:
        if component.tag not in {"activity", "activity-alias", "service", "receiver", "provider"}:
            continue
        has_launcher_filter = any(
            intent.find(f"action[@{ANDROID}name='android.intent.action.MAIN']") is not None
            and intent.find(f"category[@{ANDROID}name='android.intent.category.LAUNCHER']") is not None
            for intent in component.findall("intent-filter")
        )
        if has_launcher_filter:
            launchers.append(component)
        # AndroidX's profiling receiver is reachable only by platform DUMP callers
        # (signature/privileged/development). Never generalize this to other receivers.
        guarded_profile_receiver = (
            component.tag == "receiver"
            and component.get(ANDROID + "name") == "androidx.profileinstaller.ProfileInstallReceiver"
            and component.get(ANDROID + "permission") == "android.permission.DUMP"
        )
        if component.get(ANDROID + "exported") == "true" and not has_launcher_filter and not guarded_profile_receiver:
            issues.append(f"Unexpected exported component: {component.get(ANDROID + 'name', component.tag)}")
    if len(launchers) != 1 or launchers[0].get(ANDROID + "name") != LAUNCHER:
        issues.append(f"Expected one fully qualified launcher {LAUNCHER} so applicationId can change safely.")
    elif launchers[0].get(ANDROID + "exported") != "true":
        issues.append("The launcher activity must be exported for Android to start it.")
    return issues


def inspect_unsigned_aab(path):
    """Check container structure/signature absence, not protobuf or APK validity."""
    try:
        with zipfile.ZipFile(path) as bundle:
            names = set(bundle.namelist())
            issues = []
            for required in ("BundleConfig.pb", "base/manifest/AndroidManifest.xml"):
                if required not in names:
                    issues.append(f"AAB is missing {required}.")
            if any(re.fullmatch(r"META-INF/[^/]+\.(?:SF|RSA|DSA|EC)", name, re.IGNORECASE) for name in names):
                issues.append("AAB appears signed; this gate expects the unsigned review artifact.")
            if bundle.testzip() is not None:
                issues.append("AAB has a corrupt ZIP entry.")
            return issues
    except (OSError, zipfile.BadZipFile, RuntimeError) as error:
        return [f"Cannot inspect AAB container: {error}"]


def inspect_sources(root):
    """Validate source privacy boundaries and human-maintained store constraints."""
    issues = inspect_manifest(root / "android/app/src/main/AndroidManifest.xml", require_sdk=False)
    release_manifest = root / "android/app/src/release/AndroidManifest.xml"
    if release_manifest.exists():
        issues.append("A new release overlay needs manual review; this preflight only checks the main source manifest.")
    rules_path = root / "android/app/src/main/res/xml/data_extraction_rules.xml"
    try:
        rules = ET.parse(rules_path).getroot()
        domains = {"root", "file", "database", "sharedpref", "external", "device_root", "device_file", "device_database", "device_sharedpref"}
        for transport in ("cloud-backup", "device-transfer"):
            element = rules.find(transport)
            excluded = set() if element is None else {
                child.get("domain") for child in element.findall("exclude") if child.get("path") == "."
            }
            if not domains <= excluded:
                issues.append(f"Backup rules must exclude all app-data domains for {transport}.")
    except (OSError, ET.ParseError) as error:
        issues.append(f"Cannot read backup rules: {error}")
    for locale in ("de-DE", "en-US"):
        for name, limit in (("title", 30), ("short-description", 80), ("full-description", 4000)):
            path = root / "store/listing" / locale / f"{name}.txt"
            try:
                content = path.read_text(encoding="utf-8").strip()
                if not content or len(content) > limit:
                    issues.append(f"{path.relative_to(root)} must contain 1–{limit} characters; got {len(content)}.")
            except OSError as error:
                issues.append(f"Cannot read listing: {error}")
    for name, width, height in (("icon-template.svg", 512, 512), ("feature-graphic-template.svg", 1024, 500), ("phone-screenshot-template.svg", 1080, 1920), ("tablet-screenshot-template.svg", 1920, 1200)):
        path = root / "store/graphics" / name
        try:
            svg = ET.parse(path).getroot()
            if svg.get("viewBox") != f"0 0 {width} {height}":
                issues.append(f"{name} must use the documented {width}×{height} viewBox.")
            if "TEMPLATE" not in "".join(svg.itertext()):
                issues.append(f"{name} must visibly identify itself as TEMPLATE.")
        except (OSError, ET.ParseError) as error:
            issues.append(f"Cannot read graphic template: {error}")
    return issues


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--merged-manifest", type=Path, help="Text XML from processReleaseMainManifest or bundletool dump manifest")
    parser.add_argument("--application-id", default="ch.nemeda.deadbutton", help="Owner-finalized identity expected in the built manifest")
    parser.add_argument("--version", default="1.1.0")
    parser.add_argument("--version-code", type=int, default=110, help="Expected release build number; separately check Play Console uniqueness")
    parser.add_argument("--aab", type=Path, help="Unsigned review AAB; signed upload artifacts are intentionally rejected")
    args = parser.parse_args(argv)
    issues = inspect_sources(args.root)
    if args.merged_manifest:
        issues.extend(inspect_manifest(args.merged_manifest, args.application_id, version=args.version, version_code=args.version_code))
    if args.aab:
        issues.extend(inspect_unsigned_aab(args.aab))
    if issues:
        for issue in issues:
            print(f"FAIL: {issue}", file=sys.stderr)
        return 1
    print("PASS: source manifest, backup exclusions, listing lengths, labeled SVG template dimensions.")
    if args.merged_manifest:
        print("PASS: supplied release XML manifest identity/version/API, permission and component checks.")
    else:
        print("NOT CHECKED: merged release manifest; source checks do not inspect dependency manifest additions.")
    if args.aab:
        print("PASS: supplied unsigned AAB ZIP structure, integrity and signature absence (not bundletool validation).")
    else:
        print("NOT CHECKED: unsigned AAB artifact.")
    print("NOT CHECKED: upload certificate, Play Console, 16 KB runtime compatibility or native devices.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
