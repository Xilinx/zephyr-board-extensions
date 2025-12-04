# 🧩 Zephyr Board Extensions Repository Overview

This repository helps users to **build and run Zephyr applications** on **Xilinx/AMD SoCs** easily.  
It provides:
- ⚙️ **Ready-to-use board definitions** for supported evaluation boards  
- 🧱 **Overlay files** to extend support for **custom hardware designs**

With this repo, users can quickly bring up Zephyr on user hardware **without manually editing DTS files or using full Vivado flows**.

---

## 📂 Repository Structure

### 🔹 1. Boards (Ready-to-Use Configurations)

These are **complete Zephyr board definitions** — including device trees, overlays, and configuration files — based on **Common Evaluation Design (CED)** reference platforms.

**Use this when:**  
Users are working with a standard Xilinx/AMD evaluation board (like Versal or Zynq kits).

**What it gives users:**
- ✅ Fully validated Zephyr board configurations  
- 🧭 Direct compatibility with Zephyr’s `BOARD_ROOT` mechanism  
- 🚫 No Vivado or XSCT needed for standard bring-up

<details>
<summary><strong>💡 Example Workflow</strong></summary>

```bash
# Clone this repository
git clone <repo-url> zephyr-boards
cd zephyr-boards

# Point Zephyr to this repo
export BOARD_ROOT=$(pwd)

# Build and flash a sample app
west build -b versal2_apu_ced <path-to-zephyr-sample>
west flash --runner xsdb
```

**Automated Testing with Twister:**

This repository includes **test configuration files** and **automation scripts** for comprehensive hardware testing.

Each board has a dedicated test configuration YAML file in `test_configs/` that defines different test levels (sanity, system, build_only, performance). Automation scripts are provided for board power cycling (`scripts/board_powercycle.sh`) and serial data capture (`scripts/serial_forward.sh`).

**Testing on Physical Hardware:**

```bash
# Set the board root path
export BOARD_ROOT=/path/to/zephyr-board-extensions/

# Set the HW_SERVER_URL
export HW_SERVER_URL=<your_hw_server_hostname>:3121

# Run twister with board-specific test configuration
# Replace <board-name> with your target board (e.g., vek385_rpu_ced, versalnet_apu_se9, kcu105_mbv32_ced, etc.)
python3 scripts/twister \
  -p <board-name> \
  --board-root ${BOARD_ROOT} \
  --test-config ${BOARD_ROOT}/test_configs/<board-name>.yaml \
  --level sanity \
  --device-testing \
  --west-flash \
  --west-runner xsdb \
  --device-serial-pty "${BOARD_ROOT}/scripts/serial_forward.sh" \
  --pre-script "${BOARD_ROOT}/scripts/board_powercycle.sh" \
  --detailed-skipped-report \
  --ignore-platform-key \
  --force-platform \
  -O <output-folder>
```

**Testing on QEMU:**

For testing without physical hardware, use QEMU with generic board configurations:

```bash
# Set the board root path
export BOARD_ROOT=/path/to/zephyr-board-extensions/

# Run twister with QEMU-compatible test configuration
# Example for versalnet_apu generic board
python3 scripts/twister \
  -p <board-name> \
  --board-root ${BOARD_ROOT} \
  --test-config ${BOARD_ROOT}/test_configs/<board-name>.yaml \
  --level system \
  --disable-warnings-as-errors \
  --detailed-skipped-report \
  --ignore-platform-key \
  --force-platform \
  -O <output-folder>
```

> **Note:** QEMU twister testing is applicable only for the generic boards available in the Zephyr repository (e.g., `mbv32`, `versal2_apu`, `versal2_rpu`, `versalnet_apu`, `versalnet_rpu`).

**Available test configurations:** `kcu105_mbv32_ced`, `kcu105_mbv32_jumbo`, `scu35_mbv32_ced`, `sp701_mbv32`, `vek385_apu_ced`, `vek385_rpu_ced`, `versalnet_apu_se9`, `versalnet_rpu_se7`, `versalnet_rpu_se9`, `mbv32`, `versal2_apu`, `versal2_rpu`, `versalnet_apu`, `versalnet_rpu`

</details>

---

### 🔹 2. Board Overlays (For Custom Designs)

When users Vivado design is **different from the standard CED setup** — for example, it adds new peripherals or changes memory maps — users can use **board overlays**.

**Use this when:**  
User has a custom Vivado hardware design (e.g., modified IP blocks or connections).

**What it gives users:**
- 🧩 DTS fragments (overlays) that extend or add board-specific information — such as EEPROM nodes for I²C, flash nodes for SPI, and PHY nodes for Ethernet, etc.  
- ⚡ Integration with the **Lopper** tool to automatically generate the correct Zephyr device tree  
- 🔁 A consistent flow for custom hardware bring-up

<details>
<summary><strong>💡 Example Workflow</strong></summary>

```bash
# 1. Export the system device tree from user Vivado design
#    (system-top.dts file)

# 2. Check if a matching overlay exists in boards/overlays/<board>.dts
#    If no matching overlay exists, create a custom overlay for your board
#    with board-specific peripherals (EEPROM, flash, PHY, etc.) and use it in the next step

# 3. Run Lopper to apply the overlay
west lopper-command   -s <path-to-system-top.dts>   -b <overlay-file.dts>   -p <processor-name>   -w <workspace-path>

# 4. Build Zephyr using the generated DTS
west build -b <generated-board-name> <path-to-zephyr-app>
```
</details>

---

## 🚀 Why Use This Repository?

| Benefit | Description |
|----------|--------------|
| ⚡ **Faster Bring-Up** | Quickly run Zephyr without full Vivado/XSCT flows |
| 🧠 **Flexible** | Works for both standard and custom hardware designs |
| 🧩 **Consistent** | All configurations align with official Xilinx/AMD CED references |
| 🧰 **Tool-Independent** | Uses Zephyr’s own mechanisms (`BOARD_ROOT`, `Lopper`) |

---

## 🧠 Quick Reference

| Term | Meaning |
|------|----------|
| **BOARD_ROOT** | Zephyr variable that tells where to look for custom board definitions |
| **CED** | Common Evaluation Design — standard Xilinx hardware reference setup |
| **Overlay (DTS fragment)** | A small file that modifies or extends an existing device tree |
| **Lopper** | Tool that converts hardware descriptions into Zephyr-compatible device trees |

---

## 📘 Learn More

📖 [Zephyr BOARD_ROOT Documentation](https://docs.zephyrproject.org/latest/build/board_root.html)  
🧰 [Lopper GitHub Repository](https://github.com/devicetree-org/lopper)  
🚀 [Zephyr Getting Started Guide](https://docs.zephyrproject.org/latest/getting_started/index.html)

---

## 🧩 Summary

| Scenario | Recommended Approach |
|-----------|----------------------|
| 🧱 Standard evaluation board | Use predefined board under `/boards/` |
| 🧩 Custom Vivado design | Use overlay under `/boards/overlays/` with `lopper-command` |
| ⚡ Quick prototyping | Use `BOARD_ROOT` + ready board definition |
| 🔧 Custom IP additions | Apply DTS overlays to extend base hardware |

---

<p align="center">
  <sub>Maintained by AMD/Xilinx Zephyr Board Extensions Team • Simplifying Zephyr bring-up for AMD SoCs</sub>
</p>
