import std.stdio;
import std.math;
import scene;
import vec;
import objects;
import camera;
import std.datetime;
import std.datetime.stopwatch;

enum kDegToRad = 3.14159265358979323846f / 180.0f;

void main() {
    Scene scene;
    readPolyray("data/balls3-color.pi", scene);
    StopWatch sw;
    sw.start();

    bVec3[] image = new bVec3[scene.res[0] * scene.res[1]];
    uint image_width = scene.res[1], image_height = scene.res[0];
    float fovRad = cast(float)(scene.angle) * kDegToRad;

    auto camera = Camera(scene);

    float vp_h = 2 * tan(fovRad / 2.0), vp_w = vp_h;

    for (int j = 0; j < image_height; j++) {
        for (int i = 0; i < image_width; i++) {
            float u = float(i) / float(image_width - 1);
            float v = float(j) / float(image_height - 1);

            float x = float(u - 0.5) * float(vp_w);
            float y = float(0.5 - v) * float(vp_h);

            Ray ray;
            ray.e = scene.from;
            ray.d = normalize(-camera.w + x * camera.u + y * camera.v);
            double t_star = double.max;
            fVec3 color = scene.background;

            foreach (obj; scene.objects) {
                double hit;
                if (obj.intersect(ray, hit)) {
                    if (hit > 0 && hit < t_star) {
                        t_star = hit;
                        color = scene.textures[obj.texture].diffuse_trio;
                    }
                }
            }

            image[j * image_width + i] = bVec(color);
        }
    }

    string ppmname = "out/trace.ppm";
    File ppm = File(ppmname, "wb");

    ppm.writef("P6\n%d %d\n255\n", image_width, image_height);
    ppm.rawWrite(cast(ubyte[])(image));

    sw.stop();
    writefln("%f seconds", sw.peek.total!"seconds");
}
