## DESIGN
- The design has I2C0 and I2C1 connected in loopback

## Tests
- Zephyr testcase i2c_target_api
- Build cmd
  - west build -p -b versalnet_rpu_se9_jumbo tests/drivers/i2c/i2c_target_api
