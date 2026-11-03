#!/usr/bin/env python3
"""Pack a ui_qml module dir into a .lgx archive identical to the CI release.

Layout produced (verified byte-for-byte against release manifests):
  manifest.json                     top manifest + merkle "hashes"
  assets/icon.png                   256x256 PNG
  assets/lidl/<provider>.lidl       dependency interface contract
  variants/<variant>/metadata.json  normalized module metadata
  variants/<variant>/qml/...        module QML tree + generated qmldir
  variants/<variant>/src/icons/icon.png

Usage: pack-ui-lgx.py <module-dir> <provider-lidl> <out.lgx> [variant ...]
"""
import hashlib
import io
import json
import os
import sys
import tarfile


def sha_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def leaf_hash(files: dict) -> str:
    """files: {rel_path: bytes} -> sha256 over 'rel\0hex\n' sorted entries."""
    concat = b""
    for rel in sorted(files):
        concat += rel.encode() + b"\0" + sha_bytes(files[rel]).encode() + b"\n"
    return hashlib.sha256(concat).hexdigest()


def parent_hash(children: dict) -> str:
    concat = b""
    for name in sorted(children):
        concat += name.encode() + b"\0" + children[name].encode() + b"\n"
    return hashlib.sha256(concat).hexdigest()


def collect(root: str) -> dict:
    files = {}
    for dp, _, fns in os.walk(root):
        for fn in fns:
            full = os.path.join(dp, fn)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            files[rel] = open(full, "rb").read()
    return files


def main() -> int:
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    module_dir, provider_lidl, out_path = sys.argv[1:4]
    variants = sys.argv[4:] or ["darwin-arm64"]

    meta = json.load(open(os.path.join(module_dir, "metadata.json")))
    name = meta["name"]
    icon_rel = meta["icon"]
    icon = open(os.path.join(module_dir, icon_rel), "rb").read()
    assert icon[:8] == b"\x89PNG\r\n\x1a\n", "icon must be PNG"

    qml_root = os.path.join(module_dir, "src", "qml")
    qml_files = collect(qml_root)
    qml_files["qmldir"] = f"module com.logos.module.{name}\n".encode()

    lidl_name = os.path.basename(provider_lidl)

    tree = {}  # arcname -> bytes
    tree["assets/icon.png"] = icon
    tree[f"assets/lidl/{lidl_name}"] = open(provider_lidl, "rb").read()

    for v in variants:
        vmeta = dict(meta)
        vmeta["interface"] = "universal"
        vmeta.setdefault("codegen", {})
        for rel, data in qml_files.items():
            tree[f"variants/{v}/qml/{rel}"] = data
        tree[f"variants/{v}/metadata.json"] = json.dumps(vmeta, indent=2).encode()
        tree[f"variants/{v}/src/icons/icon.png"] = icon

    # merkle tree (matches logos-package computeLeafDirectoryHash / Parent)
    assets_files = {k[len("assets/"):]: v for k, v in tree.items() if k.startswith("assets/")}
    hashes = {"assets": leaf_hash(assets_files)}
    variant_children = {}
    for v in variants:
        vfiles = {k[len(f"variants/{v}/"):]: b for k, b in tree.items() if k.startswith(f"variants/{v}/")}
        variant_children[v] = leaf_hash(vfiles)
        hashes[f"variants/{v}"] = variant_children[v]
    hashes["variants"] = parent_hash(variant_children)
    hashes["root"] = parent_hash({"assets": hashes["assets"], "variants": hashes["variants"]})

    manifest = {
        "author": meta["author"],
        "category": meta.get("category", "uncategorized"),
        "dependencies": meta.get("dependencies", []),
        "description": meta["description"],
        "display_name": meta.get("display_name", name),
        "hashes": hashes,
        "icon": "assets/icon.png",
        "main": {},
        "manifestVersion": "0.6.0",
        "name": name,
        "type": meta["type"],
        "version": meta["version"],
        "view": meta["view"],
    }
    tree["manifest.json"] = json.dumps(manifest, indent=2).encode()

    with tarfile.open(out_path, "w:gz") as tf:
        for arcname in sorted(tree):
            data = tree[arcname]
            info = tarfile.TarInfo(arcname)
            info.size = len(data)
            tf.addfile(info, io.BytesIO(data))
    print(f"wrote {out_path} ({len(tree)} entries, {os.path.getsize(out_path)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
