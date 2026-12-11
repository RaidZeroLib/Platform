#include "{{name}}/{{name}}.hpp"
#include "pros/rtos.hpp"

namespace {{name}} {

double seconds() { return pros::millis() / 1000.0; }

}  // namespace {{name}}
