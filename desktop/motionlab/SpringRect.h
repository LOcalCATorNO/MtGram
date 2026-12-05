#pragma once

#include <QObject>
#include <QRectF>
#include <QtQml/qqmlregistration.h>
#include <algorithm>
#include <array>
#include "Spring.h"

class SpringRect : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QRectF value READ value NOTIFY changed)
    Q_PROPERTY(bool active READ active NOTIFY changed)

public:
    explicit SpringRect(QObject* parent = nullptr) : QObject(parent) {}
    QRectF value() const
    {
        return {channels_[0].position(), channels_[1].position(),
                std::max(0.0, channels_[2].position()), std::max(0.0, channels_[3].position())};
    }

    bool active() const
    {
        return std::ranges::any_of(channels_, &mtgram::motion::Spring::active);
    }

    Q_INVOKABLE void jump(const QRectF& rectangle)
    {
        const auto coordinates = components(rectangle);
        for (std::size_t channel = 0; channel < channels_.size(); ++channel)
            channels_[channel].reset(coordinates[channel]);
        emit changed();
    }

    Q_INVOKABLE void retarget(const QRectF& rectangle)
    {
        const auto coordinates = components(rectangle);
        for (std::size_t channel = 0; channel < channels_.size(); ++channel)
            channels_[channel].retarget(coordinates[channel]);
        emit changed();
    }

    Q_INVOKABLE void advance(double seconds)
    {
        for (auto& spring : channels_)
            spring.advance(seconds);
        emit changed();
    }

signals:
    void changed();

private:
    static std::array<double, 4> components(const QRectF& rectangle)
    {
        return {rectangle.x(), rectangle.y(), rectangle.width(), rectangle.height()};
    }

    std::array<mtgram::motion::Spring, 4> channels_;
};
