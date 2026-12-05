#include "Spring.h"

#include <cmath>

namespace mtgram::motion {

bool Spring::active() const
{
    return position_ != target_ || velocity_ != 0.0;
}

void Spring::reset(double position)
{
    if (!std::isfinite(position))
        return;

    position_ = target_ = position;
    velocity_ = 0.0;
}

void Spring::retarget(double target)
{
    if (std::isfinite(target))
        target_ = target;
}

void Spring::advance(double elapsedSeconds)
{
    if (!active() || !std::isfinite(elapsedSeconds) || elapsedSeconds <= 0.0)
        return;

    constexpr double decay = 13.0;
    constexpr double angularFrequency = 16.0;
    constexpr double positionTolerance = 0.001;
    constexpr double velocityTolerance = 0.01;
    const double offset = position_ - target_;
    const double sineCoefficient = (velocity_ + decay * offset) / angularFrequency;
    const double envelope = std::exp(-decay * elapsedSeconds);

    if (envelope == 0.0) {
        reset(target_);
        return;
    }

    const double angle = angularFrequency * elapsedSeconds;
    const double cosine = std::cos(angle);
    const double sine = std::sin(angle);
    const double wave = offset * cosine + sineCoefficient * sine;
    position_ = target_ + envelope * wave;
    velocity_ = envelope * (angularFrequency * (sineCoefficient * cosine - offset * sine)
                            - decay * wave);

    if (std::abs(position_ - target_) < positionTolerance
        && std::abs(velocity_) < velocityTolerance) {
        reset(target_);
    }
}

}
