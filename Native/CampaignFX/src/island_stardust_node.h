#ifndef NEMSIS_ISLAND_STARDUST_NODE_H
#define NEMSIS_ISLAND_STARDUST_NODE_H
#include <godot_cpp/classes/node2d.hpp>
#include <godot_cpp/variant/vector2.hpp>

namespace godot {
class NemsisIslandStardust : public Node2D {
    GDCLASS(NemsisIslandStardust, Node2D)
    Vector2 field_size = Vector2(1920, 1080);
    double elapsed = 0.0;
    double redraw_elapsed = 0.0;
protected:
    static void _bind_methods();
public:
    void set_field_size(Vector2 size);
    Vector2 get_field_size() const;
    void _process(double delta) override;
    void _draw() override;
};
}
#endif
