#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>
#include "Spring.h"

class SpringValue : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(double value READ value NOTIFY changed)
    Q_PROPERTY(bool active READ active NOTIFY changed)

public:
    explicit SpringValue(QObject* parent = nullptr) : QObject(parent) {}
    double value() const { return spring_.position(); }
    bool active() const { return spring_.active(); }

    Q_INVOKABLE void jump(double value) { spring_.reset(value); emit changed(); }
    Q_INVOKABLE void retarget(double value) { spring_.retarget(value); emit changed(); }
    Q_INVOKABLE void advance(double seconds) { spring_.advance(seconds); emit changed(); }

signals:
    void changed();

private:
    mtgram::motion::Spring spring_;
};
