module scene;
import std.file;
import std.stdio;
import std.algorithm;
import std.format : formattedRead;
import vec;
import texture;
import objects;
import std.conv : to, parse;
import std.array : array;
import std.string;
import std.range;

struct Scene {
    fVec3 background;
    fVec3 from;
    fVec3 at;
    fVec3 up;
    float angle;
    uint[2] res;
    Texture[string] textures;
    Obj[] objects;
    Light[] lights;
}

void readPolyray(string filename, ref Scene scene) {
    File file = File(filename);
    int i = 0;

    string line;
    while ((line = file.readln()) !is null) {
        auto parts = line.splitter;
        if (parts.empty) continue;
        auto keyword = parts.front; // char[], no allocation

        switch(keyword) {
            case "background":
                float x, y, z;
                formattedRead(
                    line, " background <%f, %f, %f>",
                    x, y, z
                );
                scene.background = fVec3(x, y, z);
            break;
            case "viewpoint":
                line = file.readln();
                formattedRead(
                    line, " from <%f, %f, %f>",
                    scene.from.x,
                    scene.from.y,
                    scene.from.z
                );

                line = file.readln();
                formattedRead(
                    line, " at <%f, %f, %f>",
                    scene.at.x,
                    scene.at.y,
                    scene.at.z
                );

                line = file.readln();
                formattedRead(
                    line, " up <%f, %f, %f>",
                    scene.up.x,
                    scene.up.y,
                    scene.up.z
                );

                line = file.readln();
                formattedRead(line, " angle %f", scene.angle);

                file.readln();
                file.readln();
                line = file.readln();
                formattedRead(
                    line, " resolution %d, %d",
                    scene.res[0],
                    scene.res[1]
                );
            break;
            case "define":
                Texture text;
                string nameBuf;
                formattedRead(line, " define %s", nameBuf);
                auto name = nameBuf.idup;

                file.readln();
                file.readln();

                while ((line = file.readln()).indexOf("}") == -1) {
                    if (line.indexOf("ambient") != -1) {
                        formattedRead(
                            line, " ambient <%f, %f, %f>, %f",
                            text.ambV.x,
                            text.ambV.y,
                            text.ambV.z,
                            text.ambS
                        );
                    } else if (line.indexOf("diffuse") != -1) {
                        formattedRead(
                            line, " diffuse <%f, %f, %f>, %f",
                            text.diffV.x,
                            text.diffV.y,
                            text.diffV.z,
                            text.diffS
                        );
                    } else if (line.indexOf("specular") != -1) {
                        formattedRead(line, " specular white, %f", text.specl);
                    } else if (line.indexOf("microfacet") != -1) {
                        formattedRead(line, " microfacet Phong %f", text.mcrfacet);
                    } else if (line.indexOf("reflection") != -1) {
                        formattedRead(line, " reflection white, %f", text.refl);
                    }
                }

                scene.textures[name.strip()] = text;
            break;
            case "object":
                if (line.indexOf("polygon") != -1) {
                    uint vCount; 
                    formattedRead(line, " object { polygon %d,", vCount);
                    Polygon polygon = new Polygon();
                    polygon.verts.reserve(vCount);
                    auto polyParts = line
                        .splitter!(c => c.among!('{', '}', '<', '>', ',', ' '))
                        .map!strip
                        .filter!(s => s.length > 0)
                        .array;

                    polyParts[0 .. $-1]
                        .chunks(3)
                        .each!(t => polygon.verts ~= fVec3(
                            t[0].parse!float,
                            t[1].parse!float,
                            t[2].parse!float
                        ));

                    polygon.texture = polyParts[$ - 1];
                    scene.objects ~= polygon;
                } else {
                    Sphere sphere = new Sphere();
                    formattedRead(
                        line, " object { sphere <%f, %f, %f>, %f %s }",
                        sphere.origin.x, sphere.origin.y, sphere.origin.z,
                        sphere.r,
                        sphere.texture
                    );

                    scene.objects ~= sphere;
                }
            break;
            case "light":
                Light l;
                formattedRead(
                    line, " light <%f, %f, %f>, <%f, %f, %f>", 
                    l.color.x, l.color.y, l.color.z,
                    l.point.x, l.point.y, l.point.z
                );
                
                scene.lights ~= l;
            break;
            default:
        } 

        i++;
    }
}