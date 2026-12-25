////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_USB_DEVICE_CONTROLLER_H
#define ZION_USB_DEVICE_CONTROLLER_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* usb_device_controller driver instance. */
typedef struct {
    uintptr_t base;
} zion_usb_device_controller_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_usb_device_controller_init(zion_usb_device_controller_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_USB_DEVICE_CONTROLLER_H */
