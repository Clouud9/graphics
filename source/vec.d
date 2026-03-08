module vec;

import std.math : sqrt, pow;
import std.traits;

/// Generic N-dimensional vector
struct Vec(T, size_t N) {
    T[N] data;

    alias value_type = T;

    /// Array constructor: Vec!float([1.0f, 2.0f])
    this(T[N] values) {
        data = values;
    }

    /// Component constructor for 2D vectors
    static if (N == 2) {
        this(T x, T y) {
            data[0] = x;
            data[1] = y;
        }
    }

    /// Component constructor for 3D vectors
    static if (N == 3) {
        this(T x, T y, T z) {
            data[0] = x;
            data[1] = y;
            data[2] = z;
        }
    }

    /// Component constructor for 4D vectors
    static if (N == 4) {
        this(T x, T y, T z, T w) {
            data[0] = x;
            data[1] = y;
            data[2] = z;
            data[3] = w;
        }
    }

    /// Indexing
    ref T opIndex(size_t i) return {
        return data[i];
    }

    T opIndex(size_t i) const {
        return data[i];
    }

    @property ref T x()() if (N >= 1) {
        return data[0];
    }

    @property ref T y()() if (N >= 2) {
        return data[1];
    }

    @property ref T z()() if (N >= 3) {
        return data[2];
    }

    @property ref T w()() if (N >= 4) {
        return data[3];
    }

    // Member operator overloads so D resolves `a + b` on Vec instances.
    Vec opBinary(string op)(Vec rhs) if (op == "+" || op == "-" || op == "*" || op == "/") {
        Vec r;
        static foreach (i; 0 .. N)
            mixin("r[i] = this[i] " ~ op ~ " rhs[i];");
        return r;
    }

    /// Compound assignment with a float scalar (for non-float Vec types, e.g. scaling)
    ref Vec opOpAssign(string op : "*")(float s) {
        static foreach (i; 0 .. N)
            data[i] = cast(T)(data[i] * s);
        return this;
    }

    /// Compound assignment with a scalar: v += s, v -= s, v *= s, v /= s
    ref Vec opOpAssign(string op)(T s)
    if (op == "+" || op == "-" || op == "*" || op == "/") {
        static foreach (i; 0 .. N)
            mixin("data[i] " ~ op ~ "= s;");
        return this;
    }

    /// Compound assignment with another vector: v += u, v -= u, v *= u, v /= u
    ref Vec opOpAssign(string op)(Vec rhs)
    if (op == "+" || op == "-" || op == "*" || op == "/") {
        static foreach (i; 0 .. N)
            mixin("data[i] " ~ op ~ "= rhs[i];");
        return this;
    }

    Vec opBinary(string op)(Vec rhs) const
    if (op == "+" || op == "-" || op == "*" || op == "/") {
        Vec r;
        static foreach (i; 0 .. N)
            mixin("r[i] = this[i] " ~ op ~ " rhs[i];");
        return r;
    }

    Vec opBinary(string op)(T s) if (op == "+" || op == "-" || op == "*" || op == "/") {
        Vec r;
        static foreach (i; 0 .. N)
            mixin("r[i] = this[i] " ~ op ~ " s;");
        return r;
    }

    Vec opBinaryRight(string op)(T s) if (op == "+" || op == "-" || op == "*" || op == "/") {
        Vec r;
        static foreach (i; 0 .. N)
            mixin("r[i] = s " ~ op ~ " this[i];");
        return r;
    }

    Vec opBinary(string op : "*")(float s) const {
        Vec r;
        static foreach (i; 0 .. N)
            r[i] = this[i] * s;
        return r;
    }

    Vec opBinaryRight(string op : "*")(float rhs) const {
        Vec r;
        static foreach (i; 0 .. N)
            r[i] = rhs * this[i];
        return r;
    }

    Vec opUnary(string op)() if (op == "-") {
        Vec r;
        static foreach (i; 0 .. N)
            r[i] = -this[i];
        return r;
    }

    //////////////////////////////////////////////////////////////////////
    // vector * matrix (left side)
    Vec!(T, N) opBinary(string op, T, size_t N)(Vec!(T, N) v, Mat!(T, N) m)
            if (op == "*") {
        Vec!(T, N) result;
        foreach (i; 0 .. N) {
            result[i] = v[0] * m[i][0];

            foreach (j; 1 .. N)
                result[i] += v[j] * m[i][j];
        }
        return result;
    }
}

alias fVec2 = Vec!(float, 2);
alias fVec3 = Vec!(float, 3);
alias fVec4 = Vec!(float, 4);
alias bVec2 = Vec!(ubyte, 2);
alias bVec3 = Vec!(ubyte, 3);
alias bVec4 = Vec!(ubyte, 4);

// Linear algebra / GLSL-style functions
//

T dot(T, size_t N)(Vec!(T, N) a, Vec!(T, N) b) {
    T sum = 0;
    static foreach (i; 0 .. N)
        sum += a[i] * b[i];
    return sum;
}

auto length(T, size_t N)(Vec!(T, N) v) {
    return sqrt(dot(v, v));
}

Vec!(T, N) normalize(T, size_t N)(Vec!(T, N) v) {
    auto len = length(v);
    // You might want to guard against zero length in your usage.
    return v / len;
}

Vec!(T, N) clamp(T, size_t N)(Vec!(T, N) v, T minVal, T maxVal) {
    Vec!(T, N) r;
    static foreach (i; 0 .. N)
        r[i] = v[i] < minVal ? minVal : v[i] > maxVal ? maxVal : v[i];
    return r;
}

// Floating‑point version
T clamp_dot(T, size_t N)(Vec!(T, N) v1, Vec!(T, N) v2, T min = 0, T max = 1)
if (isFloatingPoint!T) 
{   
    static import std.algorithm;
    return std.algorithm.clamp(dot(v1, v2), min, max);
}

// Integer version
T clamp_dot(T, size_t N)(Vec!(T, N) v1, Vec!(T, N) v2, T min = 0, T max = 1)
if (isIntegral!T)
{
    static import std.algorithm;
    return std.algorithm.clamp(dot(v1, v2), min, max);
}

Vec!(T, N) mix(T, size_t N)(Vec!(T, N) a, Vec!(T, N) b, T t) {
    // GLSL mix: a*(1-t) + b*t
    return a * (cast(T) 1 - t) + b * t;
}

Vec!(T, N) pow(T, size_t N)(Vec!(T, N) v, T e) {
    static import std.math;
    Vec!(T, N) r;
    static foreach (i; 0 .. N)
        r[i] = std.math.pow(v[i], e);
    return r;
}

Vec!(T, 3) cross(T)(Vec!(T, 3) a, Vec!(T, 3) b) {
    Vec!(T, 3) r;
    r[0] = a[1] * b[2] - a[2] * b[1];
    r[1] = a[2] * b[0] - a[0] * b[2];
    r[2] = a[0] * b[1] - a[1] * b[0];
    return r;
}

size_t dimensions(T, size_t N)(Vec!(T, N) v) {
    return N;
}

Vec!(ubyte, N) toByteVec(size_t N)(Vec!(float, N) v) {
    Vec!(ubyte, N) r;
    static foreach (i; 0 .. N)
        r[i] = cast(ubyte)(255 * v[i]);
    return r;
}

Vec!(ubyte, N) bVec(size_t N)(Vec!(float, N) v) {
    Vec!(ubyte, N) r;
    static foreach (i; 0 .. N)
        r[i] = cast(ubyte)(255.0f * v[i]);
    return r;
}

//
// Multi-component swizzles as examples (read-only).
// Full GLSL-style swizzling is possible but gets combinatorial fast.
// Single-component swizzles (x, y, z, w) are defined as member properties
// in the struct and support both reading and assignment.
//

@property fVec2 xy(fVec3 v) {
    return fVec2(v[0], v[1]);
}

@property fVec2 yz(fVec3 v) {
    return fVec2(v[1], v[2]);
}

@property fVec3 xyz(fVec4 v) {
    return fVec3(v[0], v[1], v[2]);
}

//
// Unit tests
//
unittest {
    auto a = fVec3(1.0f);
    auto b = fVec3(2.0f);

    auto c = a + b;
    assert(c[0] == 3 && c[1] == 3 && c[2] == 3);

    auto d = 2.0f * b;
    assert(d[0] == 4 && d[1] == 4 && d[2] == 4);

    auto e = normalize(fVec3(3, 0, 0));
    assert(e[0] == 1 && e[1] == 0 && e[2] == 0);

    auto dp = dot(a, b);
    assert(dp == 6);

    auto cl = clamp(fVec3(-1, 0.5f, 2), 0.0f, 1.0f);
    assert(cl[0] == 0 && cl[1] == 0.5f && cl[2] == 1.0f);

    auto cr = cross(fVec3(1, 0, 0), fVec3(0, 1, 0));
    assert(cr[0] == 0 && cr[1] == 0 && cr[2] == 1);

    auto bv = toByteVec(fVec3(0.0f, 0.5f, 1.0f));
    assert(bv[0] == 0 && bv[1] > 120 && bv[2] == 255);

    // swizzle sanity
    auto v4 = fVec4(1, 2, 3, 4);
    auto v3 = v4.xyz;
    assert(v3[0] == 1 && v3[1] == 2 && v3[2] == 3);
}
