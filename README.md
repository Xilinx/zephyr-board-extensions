# Zephyr-board-extensions
This repository provides board support for Xilinx platforms, including out-of-the-box build artifacts.
It enables seamless integration with Zephyr by leveraging the BOARD_ROOT environment variable,
and also contains board overlays which will be consumed for custom designs in lopper flow.

Usage
To use these board extensions in your Zephyr build:

Clone this repository.
Set the BOARD_ROOT environment variable to the cloned path.

Example:
export BOARD_ROOT=/path/to/cloned/repo

Users can now build and test supported boards using standard Zephyr workflows.
