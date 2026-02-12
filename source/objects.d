module objects;
import vec;
import texture;
import std.math;

struct Ray {
    fVec3 e;
    fVec3 d;
}

abstract class Obj {
    string texture;
    abstract bool intersect(in Ray ray, out double hit);
}

final class Polygon : Obj {
    fVec3[] vertices;
    override bool intersect(in Ray ray, out double hit) {
        return false;
    }
}

final class Sphere : Obj {
    fVec3 origin;
    float r;

    override bool intersect(in Ray ray, out double hit) {
        auto c = this.origin;
        hit = -1;

        auto g = ray.e - c;
        auto b = dot(ray.d, g);
        auto four_ac = dot(g, g) - pow(this.r, 2.0f);

        if (pow(b, 2.0f) - four_ac < 0.0) return false;

        auto disc_sqrt = sqrt(pow(b, 2.0f) - four_ac);

        auto t0 = -b + disc_sqrt;
        auto t1 = -b - disc_sqrt;

        // Find smallest t
        double t_hit = (t0 > 0.0) ? t0 : ((t1 > 0.0) ? t1 : -1.0);
        if (t_hit > 0.0) {
            hit = t_hit;
            return true;
        }

        return false;
    }
}
