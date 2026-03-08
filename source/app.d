import std.stdio;
import std.math;
import scene;
import vec;
import objects;
import camera;
import std.datetime;
import std.datetime.stopwatch;

enum kDegToRad = 3.14159265358979323846f / 180.0f;
enum kMinContribution = 1f / 255f;
enum kEps = 1e-3f;
enum gamma = 2.2f;

void main(string[] args) {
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
            
            auto color = trace(scene, ray);
            color = pow(color, 1.0f / gamma);
            color = clamp(color, 0.0f, 1.0f);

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

fVec3 trace(ref Scene scene, ref Ray ray, uint depth = 0, float refl = 1.0f) {
    // Base Cases
    if (refl < kMinContribution || depth >= 15) return fVec3( 0, 0, 0 );

    float hit = -1;
    Obj obj = closest_object(scene, ray, hit);
    if (obj is null)
        return scene.background;

    fVec3 p = ray.e + (hit * ray.d);

    auto text = scene.textures[obj.texture];

    auto n = normalize(obj.surface_normal(p));
    auto v = -normalize(ray.d);
    auto r = text.refl;
    const auto F_refl = r + (1.0f - r) * pow(1 - clamp_dot(n, v), 5.0f);

    auto s = text.specl;
    auto d = text.diffS;
    auto D = text.diffV;
    auto e = text.mcrfacet;

    fVec3 C_rest = text.ambS * text.ambV;
    foreach (ref Light light; scene.lights) {
        auto l_i = normalize(light.point - p);
        auto l_dist = length(light.point - p);
        auto h_i = normalize(v + l_i);
        
        auto F_light_i = s + (1 - s) * pow(1 - clamp_dot(h_i, v), 5.0f);
        auto C_light_i = (1 - F_light_i) * d * D + F_light_i * fVec3(1, 1, 1) * pow(clamp_dot(n, h_i), e) * ((e + 2) / 8);

        float shadow = anyhit(scene, Ray(p, l_i), l_dist);
        float nDotL = clamp_dot(n, l_i);
        C_rest += (1.0f - shadow) * light.color * nDotL * C_light_i;
    }

    // Ray reflected_ray = reflect(ray, n, p);
    // auto reflect_color = trace(scene, reflected_ray, depth + 1, refl * r);

    //return (1 - F_refl) * C + F_refl * fVec3 (1, 1, 1 ); // Nicer effect when matte-only
    Ray refl_ray = reflect(ray, obj.surface_normal(p), p);
    return (1 - F_refl) * C_rest + F_refl * fVec3(1, 1, 1) * trace(scene, refl_ray, depth + 1, refl * r);
}

float anyhit(ref Scene scene, Ray ray, ref float distance) {
    float hit = 0;
    foreach (ref obj; scene.objects) {
        if (obj.intersect(ray, hit) && hit > kEps && hit < distance) {
            return 1.0f;
        }
    }

    return 0f;
}

Ray reflect(ref Ray ray, in fVec3 surface_normal, ref fVec3 origin) {
    auto v = -ray.d;
    auto n = surface_normal;
    auto r = -v + (2 * dot(n, v) * n);

    return Ray(origin + kEps * surface_normal, r);
}

Obj closest_object(ref Scene scene, Ray ray, out float hit) {
    float hit_star = float.max;
    Obj found = null;

    foreach (obj; scene.objects) {
        if (obj.intersect(ray, hit)) {
            if (hit > 0 && hit < hit_star) {
                found = obj;
                hit_star = hit;
            }
        }
    }

    hit = hit_star;
    return found;
}