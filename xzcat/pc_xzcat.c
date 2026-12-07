// pc-xzcat: decompresses one xz stream from stdin to stdout. Android's toybox has no xz, and
// pc-facetimehd-firmware.sh needs it for the pieces it takes from Apple's update. Uses liblzma (LZMA SDK) from
// external/lzma. Bytes after the end of the stream are ignored. Exit 0 on a complete stream, 1 on a damaged or cut one.
#include <stdio.h>
#include <string.h>

#include "7zCrc.h"
#include "Alloc.h"
#include "Xz.h"
#include "XzCrc64.h"

enum { BUFFER_SIZE = 1 << 16 };

static int fail(const char* why) {
    fprintf(stderr, "pc-xzcat: %s\n", why);
    return 1;
}

int main(void) {
    static Byte in[BUFFER_SIZE];
    static Byte out[BUFFER_SIZE];
    CXzUnpacker xz;
    int result = 0;
    size_t wrote = 0;
    int done = 0;

    CrcGenerateTable();
    Crc64GenerateTable();
    XzUnpacker_Construct(&xz, &g_Alloc);
    XzUnpacker_Init(&xz);

    while (!result && !done && !XzUnpacker_IsStreamWasFinished(&xz)) {
        size_t have = fread(in, 1, sizeof(in), stdin);
        if (have == 0) {
            result = fail("the data ends before the end of the xz stream");
            break;
        }
        const Byte* src = in;
        while (!result && have > 0 && !XzUnpacker_IsStreamWasFinished(&xz)) {
            SizeT srcLen = have;
            SizeT outLen = sizeof(out);
            ECoderStatus status;
            SRes res = XzUnpacker_Code(&xz, out, &outLen, src, &srcLen, 0, CODER_FINISH_ANY, &status);
            if (outLen > 0 && fwrite(out, 1, outLen, stdout) != outLen) {
                result = fail("cannot write the output");
                break;
            }
            wrote += outLen;
            // NO_ARCHIVE after output is whatever follows the stream (Apple's ranges end past it): not an error.
            if (res == SZ_ERROR_NO_ARCHIVE && wrote > 0) {
                done = 1;
                break;
            }
            if (res != SZ_OK) {
                result = fail("not a valid xz stream (data error)");
                break;
            }
            src += srcLen;
            have -= srcLen;
            if (srcLen == 0 && outLen == 0) {
                result = fail("the xz decoder made no progress");
            }
        }
    }

    XzUnpacker_Free(&xz);
    if (result) return result;
    return fflush(stdout) == 0 ? 0 : fail("cannot write the output");
}
