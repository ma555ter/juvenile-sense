#ifndef JUVENILE_SENSE_H
#define JUVENILE_SENSE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define JUVENILE_SPACE_504        504
#define JUVENILE_SUBSYS_168       168
#define JUVENILE_STATUS_PLAN_B    0x01u
#define JUVENILE_ERR_NULL_PTR     0x02u
#define JUVENILE_ERR_CRT_24_21    0x04u

/* Скалярный узел (64 байта = 1 кэш-линия) */
typedef struct __attribute__((aligned(64))) {
    uint32_t global_idx;
    uint32_t subsys_id;
    uint32_t local_168;
    uint32_t mod_24;
    uint32_t mod_21;
    uint32_t entropy_arrow;
    uint32_t entropy_delta;
    uint32_t plan_b_active;
    uint32_t error_mask;
    uint32_t scale_level;
    uint32_t reserved[6];
} FractalNode;

/* Векторный батч (8 узлов SoA, выравнивание 32 байта под AVX2 YMM) */
typedef struct __attribute__((aligned(32))) {
    uint32_t global_idx[8];
    uint32_t subsys_id[8];
    uint32_t local_168[8];
    uint32_t mod_24[8];
    uint32_t mod_21[8];
    uint32_t entropy_arrow[8];
    uint32_t entropy_delta[8];
    uint32_t plan_b_mask[8];
    uint32_t error_mask[8];
} Batch504;

uint32_t verify_invariant_24_21(const FractalNode *node);
uint32_t step_fractal_node(FractalNode *node);
void     step_batch_avx2(Batch504 *batch);

#ifdef __cplusplus
}
#endif

#endif /* JUVENILE_SENSE_H */
