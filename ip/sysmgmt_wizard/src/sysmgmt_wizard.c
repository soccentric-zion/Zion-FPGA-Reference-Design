////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "sysmgmt_wizard.h"

int zion_sysmgmt_wizard_init(zion_sysmgmt_wizard_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    return 0;
}
