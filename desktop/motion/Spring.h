#pragma once

namespace mtgram::motion {

class Spring
{
public:
    double position() const { return position_; }
    double velocity() const { return velocity_; }
    bool active() const;

    void reset(double position);
    void retarget(double target);
    void advance(double elapsedSeconds);

private:
    double position_ = 0.0;
    double velocity_ = 0.0;
    double target_ = 0.0;
};

}
