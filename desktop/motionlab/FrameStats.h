#pragma once

#include <QElapsedTimer>
#include <QMetaObject>
#include <QObject>
#include <QPointer>
#include <QQuickWindow>
#include <QtQml/qqmlregistration.h>
#include <algorithm>

class FrameStats : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QQuickWindow* window READ window WRITE setWindow NOTIFY configurationChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY configurationChanged)
    Q_PROPERTY(double fps READ fps NOTIFY sampleChanged)
    Q_PROPERTY(double longestMs READ longestMs NOTIFY sampleChanged)

public:
    explicit FrameStats(QObject* parent = nullptr) : QObject(parent) {}
    QQuickWindow* window() const { return window_.data(); }
    bool enabled() const { return enabled_; }
    double fps() const { return fps_; }
    double longestMs() const { return longestMs_; }

    void setWindow(QQuickWindow* window)
    {
        if (window_ == window)
            return;
        window_ = window;
        configure();
    }

    void setEnabled(bool enabled)
    {
        if (enabled_ == enabled)
            return;
        enabled_ = enabled;
        configure();
    }

signals:
    void configurationChanged();
    void sampleChanged();

private:
    void configure()
    {
        QObject::disconnect(swapped_);
        clock_.invalidate();
        frames_ = 0;
        previousNs_ = 0;
        longestNs_ = 0;
        fps_ = 0;
        longestMs_ = 0;
        emit configurationChanged();
        emit sampleChanged();
        if (window_ && enabled_) {
            swapped_ = connect(window_.data(), &QQuickWindow::frameSwapped, this, &FrameStats::frame,
                               Qt::QueuedConnection);
            window_->update();
        }
    }

    void frame()
    {
        if (!window_ || !enabled_)
            return;

        if (!clock_.isValid()) {
            clock_.start();
        } else {
            const qint64 now = clock_.nsecsElapsed();
            longestNs_ = std::max(longestNs_, now - previousNs_);
            previousNs_ = now;
            ++frames_;
            if (now >= 750'000'000) {
                fps_ = frames_ * 1e9 / static_cast<double>(now);
                longestMs_ = longestNs_ / 1e6;
                emit sampleChanged();
                clock_.restart();
                previousNs_ = 0;
                longestNs_ = 0;
                frames_ = 0;
            }
        }
        window_->update();
    }

    QPointer<QQuickWindow> window_;
    bool enabled_ = false;
    QMetaObject::Connection swapped_;
    QElapsedTimer clock_;
    qint64 previousNs_ = 0;
    qint64 longestNs_ = 0;
    int frames_ = 0;
    double fps_ = 0;
    double longestMs_ = 0;
};
