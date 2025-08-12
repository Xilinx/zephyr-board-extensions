## Zephyr-board-extensions Repository Overview

This repository serves as a central collection of **hardware-related board definitions and overlays** for Zephyr builds targeting Xilinx/AMD SoCs. It is organized into two main categories:

---

### **1. Boards**

* Contains **predefined board configurations** (including DTS, overlays, and other hardware artifacts).
* Designed for use with Zephyr’s `BOARD_ROOT` mechanism, allowing users to **build and flash images directly** without relying on Xilinx-specific tooling.
* These boards are derived from **CED (Common Evaluation Design) reference designs**, ensuring that they are tested and compatible with standard hardware setups.
* Ideal for users who want a ready-to-use configuration for supported evaluation kits or reference platforms.

**Example use case:**
Users can clone this repository, set the `BOARD_ROOT` to point here, and run a Zephyr build for one of the supported boards without generating new hardware descriptions via Vivado.

---

### **2. Board Overlays**

* Provides **overlay files** (DTS fragments) for use with **custom hardware designs**.
* These overlays are consumed by the **Lopper** flow to modify or extend the base DTS for your hardware.
* Intended for situations where the hardware deviates from the standard CED design (e.g., additional peripherals, modified connections, or different memory layouts).
* Allows integrating custom hardware support into Zephyr without rebuilding from scratch.

**Example use case:**
If you have a custom Vivado design, you can use these overlays with the Lopper flow to generate a tailored DTS for your design, enabling correct device driver bindings and hardware access in Zephyr.

---

### **Benefits of this Structure**

* **Flexibility:** Use ready-made boards for quick development or overlays for custom designs.
* **Tool Independence:** Avoid full Vivado/XSCT flows when not required.
* **Consistency:** Base configurations are aligned with official CED designs for predictable behavior.

---

## **Quick Start**

### **Using Predefined Boards**

1. Clone this repository:

   ```bash
   git clone <repo-url> boards_repo
   ```

2. Set the `BOARD_ROOT` environment variable to point to this repo:

   ```bash
   export BOARD_ROOT=$(pwd)/boards_repo
   ```

3. Build a Zephyr application for a supported board (example: `versal2_apu_ced`):

   ```bash
   west build -b versal2_apu_ced <path-to-zephyr-sample>
   ```

4. Flash the binary to the target:

   ```bash
   west flash --runner xsdb
   ```

---

### **Using Board Overlays for Custom Designs**

1. Generate system device-tree(`system-top.dts`) for your design.

2. For the Custom design find if the corresponding overlay file exists in the repository's boards/overlays folder. If it is available, pass it to the -b option in the next step for processing.

3. Run the west lopper-command:

   ```bash
   west lopper-command -s <path to system-top.dts> -b board_overlay.dts -p <processor name> -w <workspace path>
   ```
   Above command generates Zephyr-specific device tree and board overlay files, and places them into the generic board directory corresponding to the targeted processor.

4. Build the Zephyr application with the generated DTS:

   ```bash
   west build -b <board-name> <path-to-zephyr-app>
   ```
