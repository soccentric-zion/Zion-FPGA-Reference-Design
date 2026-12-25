////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "sysmon_xadc.h"

int zion_sysmon_xadc_init(zion_sysmon_xadc_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    return 0;
}
