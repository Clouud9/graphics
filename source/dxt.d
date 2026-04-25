module source.dxt;
import std.getopt;
import std.format;
import std.string : toStringz;
import std.stdio;
import std.algorithm;
import std.range;
import core.stdc.stdlib;

import stb;
import vec;

void write_ppm(string filename, int width, int height, ubyte[] data) {
    File file = File(filename, "wb");
    file.writef("P6\n%d %d\n255\n", width, height);
    file.rawWrite(data);
    file.close();
}

void main(string[] args) {
    string colorTexture;
    getopt(args, "texture", &colorTexture);

    string output = format("out/%s", colorTexture);
    int width, height, channels;
    ubyte* image = stbi_load(colorTexture.toStringz, &width, &height, &channels, 3);

    auto pad_w = (width + 3) & ~3; // round up to multiple of 4
    auto pad_h = (height + 3) & ~3;

    auto padded = new ubyte[pad_w * pad_h * 3];
    padded[] = 0; // Set to black by default

    // Copy image to bigger frame
    foreach (y; 0 .. height) {
        auto dst = padded.ptr + (y * pad_w * 3);
        auto src = image + (y * width * 3);
        memcpy(dst, src, width * 3);
    }

    bVec3[] pixels = padded[0 .. pad_w * pad_h * 3]
        .chunks(3)
        .map!(c => bVec3(c[0], c[1], c[2]))
        .array();

    uint blocksX = width / 4;
    uint blocksY = height / 4;
    size_t total = blocksX * blocksY * 16;

    bVec3[] blocks = new bVec3[pixels.length];

    for (int i = 0; i < total; i++) {
        int block_idx = i / 16;
        int pixel_idx = i % 16;

        int bx = block_idx % blocksX;
        int by = block_idx / blocksX;

        int px = pixel_idx % 4;
        int py = pixel_idx / 4;

        // globalIndex = globalY * pad_w + global_x
        auto globalIndex = (by * 4 + py) * pad_w + (bx * 4 + px);
        auto texel = pixels[globalIndex];
        blocks[i] = texel;
    }

    foreach (by; 0 .. blocksY)
        foreach (bx; 0 .. blocksX) {
            // Collect only real pixels for this block
            bVec3[] realPixels;
            realPixels.reserve(16);

            foreach (py; 0 .. 4)
                foreach (px; 0 .. 4) {
                    int globalX = bx * 4 + px;
                    int globalY = by * 4 + py;

                    // Skip padded texels
                    if (globalX >= width || globalY >= height)
                        continue;

                    int idx = globalY * pad_w + globalX;
                    realPixels ~= pixels[idx];
                }

            // e.g. compute endpoints, PCA, min/max, etc.

            // Calculate mean
            auto mean = fVec3(0, 0, 0);
            foreach (p; realPixels)
                mean += fVec3(p.x, p.y, p.z);

            mean /= realPixels.length;

            // Covariance Matrix Building
            float Cxx = 0, Cxy = 0, Cxz = 0;
            float Cyy = 0, Cyz = 0, Czz = 0;

            foreach (p; realPixels) {
                auto c = fVec3(p.x, p.y, p.z) - mean;

                Cxx += c.x * c.x;
                Cxy += c.x * c.y;
                Cxz += c.x * c.z;

                Cyy += c.y * c.y;
                Cyz += c.y * c.z;
                Czz += c.z * c.z;
            }

            // Find the Eigenvector via Power Iteration
            fVec3 v = fVec3(1, 1, 1); // initial guess

            foreach (i; 0 .. 8) { // 5–8 iterations is enough
                fVec3 v2 = fVec3(
                    Cxx * v.x + Cxy * v.y + Cxz * v.z,
                    Cxy * v.x + Cyy * v.y + Cyz * v.z,
                    Cxz * v.x + Cyz * v.y + Czz * v.z
                );
                v = normalize(v2);
            }

            // v is now the PCA
            // Project pixels onto the axis
            float minProj = float.infinity;
            float maxProj = -float.infinity;

            foreach (p; realPixels) {
                auto c = fVec3(p.x, p.y, p.z) - mean;
                float proj = dot(c, v);

                minProj = stb.min(minProj, proj);
                maxProj = stb.max(maxProj, proj);
            }

            // Compute unquantized endpoints
            fVec3 end0 = vec.clamp(mean + v * minProj, float(0), float(255));
            fVec3 end1 = vec.clamp(mean + v * maxProj, float(0), float(255));

            bVec3 en0 = bVec(end0);
            bVec3 en1 = bVec(end1);

            // Convert to RGB 565
            RGB565 e0 = ushort(((en0.x & 0xF8) << 8) | ((en0.y & 0xFC) << 3) | (en0.z >> 3));
            RGB565 e1 = ushort(((en1.x & 0xF8) << 8) | ((en1.y & 0xFC) << 3) | (en1.z >> 3));
        }

    ubyte[] output_pixels = cast(ubyte[]) blocks;
    write_ppm("out/output.ppm", pad_w, pad_h, output_pixels);
}

unittest {
        writeln(RGB565.sizeof);

    DXTBlock b;
    writeln(DXTBlock.sizeof);

    b.block = 0;
    b.c0 = 3;
    b.k0 = 0xAAAA;

    ubyte* p = cast(ubyte*)&b;
    foreach (i; 0 .. DXTBlock.sizeof)
        writefln("byte[%d] = %02X", i, p[i]);
}

union RGB565 {
    ushort rgb;

    struct {
        ushort r : 5;
        ushort g : 6;
        ushort b : 5;
    }

    this(ushort us) {
        rgb = us;
    }

    ref RGB565 opAssign(ushort rhs) {
        rgb = rhs;
        return this;
    }
}

union DXTBlock {
    ulong block;

    struct {
        ushort k0;
        ushort k1;
    
        uint c0 : 2;
        uint c1 : 2;
        uint c2 : 2;
        uint c3 : 2;

        uint c4 : 2;
        uint c5 : 2;
        uint c6 : 2;
        uint c7 : 2;

        uint c8 : 2;
        uint c9 : 2;
        uint c10 : 2;
        uint c11 : 2;

        uint c12 : 2;
        uint c13 : 2;
        uint c14 : 2;
        uint c15 : 2;
    }
}
