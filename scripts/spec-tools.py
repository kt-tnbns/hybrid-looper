#!/usr/bin/env python3
"""spec-tools — mechanizes the one rule: Architect names everything, Executor invents nothing.

Reads the names manifest from a feature's TECH_SPEC.md — a fenced block:

    ```names-manifest
    src/foo/foo.entity.ts: Foo(class), FooValue(interface), CreateFooData(interface)
    src/foo/foo.repository.port.ts: FooRepositoryPort(abstract-class)
    src/foo/foo-status.ts: FooStatus(const), FooStatus(type)
    ```

Kinds: class (default) | abstract-class | interface | type | const | enum | function

Subcommands:
    scaffold [feature]   create missing manifest files with correctly-named empty stubs
    audit    [feature]   verify code matches manifest both ways:
                           MISSING  — manifest symbol not exported in code (Executor skipped it)
                           INVENTED — exported symbol in manifest files not in manifest (Executor named something)
                         exits 1 if either list is non-empty (gate-able)

Feature resolved like handoff-log.sh: arg → git branch containing exactly one
feature-dir name → ACTIVE file.

⟨PLUG⟩ EXPORT_RE and STUBS target TypeScript/JavaScript. For another language,
swap the regex (what counts as "an exported symbol") and the stub bodies —
the manifest format and both subcommands stay the same.
Features dir: $HYBRID_FEATURES_DIR, else <git-root>/.cursor/features
"""
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(
    subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip()
    or "."
)
FEATURES = Path(os.environ.get("HYBRID_FEATURES_DIR") or (ROOT / ".cursor" / "features"))

STUBS = {
    "class": "export class {n} {{}}\n",
    "abstract-class": "export abstract class {n} {{}}\n",
    "interface": "export interface {n} {{}}\n",
    "type": "export type {n} = unknown; // TODO(spec): define\n",
    "const": "export const {n} = {{}} as const; // TODO(spec): define\n",
    "enum": "export enum {n} {{}}\n",
    "function": "export function {n}(): void {{}} // TODO(spec): implement\n",
}
EXPORT_RE = re.compile(
    r"^export\s+(?:abstract\s+)?(?:class|interface|type|const|enum|(?:async\s+)?function)\s+([A-Za-z0-9_]+)",
    re.M,
)


def resolve_feature(arg):
    if arg:
        return arg
    branch = subprocess.run(
        ["git", "-C", str(ROOT), "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True, text=True
    ).stdout.strip()
    if branch and FEATURES.is_dir():
        hits = [d.name for d in FEATURES.iterdir() if d.is_dir() and d.name != "_archive" and d.name in branch]
        if len(hits) == 1:
            return hits[0]
    active = FEATURES / "ACTIVE"
    if active.is_file():
        return active.read_text().strip()
    sys.exit("ERROR: cannot resolve feature (no arg, no branch match, no ACTIVE)")


def load_manifest(feature):
    spec = FEATURES / feature / "TECH_SPEC.md"
    if not spec.is_file():
        sys.exit(f"ERROR: {spec} not found")
    m = re.search(r"```names-manifest\n(.*?)```", spec.read_text(), re.S)
    if not m:
        sys.exit(f"ERROR: no ```names-manifest``` block in {spec}")
    manifest = {}  # path -> [(symbol, kind)]
    for line in m.group(1).splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        path, _, syms = line.partition(":")
        entries = []
        for tok in filter(None, (s.strip() for s in syms.split(","))):
            sm = re.fullmatch(r"([A-Za-z0-9_]+)(?:\(([a-z-]+)\))?", tok)
            if not sm:
                sys.exit(f"ERROR: bad manifest token {tok!r} in line: {line}")
            entries.append((sm.group(1), sm.group(2) or "class"))
        manifest[path.strip()] = entries
    return manifest


def scaffold(feature):
    created = skipped = 0
    for rel, entries in load_manifest(feature).items():
        f = ROOT / rel
        if f.exists():
            skipped += 1
            continue
        f.parent.mkdir(parents=True, exist_ok=True)
        body = "".join(STUBS.get(kind, STUBS["class"]).format(n=name) for name, kind in entries)
        f.write_text(body)
        created += 1
        print(f"created {rel}")
    print(f"scaffold: {created} created, {skipped} already existed")


def audit(feature):
    manifest = load_manifest(feature)
    missing, invented = [], []
    manifest_syms = {(rel, name) for rel, entries in manifest.items() for name, _ in entries}
    for rel, entries in manifest.items():
        f = ROOT / rel
        if not f.is_file():
            missing.extend(f"{rel} :: {name} (file missing)" for name, _ in entries)
            continue
        exported = set(EXPORT_RE.findall(f.read_text()))
        missing.extend(f"{rel} :: {name}" for name, _ in entries if name not in exported)
    # Reverse: exported symbols in manifest files not declared in the manifest.
    for rel in manifest:
        f = ROOT / rel
        if not f.is_file():
            continue
        for name in set(EXPORT_RE.findall(f.read_text())):
            if (rel, name) not in manifest_syms:
                invented.append(f"{rel} :: {name}")
    for title, items in (("MISSING (spec'd, not implemented)", missing), ("INVENTED (implemented, not spec'd)", invented)):
        if items:
            print(f"\n✗ {title}:")
            for i in sorted(items):
                print(f"  - {i}")
    if missing or invented:
        print(f"\naudit FAILED: {len(missing)} missing, {len(invented)} invented")
        sys.exit(1)
    print(f"audit OK: {len(manifest_syms)} symbols across {len(manifest)} files match the manifest")


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in ("scaffold", "audit"):
        sys.exit(__doc__.strip())
    cmd, arg = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else None)
    feature = resolve_feature(arg)
    print(f"feature: {feature}")
    (scaffold if cmd == "scaffold" else audit)(feature)
