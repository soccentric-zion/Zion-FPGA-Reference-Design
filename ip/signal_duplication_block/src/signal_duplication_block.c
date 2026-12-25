////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "signal_duplication_block.h"

int zion_signal_duplication_block_init(zion_signal_duplication_block_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    return 0;
}
