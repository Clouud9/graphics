#include <stdarg.h>

// Hijack MSVC's va_start and redirect it to D's ImportC built-in
#undef va_start
#define va_start(ap, param) __builtin_va_start(ap, param)

#define STBI_NO_SIMD

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"

#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"