////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "fifo_generator.h"

int zion_fifo_generator_init(zion_fifo_generator_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    return 0;
}
