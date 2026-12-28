#define _GNU_SOURCE
#include <dlfcn.h>
#include <link.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <zlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

// Only BlobSet's native string path reaches this helper, not binary parts or
// transparent strings. Assign copies the temporary bytes into Gecko's allocator.
struct utf8_string {
    const char *data;
    uint32_t length;
};

typedef bool (*assign_fn)(struct utf8_string *, const char *, size_t, const void *);

static bool native_endings(struct utf8_string *s, assign_fn assign) {
    const char *src = s->data;
    size_t len = s->length;
    if (!memchr(src, '\r', len) && !memchr(src, '\n', len))
        return true;
    char *buf = malloc(2 * len);
    if (!buf)
        return false;
    size_t n = 0;
    for (size_t i = 0; i < len; ++i) {
        if (src[i] == '\r' || src[i] == '\n') {
            if (src[i] == '\r' && i + 1 < len && src[i + 1] == '\n')
                ++i;
            buf[n++] = '\r';
            buf[n++] = '\n';
        } else {
            buf[n++] = src[i];
        }
    }
    static const char nothrow;
    bool ok = n <= INT32_MAX && assign(s, buf, n, &nothrow);
    free(buf);
    return ok;
}

static void refuse(void);
static __typeof__(deflateInit2_) *init2;
static __typeof__(deflateSetHeader) *set_header;

// LD_AUDIT has a separate linker namespace. Use Firefox's already loaded
// libz for both operations so the stream stays with its original allocator.
static void resolve_zlib(void) {
    void *z = dlmopen(LM_ID_BASE, "libz.so.1", RTLD_NOLOAD | RTLD_NOW);
    if (!z || !(init2 = dlsym(z, "deflateInit2_")) ||
        !(set_header = dlsym(z, "deflateSetHeader")))
        refuse();
}

static int init_compression(z_streamp stream, int bits) {
    static pthread_once_t once = PTHREAD_ONCE_INIT;
    static gz_header header = {.os = 10};
    pthread_once(&once, resolve_zlib);
    int rc = init2(stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, bits, 8,
                   Z_DEFAULT_STRATEGY, ZLIB_VERSION, sizeof(*stream));
    if (rc == Z_OK && bits == 15 + 16 && set_header(stream, &header) != Z_OK)
        refuse();
    return rc;
}

struct site {
    size_t offset, size;
    const char *original, *replacement;
    size_t immediate;
    uintptr_t helper;
};
#include "sites.h"

unsigned int la_version(unsigned int version) {
    return version >= LAV_CURRENT ? LAV_CURRENT : 0;
}

static void refuse(void) {
    static const char message[] = "firefox-runtime-patch: incompatible libxul or memory protection failure\n";
    ssize_t ignored = write(STDERR_FILENO, message, sizeof(message) - 1);
    (void)ignored;
    _exit(125);
}

// glibc calls this before libxul runs its initializers. Verify all sites
// before changing any private pages, and never map them writable + executable.
unsigned int la_objopen(struct link_map *map, Lmid_t ns, uintptr_t *cookie) {
    (void)cookie;
    const char *name = strrchr(map->l_name, '/');
    if (ns != LM_ID_BASE || strcmp(name ? name + 1 : map->l_name, "libxul.so"))
        return 0;

    unsigned char *base = (unsigned char *)map->l_addr;
    if ((strcmp(map->l_name, WRAPPED) && strcmp(map->l_name, STOCK)) ||
        memcmp(base + NOTE_OFFSET, NOTE, sizeof(NOTE) - 1))
        refuse();

    const size_t count = sizeof(sites) / sizeof(*sites);
    for (size_t i = 0; i < count; ++i)
        if (memcmp(base + sites[i].offset, sites[i].original, sites[i].size))
            refuse();

    for (size_t i = 0; i < count; ++i) {
        const struct site *s = &sites[i];
        size_t start = s->offset & ~(size_t)4095;
        size_t length = s->offset - start + s->size;
        if (mprotect(base + start, length, PROT_READ | PROT_WRITE))
            refuse();
        memcpy(base + s->offset, s->replacement, s->size);
        if (s->helper)
            memcpy(base + s->offset + s->immediate, &s->helper, sizeof(s->helper));
        if (mprotect(base + start, length, PROT_READ | PROT_EXEC))
            refuse();
    }
    return 0;
}
