// NxN-dimensional matrix class template
// based on ideas from Nathan Reed
// http://www.reedbeta.com/blog/2013/12/28/on-vector-math-libraries/
module mat;
import vec; // assuming Vec is in a module called vec
import std.math : abs;
import std.algorithm.mutation : swap;

/////////////////////////////////////////////////////////////////////
// NxN matrix template
struct Mat(T, size_t N) {
    alias value_type = T;
    Vec!(T, N)[N] data; // matrix storage

    //////////////////////////////////////////////////////////////////////
    // constructors

    // matrix with val on diagonal
    this(T val) {
        foreach (i; 0 .. N) {
            foreach (j; 0 .. N) {
                data[i][j] = T(0);
            }
            data[i][i] = val;
        }
    }

    // constructor from list of elements
    this(T[] values...) {
        assert(values.length == N * N);
        T* dataptr = cast(T*) data.ptr;
        foreach (i, v; values) {
            dataptr[i] = v;
        }
    }

    // constructor from list of vectors (columns)
    this(Vec!(T, N)[] cols...) {
        assert(cols.length == N);
        foreach (i, col; cols) {
            data[i] = col;
        }
    }

    //////////////////////////////////////////////////////////////////////
    // array-like access
    Vec!(T, N) opIndex(size_t i) const {
        return data[i];
    }

    ref Vec!(T, N) opIndex(size_t i) {
        return data[i];
    }

    //////////////////////////////////////////////////////////////////////
    // unary negation
    Mat!(T, N) opUnary(string op)() const if (op == "-") {
        Mat!(T, N) result;
        foreach (i; 0 .. N)
            foreach (j; 0 .. N)
                result[i][j] = -this[i][j];
        return result;
    }

    //////////////////////////////////////////////////////////////////////
    // binary operators
    Mat!(T, N) opBinary(string op)(Mat!(T, N) m2) const if (op == "+" || op == "-") {
        Mat!(T, N) result;
        foreach (i; 0 .. N)
            foreach (j; 0 .. N)
                mixin("result[i][j] = this[i][j] " ~ op ~ " m2[i][j];");
        return result;
    }

    // matrix * matrix
    Mat!(T, N) opBinary(string op)(Mat!(T, N) m2) const if (op == "*") {
        Mat!(T, N) result;
        foreach (i; 0 .. N) {
            foreach (j; 0 .. N) {
                result[j][i] = this[0][i] * m2[j][0];

                foreach (k; 1 .. N)
                    result[j][i] += this[k][i] * m2[j][k];
            }
        }
        return result;
    }

    // matrix * vector
    Vec!(T, N) opBinary(string op)(Vec!(T, N) v) const if (op == "*") {
        Vec!(T, N) result;
        foreach (j; 0 .. N) {
            result[j] = this[0][j] * v[0];

            foreach (i; 1 .. N)
                result[j] += this[i][j] * v[i];
        }
        return result;
    }

    // matrix * scalar
    Mat!(T, N) opBinary(string op)(T s) const if (op == "*" || op == "/") {
        Mat!(T, N) result;
        foreach (i; 0 .. N)
            foreach (j; 0 .. N)
                mixin("result[i][j] = this[i][j] " ~ op ~ " s;");
        return result;
    }

    // scalar * matrix (right side)
    Mat!(T, N) opBinaryRight(string op)(T s) const if (op == "*") {
        Mat!(T, N) result;
        foreach (i; 0 .. N)
            foreach (j; 0 .. N)
                result[i][j] = s * this[i][j];
        return result;
    }
}

//////////////////////////////////////////////////////////////////////
// matrix size
int dimensions(T, size_t N)(const Mat!(T, N) m) {
    return N;
}

//////////////////////////////////////////////////////////////////////
// transpose
Mat!(T, N) transpose(T, size_t N)(Mat!(T, N) m) {
    Mat!(T, N) result;
    foreach (i; 0 .. N)
        foreach (j; 0 .. N)
            result[i][j] = m[j][i];
    return result;
}

//////////////////////////////////////////////////////////////////////
// inverse of matrix, using Gaussian elimination
Mat!(T, N) inverse(T, size_t N)(Mat!(T, N) mat) {
    Mat!(T, N) inv = Mat!(T, N)(T(1));

    // eliminate one row at a time
    foreach (i; 0 .. N) {
        // swap un-eliminated row with largest value
        foreach (j; i + 1 .. N) {
            if (abs(mat[j][i]) > abs(mat[i][i])) {
                swap(inv.data[i], inv.data[j]);
                swap(mat.data[i], mat.data[j]);
            }
        }

        // set first element to 1
        inv.data[i] = inv[i] / mat[i][i];
        mat.data[i] = mat[i] / mat[i][i];

        // eliminate from all other rows
        foreach (j; 0 .. N) {
            if (j == i)
                continue;
            inv.data[j] = inv[j] - inv[i] * mat[j][i];
            mat.data[j] = mat[j] - mat[i] * mat[j][i];
        }
    }

    return inv;
}
