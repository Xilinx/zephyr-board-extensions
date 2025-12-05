## DESIGN
- The design has a axi-gpio channel 0 pin 0(output) is wired to channel 0 pin 1(input).
- The design has a axi-timebase-wdt and the wdt_reset pin is wired to processor system reset's aux_reset_in pin

## Tests
- Zephyr testcase gpio_basic_api
- Build cmd
  - west build -p -b kcu105_mbv32_jumbo zephyr/tests/drivers/gpio/gpio_basic_api/

- Zephyr test for axi-wdt: watchdog sample
- Build cmd
  - west build -p -b kcu105_mbv32_jumbo samples/drivers/watchdog/
- Note:
  - Requires SD boot mode as the sample tries to reboot.
