#ifndef NEMSIS_EMBER_KERNEL_H
#define NEMSIS_EMBER_KERNEL_H

#ifdef __cplusplus
extern "C" {
#endif

/* Fills x, y, alpha, radius per ember. Returns number of floats written.
 * No allocation, engine API, global state, RNG or gameplay side effects. */
int nemsis_sample_embers(float *out, int float_capacity, int count,
                         double width, double height, double phase, double power);
int nemsis_sample_ring(float *out, int float_capacity, int count,
                       double width, double height, double phase, double power, int boss);

#ifdef __cplusplus
}
#endif
#endif
