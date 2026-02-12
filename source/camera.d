module camera;
import vec;
import scene;

struct Camera {
    fVec3 u, v, w;

    this(ref Scene scene) {
        this.w = normalize(scene.from - scene.at);
        this.u = normalize(cross(scene.up, this.w));
        this.v = cross(this.w, this.u);
    }
}