#include "test.h"

#include <dlfcn.h>
#include <stdbool.h>

#include "axon/axon.h"

// Reads the Version from plugins/<name>/notch.toml into version. Returns false if there is none.
// It is read at run time, so that a plugin built before its Version changed fails the test.
static bool read_project_version(const char *name, char version[64]) {
    char path[4096];
    snprintf(path, sizeof path, "%s/%s/notch.toml", AXON_PLUGIN_SOURCE_DIR, name);
    FILE *file = fopen(path, "r");
    if (file == NULL) return false;

    char line[1024];
    bool found = false;
    while (!found && fgets(line, sizeof line, file) != NULL) {
        found = sscanf(line, "version = \"%63[^\"]\"", version) == 1;
    }
    fclose(file);

    return found;
}

static void check_plugin(const char *name) {
    int failures_before = test_failures;

    char expected[64] = "";
    CHECK(read_project_version(name, expected));

    char path[4096];
    snprintf(path, sizeof path, "%s/%s.so", AXON_PLUGIN_DIR, name);
    void *plugin = dlopen(path, RTLD_NOW | RTLD_LOCAL);
    CHECK(plugin != NULL);
    if (plugin != NULL) {
        const struct axon_plugin_desc *desc = dlsym(plugin, "axon_plugin");
        CHECK(desc != NULL);
        if (desc != NULL) {
            CHECK_STR(desc->version, expected);
        }
        dlclose(plugin);
    }

    if (test_failures > failures_before) {
        fprintf(stderr, "in plugin %s: %s\n", name, path);
    }
}

TEST(each_plugin_has_the_version_of_its_project_file) {
    static const char *const names[] = {"cursor", "insert", "linenumbers", "mode", "motions", "statusline"};

    for (size_t i = 0; i < sizeof names / sizeof names[0]; i++) {
        check_plugin(names[i]);
    }
}

int main(void) {
    RUN(each_plugin_has_the_version_of_its_project_file);
    return TEST_EXIT();
}
