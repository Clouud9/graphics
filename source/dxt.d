module source.dxt;
import std.getopt;
import std.format;
import std.string : toStringz;
import std.stdio;
import std.algorithm;
import std.range;

import stb;
import vec;

void main(string[] args) {
    string colorTexture;
    getopt(args, "texture", &colorTexture);

    string output = format("out/%s", colorTexture);
    int width, height, channels;
    ubyte* image = stbi_load(colorTexture.toStringz, &width, &height, &channels, 3);

    bVec3[] pixels = image[0 .. width * height * 3]
        .chunks(3)
        .map!(c => bVec3(c[0], c[1], c[2]))
        .array();

    
}