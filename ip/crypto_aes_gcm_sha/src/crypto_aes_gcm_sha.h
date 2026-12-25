////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_CRYPTO_AES_GCM_SHA_H
#define ZION_CRYPTO_AES_GCM_SHA_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* crypto_aes_gcm_sha driver instance. */
typedef struct {
    uintptr_t base;
} zion_crypto_aes_gcm_sha_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_crypto_aes_gcm_sha_init(zion_crypto_aes_gcm_sha_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_CRYPTO_AES_GCM_SHA_H */
