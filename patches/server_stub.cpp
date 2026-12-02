// Windows build stub: replaces POSIX-socket server.cpp for local benchmarking.
#include "server.h"
#include <cstdio>

void run_relic_interactive(InferenceEngine &, int, float, int)
{
    fprintf(stdout, "Interactive mode is not available in this Windows benchmark build.\n");
}

bool run_relic_server(InferenceEngine &, int, int, float, int)
{
    fprintf(stderr, "Server mode is not available in this Windows benchmark build.\n");
    return false;
}

int run_relic_client(int, const std::string &, int, float, int)
{
    fprintf(stderr, "Client mode is not available in this Windows benchmark build.\n");
    return 1;
}