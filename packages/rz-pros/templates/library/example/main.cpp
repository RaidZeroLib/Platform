#include "main.h"
#include "{{name}}/{{name}}.hpp"

void initialize() { pros::lcd::initialize(); }

void opcontrol() {
    while (true) {
        pros::lcd::print(0, "{{name}}: %.1f s", {{name}}::seconds());
        pros::delay(100);
    }
}
