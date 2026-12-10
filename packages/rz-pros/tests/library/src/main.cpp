#include "distance/distance.hpp"

#include <v5/assets.hpp>

extern "C" void opcontrol() {
    volatile double x = 3.0;
    volatile double result = bearing(x, 4.0);
    volatile auto message = v5::asset<"message.txt">().size();
    (void)result;
    (void)message;
}
