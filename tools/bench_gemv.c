// Synthetic GEMV benchmark for AMD Turks via relic's OpenCL 1.2 kernels.
// No model, no GGUF: only matmul/GEMV on random buffers.
#include <CL/cl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <math.h>

static double now_ms(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1000.0 + ts.tv_nsec / 1e6;
}

static char *read_file(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = (char *)malloc(n + 1);
    if (fread(buf, 1, n, f) != (size_t)n) { fclose(f); free(buf); return NULL; }
    buf[n] = 0;
    fclose(f);
    return buf;
}

static cl_int gpu_bench(const char *kpath, int N, int K, int iters, int mode) {
    cl_platform_id plat;
    cl_device_id dev;
    cl_int err;
    if (clGetPlatformIDs(1, &plat, NULL) != CL_SUCCESS) { fprintf(stderr, "no platform\n"); return -1; }
    if (clGetDeviceIDs(plat, CL_DEVICE_TYPE_GPU, 1, &dev, NULL) != CL_SUCCESS) { fprintf(stderr, "no gpu\n"); return -1; }
    cl_context ctx = clCreateContext(NULL, 1, &dev, NULL, NULL, &err);
    cl_command_queue q = clCreateCommandQueue(ctx, dev, 0, &err);
    char *src = read_file(kpath);
    if (!src) { fprintf(stderr, "cannot read %s\n", kpath); return -1; }
    cl_program prog = clCreateProgramWithSource(ctx, 1, (const char **)&src, NULL, &err);
    err = clBuildProgram(prog, 1, &dev, "-cl-mad-enable -cl-fast-relaxed-math -cl-no-signed-zeros", NULL, NULL);
    if (err != CL_SUCCESS) {
        size_t ln = 0; clGetProgramBuildInfo(prog, dev, CL_PROGRAM_BUILD_LOG, 0, NULL, &ln);
        char *log = (char *)malloc(ln + 1); clGetProgramBuildInfo(prog, dev, CL_PROGRAM_BUILD_LOG, ln + 1, log, NULL);
        fprintf(stderr, "build log:\n%s\n", log); free(log); return -1;
    }

    size_t a_bytes = (size_t)K * sizeof(float);
    size_t b_bytes = mode == 2 ? (size_t)N * (K / 32) * 34
                   : mode == 1 ? (size_t)N * (K / 32) * 18
                               : (size_t)N * K * sizeof(float);
    size_t c_bytes = (size_t)N * sizeof(float);
    cl_mem a = clCreateBuffer(ctx, CL_MEM_READ_ONLY, a_bytes, NULL, &err);
    cl_mem b = clCreateBuffer(ctx, CL_MEM_READ_ONLY, b_bytes, NULL, &err);
    cl_mem c = clCreateBuffer(ctx, CL_MEM_WRITE_ONLY, c_bytes, NULL, &err);
    float *ah = (float *)malloc(a_bytes);
    for (size_t i = 0; i < K; i++) ah[i] = 0.01f * (float)(i % 17);
    clEnqueueWriteBuffer(q, a, CL_TRUE, 0, a_bytes, ah, 0, NULL, NULL);
    free(ah);

    cl_kernel knl = clCreateKernel(prog, mode == 2 ? "gemv_q8_0" : (mode == 1 ? "gemv_q4_0" : "gemv_f32_nt"), &err);
    if (err != CL_SUCCESS) { fprintf(stderr, "kernel create failed %d\n", err); return -1; }

    size_t local = mode == 1 ? 128 : 32;
    size_t global = mode == 1 ? ((size_t)((N + 15) / 16) * 128)
                  : mode == 2 ? ((size_t)(N / 4) * 32)
                              : (size_t)N * 32;
    clSetKernelArg(knl, 0, sizeof(cl_mem), &a);
    clSetKernelArg(knl, 1, sizeof(cl_mem), &b);
    clSetKernelArg(knl, 2, sizeof(cl_mem), &c);
    clSetKernelArg(knl, 3, sizeof(int), &N);
    clSetKernelArg(knl, 4, sizeof(int), &K);
    if (mode == 1) {
        size_t lsz = (size_t)K * sizeof(float);
        clSetKernelArg(knl, 5, lsz, NULL);
    }

    // warmup
    clEnqueueNDRangeKernel(q, knl, 1, NULL, &global, &local, 0, NULL, NULL);
    clFinish(q);
    double t0 = now_ms();
    for (int i = 0; i < iters; i++) {
        clEnqueueNDRangeKernel(q, knl, 1, NULL, &global, &local, 0, NULL, NULL);
    }
    clFinish(q);
    double dt = now_ms() - t0;
    double secs = dt / 1000.0 / iters;
    double bytes = mode == 2 ? ((double)K * 4.0 + (double)N * (K / 32) * 34.0 + (double)N * 4.0)
                 : mode == 1 ? ((double)K * 4.0 + (double)N * (K / 32) * 18.0 + (double)N * 4.0)
                             : ((double)K * 4.0 + (double)N * K * 4.0 + (double)N * 4.0);
    double gbs = bytes / secs / 1e9;
    printf("GPU %-4s N=%d K=%d : %.3f ms/iter  %.2f GB/s effective\n",
           mode == 2 ? "q8_0" : (mode == 1 ? "q4_0" : "f32"), N, K, secs * 1000.0, gbs);
    clReleaseMemObject(a); clReleaseMemObject(b); clReleaseMemObject(c);
    clReleaseKernel(knl); clReleaseProgram(prog); clReleaseCommandQueue(q); clReleaseContext(ctx);
    free(src);
    return 0;
}

static void cpu_bench(int N, int K, int iters) {
    float *a = (float *)malloc((size_t)K * sizeof(float));
    float *b = (float *)malloc((size_t)N * K * sizeof(float));
    float *c = (float *)malloc((size_t)N * sizeof(float));
    for (size_t i = 0; i < K; i++) a[i] = 0.01f * (float)(i % 17);
    for (size_t i = 0; i < (size_t)N * K; i++) b[i] = 0.001f * (float)(i % 13);
    for (int i = 0; i < 3; i++) {
        for (int col = 0; col < N; col++) {
            const float *br = b + (size_t)col * K;
            float s = 0.f;
            for (int k = 0; k < K; k++) s += a[k] * br[k];
            c[col] = s;
        }
    }
    double t0 = now_ms();
    for (int it = 0; it < iters; it++) {
        for (int col = 0; col < N; col++) {
            const float *br = b + (size_t)col * K;
            float s = 0.f;
            for (int k = 0; k < K; k++) s += a[k] * br[k];
            c[col] = s;
        }
    }
    double dt = now_ms() - t0;
    double secs = dt / 1000.0 / iters;
    double bytes = (double)K * 4.0 + (double)N * K * 4.0 + (double)N * 4.0;
    printf("CPU f32  N=%d K=%d : %.3f ms/iter  %.2f GB/s effective  (sink %f)\n",
           N, K, secs * 1000.0, bytes / secs / 1e9, c[0]);
    free(a); free(b); free(c);
}

int main(int argc, char **argv) {
    const char *kpath = argc > 1 ? argv[1] : "kernels/kernels.cl";
    int N = argc > 2 ? atoi(argv[2]) : 4096;
    int K = argc > 3 ? atoi(argv[3]) : 4096;
    int iters = argc > 4 ? atoi(argv[4]) : 20;
    printf("=== Synthetic GEMV (no model) ===\n");
    gpu_bench(kpath, N, K, iters, 0);
    gpu_bench(kpath, N, K, iters, 1);
    gpu_bench(kpath, N, K, iters, 2);
    cpu_bench(N, K, iters);
    return 0;
}