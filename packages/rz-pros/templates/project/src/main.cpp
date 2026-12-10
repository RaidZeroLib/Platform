#include "main.h"

// Runs once when the program starts, before any competition mode.
void initialize() {
    pros::lcd::initialize();
    pros::lcd::set_text(0, "Hello from {{name}}");
}

// Runs while the robot is disabled by field control.
void disabled() {}

// Runs after initialize() when connected to field control, e.g. to choose an autonomous routine.
void competition_initialize() {}

// Runs during the autonomous period.
void autonomous() {}

// Runs during driver control: arcade drive with the left stick.
void opcontrol() {
    pros::Controller controller(pros::E_CONTROLLER_MASTER);
    pros::MotorGroup left({1, 2, 3});
    pros::MotorGroup right({-4, -5, -6});

    while (true) {
        int forward = controller.get_analog(pros::E_CONTROLLER_ANALOG_LEFT_Y);
        int turn = controller.get_analog(pros::E_CONTROLLER_ANALOG_LEFT_X);
        left.move(forward + turn);
        right.move(forward - turn);
        pros::delay(20);
    }
}
