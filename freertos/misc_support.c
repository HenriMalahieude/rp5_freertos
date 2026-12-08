#include <stddef.h>

void* memset( void *pvD, int iC, size_t xN ) {
    unsigned char *p = pvD;
    while( xN-- ) *p++ = (unsigned char) iC;
    return pvD;
}
