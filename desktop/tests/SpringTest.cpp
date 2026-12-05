#include "Spring.h"

#include <cmath>
#include <cstdlib>
#include <iostream>
#include <limits>

using mtgram::motion::Spring;

void check(bool condition, const char* message)
{
    if (!condition) {
        std::cerr << message << '\n';
        std::exit(EXIT_FAILURE);
    }
}

int main()
{
    Spring reference;
    reference.retarget(240.0);
    reference.advance(0.125);
    check(reference.position() > 0.0, "Spring did not move toward its target");

    for (const int hz : {60, 120, 144, 240}) {
        Spring sampled;
        sampled.retarget(240.0);
        const int frames = hz / 8;
        for (int frame = 0; frame < frames; ++frame)
            sampled.advance(1.0 / hz);
        sampled.advance(0.125 - static_cast<double>(frames) / hz);
        check(std::abs(sampled.position() - reference.position()) < 1e-8,
              "Position depends on frame partition");
        check(std::abs(sampled.velocity() - reference.velocity()) < 1e-8,
              "Velocity depends on frame partition");
    }

    Spring interrupted;
    interrupted.retarget(240.0);
    interrupted.advance(0.03);
    const double previousPosition = interrupted.position();
    const double previousVelocity = interrupted.velocity();
    interrupted.retarget(-120.0);
    check(interrupted.position() == previousPosition && interrupted.velocity() == previousVelocity,
          "Retarget changed the spring position or velocity immediately");
    interrupted.advance(0.001);
    check(interrupted.position() > previousPosition, "Retarget discarded existing momentum");

    interrupted.advance(std::numeric_limits<double>::quiet_NaN());
    interrupted.retarget(std::numeric_limits<double>::infinity());
    interrupted.advance(3.0);
    check(!interrupted.active() && interrupted.position() == -120.0 && interrupted.velocity() == 0.0,
          "Spring did not settle on the valid target");
}
