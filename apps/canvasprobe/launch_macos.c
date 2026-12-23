// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Finder cannot pass startup arguments. Replace this process with Wired
// from the same bundle, preserving the user's additional command line.
#include <mach-o/dyld.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv) {
    char path[PATH_MAX];
    uint32_t size = sizeof(path);
    if (_NSGetExecutablePath(path, &size) != 0) return EXIT_FAILURE;
    char *name = strrchr(path, '/');
    if (!name || (size_t)(name + 1 - path) + sizeof(WIRED_BINARY) > sizeof(path))
        return EXIT_FAILURE;
    memcpy(name + 1, WIRED_BINARY, sizeof(WIRED_BINARY));

    char **args = calloc((size_t)argc + 4, sizeof(*args));
    if (!args) return EXIT_FAILURE;
    args[0] = path;
    args[1] = "+set";
    args[2] = "cl_startApp";
    args[3] = "canvasprobe";
    for (int i = 1; i < argc; ++i) args[i + 3] = argv[i];
    execv(path, args);
    perror(path);
    free(args);
    return EXIT_FAILURE;
}
