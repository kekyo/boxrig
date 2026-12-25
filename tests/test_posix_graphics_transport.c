/* Direct resource bounds and ownership checks for the shared POSIX reader. */
#include "boxrig/posix.h"
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

int main(void)
{
    const uint8_t data[] = {99, 88, 1, 2, 3, 255};
    char path[] = "/tmp/boxrig-transport-XXXXXX";
    int descriptor = mkstemp(path);
    assert(descriptor != -1);
    assert(write(descriptor, data, sizeof(data)) == (ssize_t)sizeof(data));
    assert(close(descriptor) == 0);
    boxrig_graphics_transport_view transport = {0};
    transport.medium = BOXRIG_GRAPHICS_TRANSPORT_FILE;
    transport.name = (const uint8_t *)path;
    transport.name_length = strlen(path);
    transport.offset = 2;
    transport.data_capacity = 4;
    uint8_t *bytes = NULL;
    size_t length = 0;
    assert(boxrig_posix_read_graphics_transport(&transport, false, &bytes, &length) == BOXRIG_HOST_REQUEST_DENIED);
    assert(bytes == NULL && length == 0 && access(path, F_OK) == 0);
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_SUCCESS);
    assert(length == 4 && memcmp(bytes, data + 2, 4) == 0);
    free(bytes);
    transport.data_capacity = 3;
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(bytes == NULL && length == 0);
    transport.data_capacity = 4;
    transport.offset = UINT64_MAX;
    transport.size = 1;
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(bytes == NULL && length == 0);
    transport.offset = 0;
    transport.size = 7;
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(bytes == NULL && length == 0 && access(path, F_OK) == 0);
    assert(unlink(path) == 0);
    assert(mkfifo(path, 0600) == 0);
    transport.size = 0;
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(bytes == NULL && length == 0);
    assert(unlink(path) == 0);
    assert(boxrig_posix_read_graphics_transport(NULL, true, &bytes, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(bytes == NULL && length == 0);
    assert(boxrig_posix_read_graphics_transport(&transport, true, NULL, &length) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, NULL) == BOXRIG_HOST_REQUEST_UNAVAILABLE);
    char shared[32];
    snprintf(shared, sizeof(shared), "/boxrig-%ld", (long)getpid());
    for (unsigned int explicit_size = 0; explicit_size < 2; ++explicit_size) {
        descriptor = shm_open(shared, O_CREAT | O_EXCL | O_RDWR, 0600);
        assert(descriptor >= 0 && ftruncate(descriptor, sizeof(data)) == 0);
        struct stat state;
        assert(fstat(descriptor, &state) == 0 && state.st_size >= (off_t)sizeof(data));
        void *mapping = mmap(NULL, sizeof(data), PROT_READ | PROT_WRITE, MAP_SHARED, descriptor, 0);
        assert(mapping != MAP_FAILED);
        memcpy(mapping, data, sizeof(data));
        assert(munmap(mapping, sizeof(data)) == 0 && close(descriptor) == 0);
        transport.medium = BOXRIG_GRAPHICS_TRANSPORT_SHARED_MEMORY;
        transport.name = (const uint8_t *)shared;
        transport.name_length = strlen(shared);
        transport.offset = explicit_size ? 2 : 0;
        transport.size = explicit_size ? 4 : 0;
        /* Darwin reports whole pages. Without S, the reported extent applies. */
        transport.data_capacity = explicit_size ? 4 : (size_t)state.st_size;
        assert(boxrig_posix_read_graphics_transport(&transport, false, &bytes, &length) == BOXRIG_HOST_REQUEST_DENIED);
        errno = 0;
        boxrig_host_request_result result = boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length);
        if (result != BOXRIG_HOST_REQUEST_SUCCESS) {
            fprintf(stderr, "shm read failed: size=%llu extent=%lld errno=%d\n",
                (unsigned long long)transport.size, (long long)state.st_size, errno);
            (void)shm_unlink(shared);
        }
        assert(result == BOXRIG_HOST_REQUEST_SUCCESS);
        assert(length == transport.data_capacity);
        assert(memcmp(bytes, data + transport.offset, sizeof(data) - transport.offset) == 0);
        free(bytes);
        assert(shm_open(shared, O_RDONLY, 0) == -1 && errno == ENOENT);
    }
    char temporary[] = "/tmp/boxrig-tty-graphics-protocol-XXXXXX";
    descriptor = mkstemp(temporary);
    assert(descriptor >= 0 && write(descriptor, data, sizeof(data)) == (ssize_t)sizeof(data));
    assert(close(descriptor) == 0);
    transport.medium = BOXRIG_GRAPHICS_TRANSPORT_TEMPORARY_FILE;
    transport.name = (const uint8_t *)temporary;
    transport.name_length = strlen(temporary);
    assert(boxrig_posix_read_graphics_transport(&transport, false, &bytes, &length) == BOXRIG_HOST_REQUEST_DENIED);
    assert(access(temporary, F_OK) == 0);
    assert(boxrig_posix_read_graphics_transport(&transport, true, &bytes, &length) == BOXRIG_HOST_REQUEST_SUCCESS);
    assert(length == 4 && memcmp(bytes, data + 2, 4) == 0);
    free(bytes);
    assert(access(temporary, F_OK) == -1 && errno == ENOENT);
    puts("PASS POSIX graphics permission, offset, capacity, invalid ranges and nonregular resources");
    return 0;
}
