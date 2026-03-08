module objects;
import vec;
import texture;
import std.math;

enum EPSILON = 1e-6f;

struct Light {
    fVec3 color;
    fVec3 point;
}

struct Ray {
    fVec3 e;
    fVec3 d;
}

abstract class Obj {
    string texture;
    abstract bool intersect(in Ray ray, out float hit);
    abstract @property fVec3 surface_normal(in fVec3 point); 
}

final class Polygon : Obj {
    fVec3[] verts;
    bool computed_normal = false;
    bool computed_axis = false;
    fVec3 normal;
    fVec2[] verts_2d;
    uint ax_0 = 0, ax_1 = 1;

    override @property fVec3 surface_normal(in fVec3 point) {
        if (!computed_normal) precompute_normal();
        return normal;
    }

    bool precompute_normal() {
        if (verts.length < 3) return false;

        auto v0 = verts[0], v1 = verts[1], v2 = verts[2];

        auto e0 = v1 - v0, e1 = v2 - v0;
        auto nvec = cross(e0, e1);

        double nlen2 = dot(nvec, nvec);
        if (nlen2 < EPSILON * EPSILON) return false;

        this.normal = normalize(nvec);

        computed_normal = true;
        return true;
    }

    bool precompute_axis() {
        double abs_x = abs(normal.x), abs_y = abs(normal.y), abs_z = abs(normal.z);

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

        verts_2d.reserve(verts.length);
        foreach (v; verts) {
            verts_2d ~= fVec2(v[ax_0], v[ax_1]);
        }

        computed_axis = true;
        return true;
    }

    override bool intersect(in Ray ray, out float hit) {
        hit = -1;
        if (verts.length < 3) return false;

        if (!computed_normal) precompute_normal();
        
        double denom = dot(this.normal, ray.d);
        if (denom.isClose(0.0)) return false;

        float t = dot(this.normal, verts[0] - ray.e) / denom;
        if (t < 0.0 || t.isClose(0.0)) return false;

        auto p = ray.e + (t * ray.d);

        if (!computed_axis) precompute_axis();

        fVec2 p_2d = fVec2(p[ax_0], p[ax_1]);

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

    override @property fVec3 surface_normal(in fVec3 point) {
        return normalize(point - origin);
    }

    override bool intersect(in Ray ray, out float hit) {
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
        double t_hit = (t1 > 0.0) ? t1 : ((t0 > 0.0) ? t0 : -1.0);
        if (t_hit > 0.0) {
            hit = t_hit;
            return true;
        }

        return false;
    }
}
