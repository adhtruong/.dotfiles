#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Manage curated per-domain macOS `defaults` settings in pinned/.

Each file in pinned/<domain>.json holds only the settings deliberately chosen
to track for that domain -- noise like telemetry IDs, timestamps, onboarding
flags and window geometry is filtered out by hand the first time a domain is
pinned. `apply` writes each key individually with `defaults write`, so
anything not listed is left untouched in the live domain -- unlike
`defaults import`, which replaces the entire domain and would wipe out
everything deliberately excluded.

Examples:
  ./manage-pinned.py apply --dry-run
  ./manage-pinned.py pin com.vorssaint.utils clipboardHistoryLimit
  ./manage-pinned.py verify
"""

from __future__ import annotations

import argparse
import json
import plistlib
import subprocess
import sys
from pathlib import Path
from typing import cast

Scalar = bool | int | float | str
PinnedValue = Scalar | list[object] | dict[str, Scalar]

PINNED_DIR = Path(__file__).parent / "pinned"


def scalar_args(value: Scalar) -> list[str]:
    """Type flag + value for a single scalar, as used both standalone and
    as a dict's sub-values (e.g. `-dict keyCode -int 4 ...`)."""
    if isinstance(value, bool):
        return ["-bool", "true" if value else "false"]
    if isinstance(value, int):
        return ["-int", str(value)]
    if isinstance(value, float):
        return ["-float", repr(value)]
    if isinstance(value, str):
        return ["-string", value]
    raise ValueError(f"unsupported scalar type: {type(value).__name__}")


def defaults_write_args(value: PinnedValue) -> list[str]:
    """The single source of truth for what this tool can write, and how.
    Used both to build `defaults write` commands and (by `pin`) to validate
    a value before it's saved, so a pinned file can never hold something
    `apply` would later fail to write."""
    if isinstance(value, list):
        if not value:
            return ["-array"]
        raise ValueError("non-empty arrays aren't supported")
    if isinstance(value, dict):
        args = ["-dict"]
        for sub_key, sub_value in value.items():
            args += [sub_key, *scalar_args(sub_value)]
        return args
    return scalar_args(value)


def live_values(domain: str) -> dict[str, PinnedValue]:
    result = subprocess.run(
        ["defaults", "export", domain, "-"], capture_output=True, check=True
    )
    return cast(dict[str, PinnedValue], plistlib.loads(result.stdout))


def load_pinned(domain: str) -> dict[str, PinnedValue]:
    path = PINNED_DIR / f"{domain}.json"
    if not path.exists():
        return {}
    with open(path) as f:
        return cast(dict[str, PinnedValue], json.load(f))


def save_pinned(domain: str, data: dict[str, PinnedValue]) -> Path:
    PINNED_DIR.mkdir(exist_ok=True)
    path = PINNED_DIR / f"{domain}.json"
    with open(path, "w") as f:
        json.dump(data, f, indent=2, sort_keys=True)
        f.write("\n")
    return path


def cmd_apply(dry_run: bool) -> None:
    json_paths = sorted(PINNED_DIR.glob("*.json"))
    if not json_paths:
        print(f"No .json files found in {PINNED_DIR}")
        return

    for json_path in json_paths:
        domain = json_path.stem
        data = load_pinned(domain)

        print(f"--- {domain} ({len(data)} keys) ---")
        for key, value in sorted(data.items()):
            write_args = defaults_write_args(value)
            cmd = ["defaults", "write", domain, key, *write_args]
            if dry_run:
                print(" ", " ".join(repr(c) if " " in c else c for c in cmd))
            else:
                subprocess.run(cmd, check=True)

    if not dry_run:
        print("Done. Restart affected apps to pick up changes.")


def cmd_pin(domain: str, keys: list[str]) -> None:
    live = live_values(domain)
    curated = load_pinned(domain)

    for key in keys:
        if key not in live:
            print(f"error: {key!r} not found in live domain {domain!r}")
            sys.exit(1)
        try:
            defaults_write_args(live[key])
        except ValueError as e:
            print(f"error: {key!r} can't be pinned ({e})")
            sys.exit(1)
        curated[key] = live[key]
        print(f"pinned {domain} {key} = {live[key]!r}")

    path = save_pinned(domain, curated)
    print(f"-> {path} ({len(curated)} keys)")


def cmd_verify() -> bool:
    """Compare every pinned value against the current live domain. Returns
    True if everything matches (safe to assume `apply` would be a no-op)."""
    json_paths = sorted(PINNED_DIR.glob("*.json"))
    if not json_paths:
        print(f"No .json files found in {PINNED_DIR}")
        return True

    all_ok = True
    for json_path in json_paths:
        domain = json_path.stem
        pinned = load_pinned(domain)
        live = live_values(domain)

        mismatches: list[tuple[str, str, PinnedValue, PinnedValue | None]] = []
        for key, value in pinned.items():
            if key not in live:
                mismatches.append((key, "MISSING in live domain", value, None))
            elif live[key] != value:
                mismatches.append((key, "DIFFERS", value, live[key]))

        status = "OK" if not mismatches else f"{len(mismatches)} MISMATCH(ES)"
        print(f"{domain}: {len(pinned)} keys -- {status}")
        for key, kind, pinned_val, live_val in mismatches:
            print(f"  [{kind}] {key}: pinned={pinned_val!r} live={live_val!r}")
            all_ok = False

    print()
    print("All settings match current live state." if all_ok else "Mismatches found -- run `pin` to update, or `apply` to push pinned values.")
    return all_ok


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Manage curated per-domain macOS `defaults` settings in pinned/."
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    apply_parser = subparsers.add_parser(
        "apply", help="Write every pinned/<domain>.json key via `defaults write`"
    )
    apply_parser.add_argument(
        "--dry-run", action="store_true", help="print commands instead of running them"
    )

    pin_parser = subparsers.add_parser(
        "pin", help="Pull current live value(s) into pinned/<domain>.json"
    )
    pin_parser.add_argument("domain", help="preference domain, e.g. com.vorssaint.utils")
    pin_parser.add_argument("keys", nargs="+", help="one or more keys to pin")

    subparsers.add_parser(
        "verify", help="Compare pinned values against the current live domain"
    )

    return parser


def main() -> None:
    parser = build_parser()
    args = parser.parse_args()

    if args.command == "apply":
        cmd_apply(dry_run=args.dry_run)
    elif args.command == "pin":
        cmd_pin(domain=args.domain, keys=args.keys)
    else:
        sys.exit(0 if cmd_verify() else 1)


if __name__ == "__main__":
    main()
