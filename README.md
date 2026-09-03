# Zephyr Board Extensions for AMD Adaptive SoCs

This repository provides board definitions, Zephyr board DTS files, and test
configurations for running [Zephyr RTOS](https://www.zephyrproject.org/) on
AMD Adaptive SoC evaluation platforms.

It enables users to build and run Zephyr applications on AMD Versal, Versal Net,
Versal AI Edge (VEK385), Kintex, and MicroBlaze-V evaluation boards without
manually editing device tree files or running full Vivado flows.

## Repository Structure

```
boards/
  extensions/       Board definitions for AMD evaluation platforms
  zephyr_board_dts/ Zephyr board DTS files for Lopper-based custom designs
scripts/            Automation scripts for hardware testing
test_configs/       Twister test configuration files per board
```

## Supported Boards

### Versal Net

| Board Extension | SoC / CPU | Description |
|-----------------|-----------|-------------|
| `versalnet_apu_se9` | Cortex-A78 | Versal Net APU SE9 (+ SMP variant) |
| `versalnet_rpu_se9` | Cortex-R52 | Versal Net RPU SE9 |
| `versalnet_rpu_se9_jumbo` | Cortex-R52 | Versal Net RPU SE9 Jumbo |
| `versalnet_rpu_se7` | Cortex-R52 | Versal Net RPU SE7 (+ OSPI variant) |
| `versalnet_rpu_se8` | Cortex-R52 | Versal Net RPU SE8 |

### Versal AI Edge (VEK385)

| Board Extension | SoC / CPU | Description |
|-----------------|-----------|-------------|
| `vek385_apu_ced` | Cortex-A78 | VEK385 APU CED (+ SMP variant) |
| `vek385_rpu_ced` | Cortex-R52 | VEK385 RPU CED |
| `vek385_rpu_jumbo` | Cortex-R52 | VEK385 RPU Jumbo |
| `vek385_mbv32_jumbo` | MicroBlaze-V | VEK385 MicroBlaze-V Jumbo |
| `vek385_revb_apu_ced` | Cortex-A78 | VEK385 Rev B APU CED (+ SMP variant) |
| `vek385_revb_rpu_ced` | Cortex-R52 | VEK385 Rev B RPU CED |

### Versal (VCK190 / VMK180)

| Board Extension | SoC / CPU | Description |
|-----------------|-----------|-------------|
| `vck190_apu_ced` | Cortex-A72 | VCK190 APU CED |
| `vck190_rpu_ced` | Cortex-R5F | VCK190 RPU CED |
| `vmk180_apu_ced` | Cortex-A72 | VMK180 APU CED |
| `vmk180_rpu_ced` | Cortex-R5F | VMK180 RPU CED |

### Kintex / MicroBlaze-V

| Board Extension | SoC / CPU | Description |
|-----------------|-----------|-------------|
| `kcu105_mbv32_ced` | MicroBlaze-V | KCU105 MicroBlaze-V CED |
| `kcu105_mbv32_jumbo` | MicroBlaze-V | KCU105 MicroBlaze-V Jumbo |
| `kcu105_mbv32` | MicroBlaze-V | KCU105 MicroBlaze-V |
| `kc705_mbv32` | MicroBlaze-V | KC705 MicroBlaze-V |
| `sp701_mbv32` | MicroBlaze-V | SP701 MicroBlaze-V |
| `scu35_mbv32_ced` | MicroBlaze-V | SCU35 MicroBlaze-V CED |
| `scu200_mbv32_ced` | MicroBlaze-V | SCU200 MicroBlaze-V CED |

### Zynq UltraScale+

| Board Extension | SoC / CPU | Description |
|-----------------|-----------|-------------|
| `kv260_gpio_r5` | Cortex-R5F | KV260 GPIO R5 |

## Getting Started

### Prerequisites

- Zephyr SDK and west tool installed
  ([Zephyr Getting Started](https://docs.zephyrproject.org/latest/develop/getting_started/index.html))
- AMD Zephyr fork: `git@github.com:AMD-AECG-SSW-PUBLIC/zephyr-amd.git`

### Build an Application

Use one `BOARD_ROOT` in your shell for builds, flashing, and Twister (see
[Hardware Testing with Twister](#hardware-testing-with-twister)). Prefer a
trailing `/` on the path. The Zephyr CMake build reads `BOARD_ROOT` from the
environment. `west twister` uses the same value with `--board-root`.

```bash
# Clone this repository
git clone <repo-url> zephyr-board-extensions

export BOARD_ROOT=/path/to/zephyr-board-extensions/

west build -p always \
  -b <board-name> \
  <path-to-zephyr-app>

# Flash via XSDB: ensure xsdb is available in your environment (e.g. on PATH)
# before west flash. The build directory already holds the board configuration.
export HW_SERVER_URL=<hostname>:3121
west flash -d <build-dir> --runner xsdb
```

Replace `<board-name>` with any supported board (e.g., `versalnet_rpu_se9`,
`vek385_rpu_ced`, `kcu105_mbv32_ced`). Use the same `-d` you passed to
`west build` (`build` by default). `HW_SERVER_URL` must point at the host
running `hw_server` (for example the systest target after acquisition).

You can still override `BOARD_ROOT` for a one-off build with
`west build ... -- -DBOARD_ROOT=/other/path/` if needed; the environment
variable is the usual, uniform approach.

## Hardware Testing with Twister

Each board has a dedicated test configuration YAML in `test_configs/`. Automation
scripts are provided for board power cycling and serial data capture.

### Testing on Physical Hardware

Run from your Zephyr tree (with `zephyr-env.sh` sourced). Ensure **xsdb** is
available in your environment (e.g. on `PATH`) before launching Twister with
`--west-runner xsdb` or running `west flash`. Use the same `BOARD_ROOT` export
as in [Build an Application](#build-an-application) (trailing `/` recommended).

```bash
export BOARD_ROOT=/path/to/zephyr-board-extensions/
export HW_SERVER_URL=<hostname>:3121
export BOARD_NAME=<board-name>

west twister \
  -p ${BOARD_NAME} \
  --board-root ${BOARD_ROOT} \
  --test-config ${BOARD_ROOT}/test_configs/${BOARD_NAME}.yaml \
  --level sanity \
  --device-testing \
  --west-flash \
  --hardware-map <(envsubst < ${BOARD_ROOT}/scripts/hw_map.yaml.tmpl) \
  --detailed-skipped-report \
  --ignore-platform-key \
  --force-platform \
  --retry-failed 3 \
  --retry-interval 60 \
  -O <output-dir>
```

`--hardware-map` replaces `--west-runner`/`--device-serial-pty`/`--pre-script`:
`scripts/hw_map.yaml.tmpl` is a generic template rendered on the fly with
`envsubst` and passed via process substitution, so `BOARD_NAME` stays the only
thing you substitute per board (`id`/`product` in the map are static labels,
not used for device matching -- `serial_pty` handles that). The pre-script
timeout defaults to 180s via `pre_script_timeout` in the map, which is not
otherwise overridable when passing `--pre-script` directly (it is hardcoded
to 60s in that path). To override the default, edit `pre_script_timeout` in
`scripts/hw_map.yaml.tmpl` directly (or point `--hardware-map` at your own
copy of it).

To retry only failures from a previous run, add `--only-failed` and reuse the
same `-O <output-dir>` (still pass `--retry-failed` / `--retry-interval` if
desired).

### Testing on QEMU

QEMU-based testing is available for generic boards maintained in the upstream
Zephyr repository (`mbv32`, `versal2_apu`, `versal2_rpu`, `versalnet_apu`,
`versalnet_rpu`). Set `BOARD_ROOT` the same way as for local builds.

```bash
export BOARD_ROOT=/path/to/zephyr-board-extensions/

west twister \
  -p <board-name> \
  --board-root ${BOARD_ROOT} \
  --test-config ${BOARD_ROOT}/test_configs/<board-name>.yaml \
  --level system \
  --ignore-platform-key \
  --force-platform \
  --retry-failed 3 \
  --retry-interval 60 \
  -O <output-dir>
```

Use a `<board-name>` that matches a QEMU-enabled platform in upstream Zephyr
(for example `mbv32`, `versalnet_rpu`). Do not pass `--device-testing` or
`--west-flash` for pure QEMU runs.

## Zephyr Board DTS for Custom Designs

When working with a custom Vivado hardware design that differs from the standard
Common Evaluation Design (CED), use the Zephyr board DTS files in
`boards/zephyr_board_dts/`. These files define board-specific peripherals such
as EEPROM nodes for I2C, flash nodes for SPI, and PHY nodes for Ethernet.

> **Note:** These are Zephyr board DTS files intended for use with the
> [Lopper](https://github.com/devicetree-org/lopper) tool to generate Zephyr
> board definitions from custom Vivado hardware designs. They are **not** Zephyr
> build system `.overlay` files applied via `DTC_OVERLAY_FILE`.

```bash
# Export the system device tree from your Vivado design (system-top.dts)

# Run Lopper with the Zephyr board DTS file
west lopper-command \
  -s <path-to-system-top.dts> \
  -o <board-dts-file.dts> \
  -p <processor-name> \
  -w <workspace-path>

# Optional: publish into a custom board folder (default board is restored)
west lopper-command \
  -s <path-to-system-top.dts> \
  -o <board-dts-file.dts> \
  -p <processor-name> \
  -w <workspace-path> \
  -b <custom-board-name>

# Build Zephyr using the generated board
west build -b <generated-board-name> <path-to-zephyr-app>
```

Available board DTS files: `kcu105`, `scu200`, `scu35`, `sp701`, `tenzing2_se7`,
`tenzing2_se7_ospi`, `tenzing2_se9`, `vek385`.

## Terminology

| Term | Description |
|------|-------------|
| **BOARD_ROOT** | Directory containing external board definitions; set in the shell (`export BOARD_ROOT=...`) so `west build` (via CMake) and `west twister --board-root` use the same path |
| **CED** | Common Evaluation Design -- standard AMD reference hardware configuration |
| **Zephyr Board DTS** | A board-level DTS file used with Lopper to generate Zephyr board definitions from custom Vivado designs |
| **Lopper** | Tool that converts hardware descriptions into Zephyr-compatible device trees |
| **Twister** | Zephyr test runner for automated build and execution of test suites |

## Related Resources

- [Zephyr BOARD_ROOT Documentation](https://docs.zephyrproject.org/latest/hardware/porting/board_porting.html)
- [Lopper Repository](https://github.com/devicetree-org/lopper)
- [Zephyr Getting Started Guide](https://docs.zephyrproject.org/latest/develop/getting_started/index.html)
- [AMD Adaptive SoC Documentation](https://docs.amd.com/v/u/en-US/adaptive-soc)

## License

Copyright (c) 2024-2026 Advanced Micro Devices, Inc. All rights reserved.

SPDX-License-Identifier: Apache-2.0
