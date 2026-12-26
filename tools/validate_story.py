#!/usr/bin/env python3
"""
Story & Resource Integrity Validator for "Polish Agent in Russia" (Godot 4.x).
Run from repository root:
    python tools/validate_story.py

Checks:
  1. Valid JSON syntax and root array structure across godot/Story/**/*.json.
  2. Simulation of JSONDialogueLoader monotonic node graph (ensures 0 collisions).
  3. All referenced characters, expressions, backgrounds, cutscenes, CGs, audio, and scenes exist.
  4. All commands and minigame names are supported by JSONDialogueLoader & ScenePlayer.
  5. All jump targets resolve to existing marks in the same file.
  6. Manifest (main_story.json) nodes point to existing scenes.
"""

import glob
import json
import os
import re
import sys
from collections import defaultdict

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT_DIR = os.path.join(REPO_ROOT, "godot")

CHARACTER_ALIASES = {
    "Марек": "marek",
    "Командир": "chief",
    "worker_1": "worker",
}

VALID_COMMANDS = {
    "background",
    "scene",
    "end_scene",
    "restart_scene",
    "jump",
    "mark",
    "transition",
    "cutscene",
    "minigame",
    "set",
    "unlock",
    "achievement",
    "shake",
    "wait",
    "cinematic",
    "camera",
}

VALID_MINIGAMES = {
    "factory_jam", "jam_factory", "расфасовка",
    "card_game", "cards", "карты", "21", "очки",
    "cooking", "varka", "варка",
}

VALID_TRANSITIONS = {"", "fade_in", "fade_out"}


def res_exists(res_path: str) -> bool:
    if not res_path:
        return False
    p = res_path[6:] if res_path.startswith("res://") else res_path
    return os.path.exists(os.path.join(GODOT_DIR, p.replace("/", os.sep)))


def load_characters() -> dict:
    chars = {}
    for path in glob.glob(os.path.join(GODOT_DIR, "Characters", "*.tres")):
        txt = open(path, encoding="utf-8", errors="ignore").read()
        ext = {}
        for m in re.finditer(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', txt):
            ext[m.group(2)] = m.group(1)
        cid_m = re.search(r'^id\s*=\s*"([^"]+)"', txt, re.M)
        cid = cid_m.group(1) if cid_m else os.path.splitext(os.path.basename(path))[0]
        exprs = {}
        img_m = re.search(r"images\s*=\s*\{([^}]*)\}", txt, re.S)
        if img_m:
            for em in re.finditer(r'"([^"]+)"\s*:\s*(?:ExtResource\("([^"]+)"\)|null)', img_m.group(1)):
                exprs[em.group(1)] = ext.get(em.group(2), None) if em.group(2) else None
        chars[cid] = {"file": os.path.basename(path), "expressions": exprs}
    return chars


def load_backgrounds() -> dict:
    bgs = {}
    for path in glob.glob(os.path.join(GODOT_DIR, "Backgrounds", "*.tres")):
        txt = open(path, encoding="utf-8", errors="ignore").read()
        ext = {}
        for m in re.finditer(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', txt):
            ext[m.group(2)] = m.group(1)
        bid_m = re.search(r'^id\s*=\s*"([^"]+)"', txt, re.M)
        tex_m = re.search(r'^texture\s*=\s*ExtResource\("([^"]+)"\)', txt, re.M)
        bid = bid_m.group(1) if bid_m else os.path.splitext(os.path.basename(path))[0]
        bgs[bid] = {"file": os.path.basename(path), "texture": ext.get(tex_m.group(1), "") if tex_m else ""}
    return bgs


def simulate_dialogue_graph(data: list, rel: str, errors: list) -> None:
    """Mirrors JSONDialogueLoader._build_tree to verify 0 ID collisions and valid edges."""
    KEY_END = -1
    KEY_RESTART = -2
    next_id = [0]
    nodes = {}
    jump_points = {}
    unresolved = []

    def alloc_id():
        nid = next_id[0]
        next_id[0] += 1
        return nid

    def put_node(nid, node):
        if nid in nodes:
            errors.append(f"{rel}: graph node ID collision at {nid}")
        nodes[nid] = node

    def add_mark(mname, idx):
        if mname in jump_points:
            return
        jump_points[mname] = idx
        nonlocal unresolved
        rem = []
        for jn in unresolved:
            if jn["jump_point"] == mname:
                jn["next"] = idx
            else:
                rem.append(jn)
        unresolved = rem

    def proc(block, exit_target):
        entry_id = -1
        prev_seq = None
        pending = []

        for item in block:
            if not isinstance(item, dict):
                continue
            t = str(item.get("type", ""))
            if t == "command" and str(item.get("name", "")) == "mark":
                args = item.get("args", [])
                if args and str(args[0]):
                    pending.append(str(args[0]))
                continue

            if t in ("choice", "if"):
                nid = alloc_id()
                jid = alloc_id()
                join_node = {"kind": "pass", "next": exit_target}
                put_node(jid, join_node)

                if t == "choice":
                    targets = []
                    for opt in item.get("options", []):
                        if isinstance(opt, dict):
                            targets.append(proc(opt.get("children", []), jid))
                    node = {"kind": "choice", "next": jid, "targets": targets}
                else:
                    targets = [proc(item.get("then", []), jid)]
                    for ef in item.get("elif", []):
                        if isinstance(ef, dict):
                            targets.append(proc(ef.get("then", []), jid))
                    if "else" in item:
                        targets.append(proc(item.get("else", []), jid))
                    node = {"kind": "if", "next": jid, "targets": targets}

                put_node(nid, node)
                if entry_id == -1:
                    entry_id = nid
                for m in pending:
                    add_mark(m, nid)
                pending.clear()
                if prev_seq is not None:
                    prev_seq["next"] = nid
                prev_seq = join_node
                continue

            if t == "dialogue":
                node = {"kind": "dialogue", "next": exit_target}
            elif t == "command":
                cname = str(item.get("name", ""))
                args = item.get("args", [])
                if cname not in VALID_COMMANDS or (cname == "cinematic" and not args):
                    continue
                if cname in ("scene", "end_scene"):
                    node = {"kind": "scene", "next": KEY_END}
                elif cname == "restart_scene":
                    node = {"kind": "restart", "next": KEY_RESTART}
                elif cname == "jump":
                    jp = str(args[0]) if args else ""
                    if jp in jump_points:
                        node = {"kind": "jump", "next": jump_points[jp]}
                    else:
                        node = {"kind": "jump", "next": KEY_END, "jump_point": jp}
                        unresolved.append(node)
                else:
                    node = {"kind": "cmd", "next": exit_target}
            else:
                continue

            nid = alloc_id()
            put_node(nid, node)
            if entry_id == -1:
                entry_id = nid
            for m in pending:
                add_mark(m, nid)
            pending.clear()
            if prev_seq is not None:
                prev_seq["next"] = nid
            if node["kind"] in ("jump", "scene", "restart"):
                prev_seq = None
            else:
                prev_seq = node

        if pending:
            target = exit_target
            if target == KEY_END:
                target = alloc_id()
                end_pass = {"kind": "pass", "next": KEY_END}
                put_node(target, end_pass)
                if prev_seq is not None:
                    prev_seq["next"] = target
                if entry_id == -1:
                    entry_id = target
            for m in pending:
                add_mark(m, target)
            pending.clear()

        return entry_id if entry_id != -1 else exit_target

    proc(data, KEY_END)

    if nodes and 0 not in nodes:
        errors.append(f"{rel}: entry node 0 missing from compiled graph")
    for nid, n in nodes.items():
        nxt = n.get("next", KEY_END)
        if nxt not in (KEY_END, KEY_RESTART) and nxt not in nodes:
            errors.append(f"{rel}: node {nid} has dangling next={nxt}")
        for tgt in n.get("targets", []):
            if tgt not in (KEY_END, KEY_RESTART) and tgt not in nodes:
                errors.append(f"{rel}: node {nid} has dangling branch target={tgt}")


def main() -> int:
    errors = []
    warnings = []

    chars = load_characters()
    bgs = load_backgrounds()

    # Check resource textures themselves
    for cid, info in chars.items():
        for expr, tex in info["expressions"].items():
            if tex is not None and not res_exists(tex):
                errors.append(f"Character {cid}.{expr}: missing texture '{tex}'")

    for bid, info in bgs.items():
        if not info["texture"] or not res_exists(info["texture"]):
            errors.append(f"Background {bid}: missing texture '{info['texture']}'")

    # Walk Story JSON files
    story_dir = os.path.join(GODOT_DIR, "Story")
    json_files = sorted(glob.glob(os.path.join(story_dir, "**", "*.json"), recursive=True))
    checked_scenes = 0

    for path in json_files:
        rel = os.path.relpath(path, GODOT_DIR).replace("\\", "/")
        if "Manifests/" in rel or rel.endswith("example_format.json"):
            continue
        try:
            data = json.load(open(path, encoding="utf-8"))
        except Exception as e:
            errors.append(f"{rel}: JSON parse error: {e}")
            continue
        if not isinstance(data, list):
            errors.append(f"{rel}: Root JSON must be an Array")
            continue

        checked_scenes += 1
        marks = set()
        jumps = set()

        def walk(block):
            for item in block:
                if not isinstance(item, dict):
                    continue
                t = item.get("type", "")
                evt = item.get("signal") or item.get("event")
                if isinstance(evt, dict):
                    ename = evt.get("name", "")
                    eargs = evt.get("args", [])
                    if ename in ("play_music", "play_sfx") and eargs:
                        if not res_exists(str(eargs[0])):
                            errors.append(f"{rel}: missing audio '{eargs[0]}'")
                    elif ename == "music_and_event" and eargs and str(eargs[0]) != "":
                        if not res_exists(str(eargs[0])):
                            errors.append(f"{rel}: missing audio '{eargs[0]}'")
                    elif ename == "shake_music_and_event" and len(eargs) > 1 and str(eargs[1]) != "":
                        if not res_exists(str(eargs[1])):
                            errors.append(f"{rel}: missing audio '{eargs[1]}'")
                    elif ename == "shake_and_play_sfx" and len(eargs) > 1:
                        if not res_exists(str(eargs[1])):
                            errors.append(f"{rel}: missing audio '{eargs[1]}'")

                if t == "dialogue":
                    ch = str(item.get("character", ""))
                    expr = str(item.get("expression") or item.get("mood") or "")
                    if ch and not ch.startswith("==="):
                        resolved = ch if ch in chars else CHARACTER_ALIASES.get(ch, "")
                        if not resolved or resolved not in chars:
                            errors.append(f"{rel}: unknown character '{ch}'")
                        elif expr and expr not in chars[resolved]["expressions"]:
                            warnings.append(f"{rel}: missing expression '{resolved}.{expr}'")
                elif t == "command":
                    name = str(item.get("name", ""))
                    args = item.get("args", [])
                    if name not in VALID_COMMANDS:
                        errors.append(f"{rel}: unsupported command '{name}'")
                    elif name == "background":
                        bg = str(args[0]) if args else ""
                        if bg and bg != "black" and bg not in bgs:
                            if not res_exists(bg) and not res_exists("res://" + bg):
                                errors.append(f"{rel}: missing background '{bg}'")
                    elif name == "scene":
                        sp = str(args[0]) if args else ""
                        if sp and sp not in ("next_scene", "WorldMap") and not res_exists(sp):
                            errors.append(f"{rel}: missing target scene '{sp}'")
                    elif name == "transition":
                        tr_name = str(args[0]) if args else ""
                        if tr_name not in VALID_TRANSITIONS:
                            warnings.append(f"{rel}: unknown transition '{tr_name}'")
                    elif name == "cutscene":
                        vp = str(args[0]) if args else ""
                        if vp:
                            if not vp.startswith("res://"):
                                vp = "res://Cutscenes/" + vp
                            if not vp.endswith((".ogv", ".webm")):
                                vp += ".ogv"
                            if not res_exists(vp):
                                errors.append(f"{rel}: missing cutscene '{vp}'")
                    elif name == "cinematic":
                        ip = str(args[0]) if args else ""
                        if ip and ip not in ("hide", "clear", "none"):
                            if not ip.startswith("res://") and "/" not in ip:
                                ip = "res://Story/CG/" + ip
                            if not res_exists(ip):
                                errors.append(f"{rel}: missing cinematic CG '{ip}'")
                    elif name == "minigame":
                        mg = str(args[0]) if args else ""
                        if mg not in VALID_MINIGAMES:
                            errors.append(f"{rel}: unknown minigame '{mg}'")
                    elif name == "mark" and args:
                        marks.add(str(args[0]))
                    elif name == "jump" and args:
                        jumps.add(str(args[0]))
                elif t == "choice":
                    for opt in item.get("options", []):
                        walk(opt.get("children", []))
                elif t == "if":
                    walk(item.get("then", []))
                    for ef in item.get("elif", []):
                        walk(ef.get("then", []))
                    if "else" in item:
                        walk(item.get("else", []))
                else:
                    errors.append(f"{rel}: unknown node type '{t}'")

        walk(data)
        simulate_dialogue_graph(data, rel, errors)
        for j in sorted(jumps - marks):
            errors.append(f"{rel}: unresolved jump target '{j}'")

    # Validate Manifest
    manifest_path = os.path.join(story_dir, "Manifests", "main_story.json")
    try:
        manifest = json.load(open(manifest_path, encoding="utf-8"))
        for loc in manifest.get("locations", []):
            for node in loc.get("nodes", []):
                sc = node.get("scene", "")
                if sc and not res_exists(sc):
                    errors.append(f"Manifest {loc.get('id')}.{node.get('id')}: missing scene '{sc}'")
    except Exception as e:
        errors.append(f"Manifest error: {e}")

    # Deduplicate for clean output
    errors = sorted(set(errors))
    warnings = sorted(set(warnings))

    print(f"Validated {checked_scenes} story scenes, {len(chars)} characters, {len(bgs)} backgrounds.")
    print(f"Errors: {len(errors)} | Warnings: {len(warnings)}")
    if errors:
        print("\n[ERRORS]")
        for e in errors:
            print("  -", e)
    if warnings:
        print("\n[WARNINGS]")
        for w in warnings:
            print("  -", w)

    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
