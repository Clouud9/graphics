module objects;
import vec;
import texture;
import std.math;

enum EPSILON = 1e-6f;

struct Ray {
    fVec3 e;
    fVec3 d;
}

abstract class Obj {
    string texture;
    abstract bool intersect(in Ray ray, out double hit);
}

final class Polygon : Obj {
    fVec3[] verts;

    override bool intersect(in Ray ray, out double hit) {
        hit = -1;
        if (verts.length < 3) return false;

        auto v0 = verts[0], v1 = verts[1], v2 = verts[2];

        auto e0 = v1 - v0, e1 = v2 - v0;
        auto nvec = cross(e0, e1);

        double nlen2 = dot(nvec, nvec);
        if (nlen2 < EPSILON * EPSILON) return false;

        auto normal = normalize(nvec);
        double denom = dot(normal, ray.d);
        if (denom.isClose(0.0)) return false;

        float t = dot(normal, v0 - ray.e) / denom;
        if (t < 0.0 || t.isClose(0.0)) return false;

        auto p = ray.e + (t * ray.d);

        double abs_x = abs(normal.x), abs_y = abs(normal.y), abs_z = abs(normal.z);

        fVec2[] verts_2d;
        uint ax_0 = 0, ax_1 = 1;

        if (abs_x > abs_y && abs_x > abs_z) {
            // Drop X, use YZ plane
            ax_0 = 1;
            ax_1 = 2;
        } else if (abs_y > abs_z) {
            // Drop Y, use XZ plane
            ax_0 = 0;
            ax_1 = 2;
        } else {
            // Drop Z, use XY plane
            ax_0 = 0;
            ax_1 = 1;
        }

        fVec2 p_2d = fVec2(p[ax_0], p[ax_1]);
        verts_2d.reserve(verts.length);
        foreach (v; verts) {
            verts_2d ~= fVec2(v[ax_0], v[ax_1]);
        }

        bool inside = false;
        size_t n = verts_2d.length;

        for (size_t i = 0; i < n; i++) {
            size_t j = (i + 1) % n;
            auto vi = verts_2d[i];
            auto vj = verts_2d[j];

            bool yi_greater = vi[1] > p_2d[1];
            bool yj_greater = vj[1] > p_2d[1];
            if (yi_greater != yj_greater) {
                double denom_y = (vj[1] - vi[1]);
                if (denom_y.isClose(0.0))
                    continue; // avoid division by zero / nearly horizontal edge
                double x_cross = (vj[0] - vi[0]) * (p_2d[1] - vi[1]) / denom_y + vi[0];
                if (p_2d[0] < x_cross)
                    inside = !inside;
            }
        }

        if (inside) {
            hit = t;
            return true;
        }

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

        if (pow(b, 2.0f) - four_ac < 0.0)
            return false;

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
