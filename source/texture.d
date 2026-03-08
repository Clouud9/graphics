module texture;
import vec;

struct Texture {
    fVec3 diffV = fVec3(0, 0, 0), ambV = fVec3(0, 0, 0);
    float diffS = 0.0f, ambS = 0.0f;

    float mcrfacet = 0.0f, specl = 0.0f, refl = 0.0f;
}