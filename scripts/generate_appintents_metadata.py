#!/usr/bin/env python3
"""Generates Xcode 26-compatible Metadata.appintents for VoiceClicker.app and VoiceClickerWidget.appex
from Swift compiler .swiftconstvalues JSON output on Linux.
"""
import json
import sys
from pathlib import Path

TOOLS_VERSION = "17F113"
APP_BUNDLE_ID = "com.voiceclicker.glass.ios"
WIDGET_BUNDLE_ID = "com.voiceclicker.glass.ios.widget"
SHARED_BUNDLE_IDS = sorted([APP_BUNDLE_ID, WIDGET_BUNDLE_ID])

SYSTEM_PROTOCOLS = {
    "AppIntents.AudioRecordingIntent": "com.apple.link.systemProtocol.AudioRecording",
    "AppIntents.LiveActivityIntent": "com.apple.link.systemProtocol.SessionStarting",
}
OUTPUT_FLAGS = {
    "AppIntents.IntentResult": 0,
    "AppIntents.ProvidesDialog": 4,
}


def prop(entry, label):
    return next((p for p in entry.get("properties", []) if p.get("label") == label), None)


def literal(p):
    if p is None:
        return None
    if p.get("valueKind") == "RawLiteral":
        return p.get("value")
    return None


def localized(key):
    return {"alternatives": [], "key": key}


def output_flags(entry):
    flags = 0
    for alias in entry.get("associatedTypeAliases", []):
        if alias.get("typeAliasName") != "PerformResult":
            continue
        for proto in alias.get("opaqueTypeProtocolRequirements", []):
            flags |= OUTPUT_FLAGS.get(proto, 0)
    return flags


def build_actions(entries):
    actions = {}
    for entry in entries:
        conformances = entry.get("conformances", [])
        if "AppIntents.AppIntent" not in conformances:
            continue
        fq_name = entry["typeName"]
        identifier = fq_name.split(".")[-1]
        mangled = entry["mangledTypeName"]
        title = literal(prop(entry, "title")) or identifier
        opens_app = literal(prop(entry, "openAppWhenRun")) == "true"
        discoverable = literal(prop(entry, "isDiscoverable")) != "false"

        protocols = sorted(
            SYSTEM_PROTOCOLS[c] for c in conformances if c in SYSTEM_PROTOCOLS
        )
        protocol_metadata = [item for p in protocols for item in (p, {"empty": {}})]
        by_bundle = {bid: mangled for bid in SHARED_BUNDLE_IDS}

        actions[identifier] = {
            "assistantDefinedSchemaTraits": [],
            "assistantDefinedSchemas": [],
            "authenticationPolicy": 0,
            "availabilityAnnotations": {"LNPlatformNameWildcard": {"introducedVersion": "*"}},
            "effectiveBundleIdentifiers": [],
            "fullyQualifiedTypeName": fq_name,
            "identifier": identifier,
            "isAuthPolExplicit": False,
            "isDiscoverable": discoverable,
            "mangledTypeName": mangled,
            "mangledTypeNameByBundleIdentifier": by_bundle,
            "mangledTypeNameByBundleIdentifierV2": by_bundle,
            "mangledTypeNameV2": mangled,
            "openAppWhenRun": opens_app,
            "outputFlags": output_flags(entry),
            "parameters": [],
            "presentationStyle": 0,
            "requiredCapabilities": [],
            "supportedModes": 2 if opens_app else 1,
            "systemProtocolMetadata": protocol_metadata,
            "systemProtocolMetadataV2": protocol_metadata,
            "systemProtocols": protocols,
            "title": localized(title),
            "typeSpecificMetadata": [],
            "visibilityMetadata": {"assistantOnly": False, "isDiscoverable": discoverable},
        }
    return actions


def main():
    if len(sys.argv) < 4:
        sys.exit("Usage: generate_appintents_metadata.py <constvalues.json> <app_dir> <ext_dir>")

    const_path = Path(sys.argv[1])
    app_dir = Path(sys.argv[2])
    ext_dir = Path(sys.argv[3])

    entries = json.loads(const_path.read_text(encoding="utf-8"))
    actions = build_actions(entries)
    if not actions:
        sys.exit(f"Error: no AppIntent entries found in {const_path}")

    payload = {
        "actions": actions,
        "assistantEntities": [],
        "assistantIntentNegativePhrases": [],
        "assistantIntents": [],
        "autoShortcuts": [],
        "entities": {},
        "enums": [],
        "generator": {"name": "xcode-tools", "version": TOOLS_VERSION},
        "negativePhrases": [],
        "queries": {},
        "shortcutTileColor": 14,
        "version": 1,
    }
    actions_json = json.dumps(payload, indent=4, sort_keys=True, ensure_ascii=False) + "\n"
    version_json = '{\n  "version" : "3.0",\n  "toolsVersion" : "%s"\n}\n' % TOOLS_VERSION

    for bundle_dir in (app_dir, ext_dir):
        meta_dir = bundle_dir / "Metadata.appintents"
        meta_dir.mkdir(parents=True, exist_ok=True)
        (meta_dir / "extract.actionsdata").write_text(actions_json, encoding="utf-8")
        (meta_dir / "version.json").write_text(version_json, encoding="utf-8")

    print(f"Generated Metadata.appintents for app & widget: {', '.join(sorted(actions))}")


if __name__ == "__main__":
    main()
