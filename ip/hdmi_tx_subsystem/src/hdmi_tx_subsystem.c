////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "hdmi_tx_subsystem.h"

int zion_hdmi_tx_subsystem_init(zion_hdmi_tx_subsystem_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    return 0;
}
