#include "main.h"
#include "pros/version.h"

#include <format>

void initialize() {
    pros::lcd::initialize();
    pros::lcd::set_text(0, std::format("PROS {}", PROS_VERSION_STRING));
}

void opcontrol() {
    pros::Controller controller(pros::E_CONTROLLER_MASTER);
    pros::Motor motor(1);
    while (true) {
        motor.move(controller.get_analog(pros::E_CONTROLLER_ANALOG_LEFT_Y));
        pros::delay(10);
    }
}
