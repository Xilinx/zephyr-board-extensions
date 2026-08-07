#!/usr/bin/env python3
# Copyright (c) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: Apache-2.0

"""
Board DTS Regeneration Script

Regenerates <board_name>.dts and <board_name>.overlay files for all (or selected)
boards in the zephyr-board-extensions repo by:

  1. Running sdtgen to generate a System Device Tree (SDT) from per-board XSA files.
  2. Running `west lopper-command` (with ``-w`` set to the Zephyr repo root that contains
     ``west.yml``) to refresh board.dts / board.overlay under that tree, then copying the
     relevant artifacts into the extensions repo.
  3. Overwriting the originals in the board extension repo when generation succeeds, stripping
     ``phandle = <...>;`` lines from the copied ``.dts`` / ``.overlay`` text.
  4. Regenerating any configured board *variants* (see ``variants:`` in board_config.yaml) the
     same way, reusing the board's already-generated SDT — each variant gets its own lopper
     invocation (its own ``-o`` overlay, or none) and its own
     ``<board_name>_<variant_name>.dts`` / ``.overlay`` output files.
  5. Restoring the Zephyr repository working tree (git restore + git clean on Lopper-touched
     paths) so the manifest checkout is left clean.  Use --no-restore-zephyr to skip this step.

Usage:
    python regenerate_board_dts.py \\
        --board-ext-repo /path/to/zephyr-board-extensions \\
        --zephyr-workspace /path/to/zephyr-repo \\
        --sdtgen-path /path/to/sdtgen \\
        --config board_config.yaml \\
        [--boards board1,board2,...] \\
        [--work-dir /tmp/board_regen] \\
        [--lopper-path /path/to/lopper] \\
        [--dry-run]
"""

import argparse
import glob
import json
import logging
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    import yaml
except ImportError:
    print("ERROR: PyYAML is required. Install it with: pip install pyyaml")
    sys.exit(1)

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("regen")

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
EXTENSIONS_SUBDIR = "boards/extensions"
OVERLAYS_SUBDIR = "boards/zephyr_board_dts"
SDT_DIR_NAME = "sdt"
SDT_TOP_DTS = "system-top.dts"


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
def run_cmd(cmd, cwd=None, env_extra=None, dry_run=False):
    """Run a shell command with logging. Returns (returncode, stdout, stderr)."""
    log.info("  CMD: %s", cmd)
    if cwd:
        log.info("  CWD: %s", cwd)
    if dry_run:
        log.info("  [DRY-RUN] Skipping execution")
        return 0, "", ""

    env = os.environ.copy()
    if env_extra:
        env.update(env_extra)

    result = subprocess.run(
        cmd,
        cwd=cwd,
        shell=True,
        env=env,
        capture_output=True,
        text=True,
    )

    if result.stdout.strip():
        for line in result.stdout.strip().splitlines():
            log.debug("  STDOUT: %s", line)
    if result.stderr.strip():
        for line in result.stderr.strip().splitlines():
            log.debug("  STDERR: %s", line)

    return result.returncode, result.stdout, result.stderr


def find_xsa(support_dir):
    """Return the first .xsa file found inside *support_dir*, or None."""
    xsa_files = sorted(Path(support_dir).glob("*.xsa"))
    if xsa_files:
        return xsa_files[0]
    return None


def find_board_overlay(board_name, xsa_path, overlay_dir):
    """
    Auto-detect the board overlay .dts file from the overlays directory.

    Matching strategy (first match wins):
      1. Exact match on XSA stem  (e.g. tenzing2_se7.xsa -> tenzing2_se7.dts)
      2. Progressive suffix-stripping on XSA stem
         (e.g. vek385_base.xsa -> try vek385_base, then vek385 -> vek385.dts)
      3. Board-name prefix match
         (e.g. kcu105_mbv32 starts with 'kcu105' -> kcu105.dts)

    Returns the full Path to the overlay file, or None.
    """
    overlay_dir = Path(overlay_dir)
    if not overlay_dir.is_dir():
        return None

    # Collect available overlay stems, longest first for greedy matching
    overlay_stems = sorted(
        {p.stem for p in overlay_dir.glob("*.dts")},
        key=len, reverse=True,
    )
    if not overlay_stems:
        return None

    xsa_stem = Path(xsa_path).stem  # e.g. "tenzing2_se9_jumbo"

    # Step 1: exact XSA-stem match
    if xsa_stem in overlay_stems:
        return overlay_dir / f"{xsa_stem}.dts"

    # Step 2: progressive suffix stripping on XSA stem
    parts = xsa_stem.split("_")
    for i in range(len(parts) - 1, 0, -1):
        candidate = "_".join(parts[:i])
        if candidate in overlay_stems:
            return overlay_dir / f"{candidate}.dts"

    # Step 3: board-name prefix match (longest overlay stem first)
    for stem in overlay_stems:
        if board_name.startswith(stem):
            return overlay_dir / f"{stem}.dts"

    return None


def load_config(config_path):
    """Load the board-to-processor YAML config file."""
    with open(config_path, "r") as fh:
        data = yaml.safe_load(fh)
    return data or {}


def resolve_overlay_input(overlay_cfg, board_name, xsa, overlay_dir, log_prefix=""):
    """
    Resolve a ``board_overlay`` config value to a Path (or None), for either a board or one of
    its variants.

    - ``overlay_cfg == "none"`` (case-insensitive): overlay explicitly disabled.
    - ``overlay_cfg`` set to a filename: resolved relative to *overlay_dir*.
    - ``overlay_cfg`` unset (None): auto-detect from the XSA/board name via find_board_overlay.
    """
    if overlay_cfg and str(overlay_cfg).lower() == "none":
        log.info("  %sBoard overlay: explicitly disabled in config", log_prefix)
        return None

    if overlay_cfg:
        if not overlay_dir:
            log.warning("  %sboard_overlay set in config but no overlay dir available", log_prefix)
            return None
        candidate = overlay_dir / overlay_cfg
        if candidate.is_file():
            log.info("  %sBoard overlay (from config): %s", log_prefix, candidate)
            return candidate
        log.warning("  %sBoard overlay '%s' from config not found at %s", log_prefix, overlay_cfg, candidate)
        return None

    # Auto-detect
    if overlay_dir:
        found = find_board_overlay(board_name, xsa, overlay_dir)
        if found:
            log.info("  %sBoard overlay (auto-detected): %s", log_prefix, found)
        else:
            log.info("  %sNo matching board overlay found in %s", log_prefix, overlay_dir)
        return found
    return None


def zephyr_lopper_board_artifacts(zephyr_root: Path, processor: str):
    """
    Return (dts_path, overlay_path) under *zephyr_root* that west lopper-command updates.

    Must stay aligned with zephyr/scripts/west_commands/lopper_command.py board paths.
    Order of branches matters (e.g. psx_cortexr52 before generic cortexr52).
    """
    root = Path(zephyr_root).resolve()
    amd = root / "boards" / "amd"
    p = processor.lower()
    if "microblaze_riscv" in p:
        stem = amd / "mbv32" / "mbv32"
    elif "psx_cortexr52" in p:
        stem = amd / "versalnet_rpu" / "versalnet_rpu"
    elif "cortexr52" in p:
        stem = amd / "versal2_rpu" / "versal2_rpu"
    elif "psu_cortexr5" in p:
        stem = amd / "zynqmp_rpu" / "zynqmp_rpu"
    elif "cortexr5" in p:
        stem = amd / "versal_rpu" / "versal_rpu"
    elif "psx_cortexa78" in p:
        stem = amd / "versalnet_apu" / "versalnet_apu"
    elif "cortexa78" in p:
        stem = amd / "versal2_apu" / "versal2_apu"
    elif "cortexa72" in p:
        stem = amd / "versal_apu" / "versal_apu"
    elif "cortexa53" in p:
        stem = amd / "zynqmp_apu" / "zynqmp_apu"
    else:
        log.error("  Unknown processor '%s' for Lopper output path mapping", processor)
        return None, None
    return stem.with_suffix(".dts"), stem.with_suffix(".overlay")


def zephyr_lopper_paths_to_restore(zephyr_root, processor: str):
    """
    Paths under *zephyr_root* that west lopper-command may modify — reset via git after
    artifacts are copied to the board-extensions repo (matches lopper_command.py).
    """
    root = Path(zephyr_root).resolve()
    p = processor.lower()
    if "microblaze_riscv" in p:
        return [
            root / "boards" / "amd" / "mbv32" / "mbv32.dts",
            root / "boards" / "amd" / "mbv32" / "mbv32.overlay",
            root / "boards" / "amd" / "mbv32" / "Kconfig.defconfig",
            root / "soc" / "xlnx" / "mbv32" / "Kconfig.defconfig",
            root / "soc" / "xlnx" / "mbv32" / "Kconfig",
        ]
    dts, ovl = zephyr_lopper_board_artifacts(root, processor)
    if dts is None:
        return []
    paths = [dts, ovl]
    return paths


def restore_zephyr_tree(zephyr_root, processor: str, dry_run: bool = False) -> None:
    """
    Undo Lopper changes in the Zephyr repo: git restore from HEAD, then git clean -f on
    the same paths (drops untracked files Lopper may have created, e.g. .overlay).
    """
    zp = Path(zephyr_root).resolve()
    if not (zp / ".git").exists():
        log.warning("  No .git at %s — skipping Zephyr restore", zp)
        return

    paths = zephyr_lopper_paths_to_restore(zephyr_root, processor)
    if not paths:
        return
    rel = []
    for path in paths:
        path = path.resolve()
        try:
            rel.append(str(path.relative_to(zp)))
        except ValueError:
            log.warning("  Skipping restore path outside Zephyr root: %s", path)

    log.info("  Restoring Zephyr working tree (git restore + clean): %s", ", ".join(rel))
    if dry_run:
        return

    git = ["git", "-C", str(zp)]
    # Per-path: `git restore` with multiple pathspecs fails entirely if one path is untracked
    # (e.g. mbv32.overlay). Restore and clean each path separately.
    for rpath in rel:
        subprocess.run(
            git + ["restore", "--worktree", "--source=HEAD", "--", rpath],
            capture_output=True,
            text=True,
        )
        subprocess.run(
            git + ["clean", "-f", "--", rpath],
            capture_output=True,
            text=True,
        )


# ---------------------------------------------------------------------------
# Step 1 – SDT generation via sdtgen
# ---------------------------------------------------------------------------
def generate_sdt(sdtgen_path, xsa_path, output_sdt_dir, dry_run=False):
    """
    Launch sdtgen in batch mode to produce the SDT from an XSA.

    sdtgen commands executed:
        set_dt_param -dir <output_sdt_dir> -xsa <xsa_path>
        generate_sdt

    Returns the path to the generated system-top.dts, or None on failure.
    """
    output_sdt_dir = Path(output_sdt_dir)
    output_sdt_dir.mkdir(parents=True, exist_ok=True)

    # Create a small TCL script for sdtgen batch mode
    tcl_script = output_sdt_dir / "_gen_sdt.tcl"
    tcl_content = (
        f'set_dt_param -dir {output_sdt_dir} -xsa {xsa_path}\n'
        f'generate_sdt\n'
        f'exit\n'
    )
    if not dry_run:
        tcl_script.write_text(tcl_content)

    log.info("  Generating SDT from XSA: %s", xsa_path)
    log.info("  SDT output dir: %s", output_sdt_dir)

    rc, stdout, stderr = run_cmd(
        f"{sdtgen_path} {tcl_script}",
        dry_run=dry_run,
    )

    if rc != 0:
        log.error("  sdtgen FAILED (rc=%d)\n  STDERR: %s", rc, stderr)
        return None

    sdt_dts = output_sdt_dir / SDT_TOP_DTS
    if dry_run:
        return sdt_dts  # assume success for dry-run

    if not sdt_dts.exists():
        log.error("  sdtgen ran successfully but %s not found in %s", SDT_TOP_DTS, output_sdt_dir)
        return None

    log.info("  SDT generated: %s", sdt_dts)
    return sdt_dts


# ---------------------------------------------------------------------------
# Step 2 – west lopper-command
# ---------------------------------------------------------------------------
def run_lopper_command(zephyr_ws, processor, sdt_path, board_overlay_input=None, dry_run=False,
                        lopper_path=None):
    """
    Run:  west lopper-command -p <processor> -s <sdt_path> [-o <overlay>] -w <zephyr_root>
                               [--lopper-path <lopper_path>]

    *zephyr_ws* must be the Zephyr manifest project directory (contains west.yml). Current
    Zephyr west extensions write DTS/overlay (and related soc/ files) into that tree—not into
    a separate output directory.

    *lopper_path* is forwarded as `west lopper-command`'s `--lopper-path` (a lopper binary
    executable, or a lopper source directory to pip-install into the current venv). If not
    given, `west lopper-command` falls back to its own resolution (LOPPER_PATH env var,
    `lopper` already in PATH, or `west update lopper` + `west lopper-install`).

    Returns (dts_path | None, overlay_path | None) copied from deterministic paths under
    boards/amd/ (see zephyr_lopper_board_artifacts).
    """
    zephyr_root = Path(zephyr_ws).resolve()
    west_yml = zephyr_root / "west.yml"
    if not west_yml.is_file():
        log.error(
            "  Zephyr root must contain west.yml (pass --zephyr-workspace /path/to/zephyr): %s",
            zephyr_root,
        )
        return None, None

    gen_dts, gen_overlay = zephyr_lopper_board_artifacts(zephyr_root, processor)
    if gen_dts is None:
        return None, None

    if dry_run:
        log.info("  [DRY-RUN] Expected DTS after lopper: %s", gen_dts)
        log.info("  [DRY-RUN] Expected overlay:        %s", gen_overlay)
        return gen_dts, gen_overlay

    cmd = f"west lopper-command -p {processor} -s {sdt_path} -w {zephyr_root}"
    if board_overlay_input:
        cmd += f" -o {board_overlay_input}"
    if lopper_path:
        cmd += f" --lopper-path {lopper_path}"

    env_extra = {"LOPPER_DTC_FLAGS": "-b 0 -@"}

    log.info(
        "  Lopper will update the Zephyr tree under %s (boards/, soc/).",
        zephyr_root,
    )
    rc, stdout, stderr = run_cmd(cmd, cwd=str(zephyr_root), env_extra=env_extra, dry_run=dry_run)

    if rc != 0:
        log.error("  west lopper-command FAILED (rc=%d)\n  STDOUT: %s\n  STDERR: %s", rc, stdout, stderr)
        return None, None

    if not gen_dts.is_file():
        log.error("  Expected DTS missing after lopper: %s", gen_dts)
        if stdout.strip():
            log.info("  STDOUT: %s", stdout.strip())
        if stderr.strip():
            log.info("  STDERR: %s", stderr.strip())
        return None, None

    log.info("  Generated DTS:     %s", gen_dts)
    if gen_overlay.is_file():
        log.info("  Generated overlay: %s", gen_overlay)
    else:
        log.info("  No .overlay at %s (optional)", gen_overlay)
        gen_overlay = None

    return gen_dts, gen_overlay


# ---------------------------------------------------------------------------
# Step 3 – Overwrite originals
# ---------------------------------------------------------------------------
_PHANDLE_PROP_RE = re.compile(
    r"^[ \t]*phandle[ \t]*=[ \t]*<[^>]*>[ \t]*;(?:[ \t]*/\*.*?\*/)?[ \t]*(?:\r?\n|\Z)",
    re.MULTILINE | re.DOTALL,
)


def strip_phandle_properties(dts_text: str) -> str:
    """
    Remove ``phandle = <...>;`` property lines from device tree source text.

    Matches one line per occurrence, with an optional same-line ``/* ... */`` after ``;``.
    Does not remove unrelated properties (e.g. ``linux,phandle``).
    """
    return _PHANDLE_PROP_RE.sub("", dts_text)


def retarget_chosen_serial_properties(
    dts_text: str, to_serial: str, from_serial: str = "serial0"
) -> str:
    """
    In the ``chosen`` node (and anywhere those properties appear), rewrite UART references
    from *from_serial* to *to_serial* for stdout-path and Zephyr console properties only.
    Does not alter node labels like ``serial0: serial@...``.
    """
    if not to_serial or from_serial == to_serial:
        return dts_text
    fr = re.escape(from_serial)
    # stdout-path = "serial0:115200n8";
    dts_text = re.sub(
        rf'^([ \t]*stdout-path[ \t]*=[ \t]*)"{fr}:([^"]*)"',
        rf'\1"{to_serial}:\2"',
        dts_text,
        flags=re.MULTILINE,
    )
    # zephyr,console = "serial0";
    dts_text = re.sub(
        rf'^([ \t]*zephyr,console[ \t]*=[ \t]*)"{fr}"',
        rf'\1"{to_serial}"',
        dts_text,
        flags=re.MULTILINE,
    )
    # zephyr,shell-uart = "serial0";
    dts_text = re.sub(
        rf'^([ \t]*zephyr,shell-uart[ \t]*=[ \t]*)"{fr}"',
        rf'\1"{to_serial}"',
        dts_text,
        flags=re.MULTILINE,
    )
    return dts_text


def overwrite_board_files(board_dir, board_name, gen_dts, gen_overlay, dry_run=False, board_cfg=None):
    """
    Copy generated board.dts / board.overlay into the board extension directory
    as <board_name>.dts / <board_name>.overlay.

    ``phandle`` properties are stripped from the written files.

    If *board_cfg* contains ``chosen_serial_alias`` (e.g. ``serial1``), the generated ``.dts``
    chosen console properties referencing ``serial0`` are rewritten to that alias.

    Returns a list of files that were overwritten.
    """
    overwritten = []
    board_dir = Path(board_dir)
    board_cfg = board_cfg or {}

    targets = []
    if gen_dts:
        targets.append((gen_dts, board_dir / f"{board_name}.dts"))
    if gen_overlay:
        targets.append((gen_overlay, board_dir / f"{board_name}.overlay"))

    for src, dst in targets:
        if dry_run:
            log.info("  [DRY-RUN] Would copy %s -> %s (strip phandle)", src, dst)
        else:
            text = Path(src).read_text(encoding="utf-8", errors="replace")
            text = strip_phandle_properties(text)
            if dst.suffix == ".dts":
                chosen_alias = board_cfg.get("chosen_serial_alias")
                if chosen_alias:
                    log.info(
                        "  chosen: retarget zephyr console from serial0 to %s",
                        chosen_alias,
                    )
                    text = retarget_chosen_serial_properties(text, chosen_alias, "serial0")
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text(text, encoding="utf-8", newline="\n")
            log.info("  Overwritten: %s", dst)
        overwritten.append(str(dst))

    return overwritten


# ---------------------------------------------------------------------------
# Main processing loop
# ---------------------------------------------------------------------------
def process_boards(args):
    config = load_config(args.config)
    boards_config = config.get("boards", {})

    ext_base = Path(args.board_ext_repo) / EXTENSIONS_SUBDIR
    if not ext_base.is_dir():
        log.error("Board extensions directory not found: %s", ext_base)
        sys.exit(1)

    zephyr_ws = Path(args.zephyr_workspace)
    if not (zephyr_ws / "west.yml").exists() and not (zephyr_ws / ".west").exists():
        # Try parent for .west
        if not (zephyr_ws.parent / ".west").exists():
            log.warning("Could not confirm Zephyr workspace at %s — proceeding anyway", zephyr_ws)

    # Board overlay directory
    overlay_dir = Path(args.overlay_dir) if args.overlay_dir else Path(args.board_ext_repo) / OVERLAYS_SUBDIR
    if overlay_dir.is_dir():
        log.info("Overlay dir     : %s  (%d .dts files)",
                 overlay_dir, len(list(overlay_dir.glob("*.dts"))))
    else:
        log.warning("Overlay dir not found: %s — board overlays will not be passed to lopper", overlay_dir)
        overlay_dir = None

    # Determine which boards to process
    all_boards = sorted(
        d.name for d in ext_base.iterdir() if d.is_dir()
    )

    if args.boards:
        selected = [b.strip() for b in args.boards.split(",")]
        missing = set(selected) - set(all_boards)
        if missing:
            log.error("Boards not found in extensions dir: %s", ", ".join(sorted(missing)))
            sys.exit(1)
        boards_to_process = selected
    else:
        boards_to_process = all_boards

    log.info("=== Board DTS Regeneration ===")
    log.info("Board-ext repo  : %s", args.board_ext_repo)
    log.info("Zephyr workspace: %s", zephyr_ws)
    log.info("sdtgen          : %s", args.sdtgen_path)
    log.info("Config          : %s", args.config)
    log.info("Boards          : %s", ", ".join(boards_to_process))
    log.info("Work dir        : %s", args.work_dir)
    log.info("Dry run         : %s", args.dry_run)
    log.info("Lopper path     : %s", args.lopper_path or "(default resolution)")
    log.info("")

    work_dir = Path(args.work_dir)
    work_dir.mkdir(parents=True, exist_ok=True)

    results = {"success": [], "skipped": [], "failed": []}

    for board_name in boards_to_process:
        log.info("=" * 60)
        log.info("Processing board: %s", board_name)
        log.info("=" * 60)

        board_dir = ext_base / board_name
        support_dir = board_dir / "support"

        # --- Validate per-board config ---
        bcfg = boards_config.get(board_name, {})
        if bcfg.get("skip_regeneration"):
            log.warning("  skip_regeneration in board_config — SKIPPING")
            results["skipped"].append((board_name, "skip_regeneration in config"))
            continue

        processor = bcfg.get("processor")
        if not processor:
            log.warning("  No processor configured for '%s' in config — SKIPPING", board_name)
            results["skipped"].append((board_name, "no processor in config"))
            continue

        # --- Locate XSA ---
        if not support_dir.is_dir():
            log.warning("  No support/ directory for '%s' — SKIPPING", board_name)
            results["skipped"].append((board_name, "no support/ dir"))
            continue

        xsa = find_xsa(support_dir)
        if xsa is None:
            log.warning("  No .xsa file found in %s — SKIPPING", support_dir)
            results["skipped"].append((board_name, "no .xsa file"))
            continue

        # --- Resolve board overlay for -o flag ---
        # Priority: 1) board_overlay in config  2) auto-detect from overlays dir
        overlay_input = resolve_overlay_input(
            bcfg.get("board_overlay"), board_name, xsa, overlay_dir,
        )

        board_work = work_dir / board_name
        board_work.mkdir(parents=True, exist_ok=True)

        # --- Step 1: sdtgen ---
        sdt_out_dir = board_work / SDT_DIR_NAME
        sdt_dts = generate_sdt(args.sdtgen_path, xsa, sdt_out_dir, dry_run=args.dry_run)
        if sdt_dts is None:
            log.error("  SDT generation failed for '%s' — SKIPPING", board_name)
            results["failed"].append((board_name, "sdtgen failed"))
            continue

        # --- Step 2: west lopper-command ---
        gen_dts, gen_overlay = run_lopper_command(
            zephyr_ws,
            processor,
            sdt_dts,
            board_overlay_input=overlay_input,
            dry_run=args.dry_run,
            lopper_path=args.lopper_path,
        )

        if gen_dts is None:
            log.error("  lopper-command did not produce board.dts for '%s' — SKIPPING override", board_name)
            results["failed"].append((board_name, "lopper-command failed / no board.dts"))
            continue

        # --- Step 3: Override ---
        # Check what the board extension repo currently has
        existing_dts = board_dir / f"{board_name}.dts"
        existing_overlay = board_dir / f"{board_name}.overlay"

        files_to_override = []
        if gen_dts:
            files_to_override.append(f"{board_name}.dts")
        if gen_overlay:
            files_to_override.append(f"{board_name}.overlay")

        if not files_to_override:
            log.warning("  No output files generated for '%s' — SKIPPING", board_name)
            results["skipped"].append((board_name, "no generated files"))
            continue

        log.info("  Files to override: %s", ", ".join(files_to_override))
        overwritten = overwrite_board_files(
            board_dir,
            board_name,
            gen_dts,
            gen_overlay,
            dry_run=args.dry_run,
            board_cfg=bcfg,
        )
        results["success"].append((board_name, overwritten))

        # --- Step 4: Variants ---
        # A board may ship additional Zephyr board variants (e.g. se7/ospi, se8/mmc+sdmmc).
        # Each variant reuses the SAME sdt_dts generated above (Step 1) — no extra sdtgen run —
        # but gets its own lopper invocation (own -o overlay, or none) and its own output files
        # named <board_name>_<variant_name>.dts / .overlay.
        for variant in bcfg.get("variants", []) or []:
            variant_name = variant.get("name")
            if not variant_name:
                log.warning("  Variant entry missing 'name' for '%s' — SKIPPING", board_name)
                continue

            variant_label = f"{board_name} ({variant_name})"
            if variant.get("skip_regeneration"):
                log.warning("  [%s] skip_regeneration in config — SKIPPING", variant_label)
                results["skipped"].append((variant_label, "skip_regeneration in config"))
                continue

            log.info("-" * 60)
            log.info("Processing variant: %s", variant_label)

            # Variants default to NO overlay (-o) unless explicitly configured — auto-detect is
            # intentionally not used here to avoid accidentally picking up the base board's
            # overlay for a variant that shouldn't have one.
            variant_overlay_input = resolve_overlay_input(
                variant.get("board_overlay", "none"), board_name, xsa, overlay_dir,
                log_prefix=f"[{variant_name}] ",
            )

            v_gen_dts, v_gen_overlay = run_lopper_command(
                zephyr_ws,
                processor,
                sdt_dts,
                board_overlay_input=variant_overlay_input,
                dry_run=args.dry_run,
                lopper_path=args.lopper_path,
            )

            if v_gen_dts is None:
                log.error("  lopper-command did not produce board.dts for '%s' — SKIPPING", variant_label)
                results["failed"].append((variant_label, "lopper-command failed / no board.dts"))
                continue

            target_name = f"{board_name}_{variant_name}"
            variant_cfg = {**bcfg, **{k: v for k, v in variant.items() if k != "name"}}
            v_overwritten = overwrite_board_files(
                board_dir,
                target_name,
                v_gen_dts,
                v_gen_overlay,
                dry_run=args.dry_run,
                board_cfg=variant_cfg,
            )
            results["success"].append((variant_label, v_overwritten))

        if not args.no_restore_zephyr:
            restore_zephyr_tree(zephyr_ws, processor, dry_run=args.dry_run)
        else:
            log.info("  Skipping Zephyr restore (--no-restore-zephyr)")

    # --- Summary ---
    log.info("")
    log.info("=" * 60)
    log.info("SUMMARY")
    log.info("=" * 60)

    if results["success"]:
        log.info("SUCCESS (%d):", len(results["success"]))
        for name, files in results["success"]:
            log.info("  %-30s -> %s", name, ", ".join(files))

    if results["skipped"]:
        log.info("SKIPPED (%d):", len(results["skipped"]))
        for name, reason in results["skipped"]:
            log.info("  %-30s : %s", name, reason)

    if results["failed"]:
        log.info("FAILED  (%d):", len(results["failed"]))
        for name, reason in results["failed"]:
            log.info("  %-30s : %s", name, reason)

    log.info("")
    total = len(boards_to_process)
    log.info("Total: %d | Success: %d | Skipped: %d | Failed: %d",
             total, len(results["success"]), len(results["skipped"]), len(results["failed"]))

    if results["failed"]:
        sys.exit(1)


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
def parse_args():
    parser = argparse.ArgumentParser(
        description="Regenerate board DTS/overlay files for zephyr-board-extensions",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Example:
  python regenerate_board_dts.py \\
      --board-ext-repo /proj/xhdsswstaff1/appanad/repos/zephyr-board-extensions \\
      --zephyr-workspace /scratch/kedar/zephyr_setup/upstream_zephyr/latest_clone/zephyr \\
      --sdtgen-path sdtgen \\
      --config board_config.yaml

  # Process only specific boards:
  python regenerate_board_dts.py \\
      --board-ext-repo /proj/xhdsswstaff1/appanad/repos/zephyr-board-extensions \\
      --zephyr-workspace /scratch/kedar/zephyr_setup/upstream_zephyr/latest_clone/zephyr \\
      --sdtgen-path sdtgen \\
      --config board_config.yaml \\
      --boards kcu105_mbv32,versalnet_rpu_se9
        """,
    )
    parser.add_argument(
        "--board-ext-repo",
        required=True,
        help="Path to zephyr-board-extensions repo root",
    )
    parser.add_argument(
        "--zephyr-workspace",
        required=True,
        help="Zephyr repository root: directory that contains west.yml (manifest project). "
             "west lopper-command writes generated boards/ and soc/ files here.",
    )
    parser.add_argument(
        "--sdtgen-path",
        required=True,
        help="Path (or command name) for the sdtgen tool (e.g. 'sdtgen' or '/tools/sdtgen')",
    )
    # Default config: board_config.yaml alongside this script
    default_config = Path(__file__).resolve().parent / "board_config.yaml"
    parser.add_argument(
        "--config",
        default=str(default_config),
        help="Path to YAML config mapping board names to processor names "
             f"(default: {default_config})",
    )
    parser.add_argument(
        "--boards",
        default=None,
        help="Comma-separated list of board names to process (default: all boards in extensions/)",
    )
    parser.add_argument(
        "--overlay-dir",
        default=None,
        help="Path to board overlay .dts directory "
             "(default: <board-ext-repo>/boards/zephyr_board_dts)",
    )
    parser.add_argument(
        "--work-dir",
        default=None,
        help="Temporary working directory for intermediate artifacts (default: /tmp/board_regen_<pid>)",
    )
    parser.add_argument(
        "--lopper-path",
        default=os.environ.get("LOPPER_PATH"),
        help="Path to an external lopper binary executable, or a lopper source directory "
             "(pip-installed into the current venv). Forwarded as `west lopper-command`'s "
             "--lopper-path for every board processed. Defaults to the LOPPER_PATH environment "
             "variable if set; otherwise west lopper-command falls back to its own resolution.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print what would be done without actually executing commands or overwriting files",
    )
    parser.add_argument(
        "--no-restore-zephyr",
        action="store_true",
        help="After copying DTS/overlay to board-extensions, do NOT run git restore/clean on "
             "the Zephyr repo (leaves Lopper-edited files in the tree for debugging).",
    )
    parser.add_argument(
        "-v", "--verbose",
        action="store_true",
        help="Enable debug-level logging",
    )

    args = parser.parse_args()

    if args.work_dir is None:
        args.work_dir = f"/tmp/board_regen_{os.getpid()}"

    if args.verbose:
        logging.getLogger().setLevel(logging.DEBUG)

    return args


def main():
    args = parse_args()
    process_boards(args)


if __name__ == "__main__":
    main()
