## DESIGN
- The design has a axi-gpio channel 0 pin 0(output) is wired to channel 0 pin 1(input).

## Tests
- Zephyr testcase gpio_basic_api
- Build cmd
  - west build -p -b kcu105_mbv32_jumbo zephyr/tests/drivers/gpio/gpio_basic_api/
