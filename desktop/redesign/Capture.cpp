#include <QDebug>
#include <QDir>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QImage>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSaveFile>
#include <QTest>
#include <QTextStream>
#include <QTimer>

namespace {

class Recorder final
{
public:
    Recorder(QGuiApplication& app, QQuickWindow& window, const QString& path)
        : app_(app), window_(window), output_(path)
    {
        output_.mkpath("frames");
        connect();
    }

private:
    void connect()
    {
        timer_.setInterval(66);
        timer_.setTimerType(Qt::PreciseTimer);
        QObject::connect(&timer_, &QTimer::timeout, &window_, [this] { tick(); });
        QObject::connect(&window_, &QQuickWindow::frameSwapped, &timer_, [this] {
            if (sampling_)
                swaps_.append(samplingClock_.nsecsElapsed());
        }, Qt::QueuedConnection);
        QTimer::singleShot(45000, &timer_, [this] { fail("capture timed out"); });
        timer_.start();
    }

    bool click(const char* name)
    {
        QList<QQuickItem*> candidates{window_.contentItem()};
        const auto wanted = QString::fromLatin1(name);
        while (!candidates.empty()) {
            auto* item = candidates.takeLast();
            if (!item->isVisible() || !item->isEnabled())
                continue;
            if (item->objectName() == wanted && item->width() > 0) {
                const auto point = item->mapToScene(QPointF(item->width() / 2, item->height() / 2)).toPoint();
                QTest::mouseClick(&window_, Qt::LeftButton, Qt::NoModifier, point);
                return true;
            }
            candidates.append(item->childItems());
        }
        fail(QStringLiteral("control unavailable: ") + QString::fromLatin1(name));
        return false;
    }

    bool field(const char* name, const QString& value)
    {
        auto* item = window_.findChild<QQuickItem*>(QString::fromLatin1(name));
        if (item && item->isVisible() && item->setProperty("text", value))
            return true;
        fail(QStringLiteral("input unavailable: ") + QString::fromLatin1(name));
        return false;
    }

    bool expect(const char* property, const QVariant& value)
    {
        if (window_.property(property) == value)
            return true;
        fail(QStringLiteral("unexpected state: ") + QString::fromLatin1(property));
        return false;
    }

    void fail(const QString& reason)
    {
        qCritical().noquote() << reason << "at frame" << frame_;
        timer_.stop();
        app_.exit(1);
    }

    bool action(QString& screenshot)
    {
        switch (frame_) {
        case 2: screenshot = "workspace.png"; break;
        case 5: return click("chat-horizon");
        case 7: return click("chat-nikita");
        case 9: return click("chat-horizon");
        case 13: return expect("currentChat", QStringLiteral("Редакция «Горизонт»"));
        case 15: return click("chat-mira");
        case 22: return click("searchButton");
        case 28: return field("chatSearch", QStringLiteral("Рейн"));
        case 34: QTest::keyClick(&window_, Qt::Key_Escape); break;
        case 43: return click("openProfile");
        case 54:
            screenshot = "profile.png";
            return expect("profileVisible", true);
        case 55: return click("closeProfile");
        case 65: return click("threadMenu");
        case 71: screenshot = "context.png"; break;
        case 72: return click("popup-settings");
        case 82: return expect("settingsVisible", true);
        case 84: screenshot = "settings.png"; break;
        case 87: QTest::keyClick(&window_, Qt::Key_Escape); break;
        case 93: return click("messageMedia");
        case 104:
            screenshot = "media.png";
            return expect("viewerVisible", true);
        case 107: return click("closeViewer");
        case 118: return field("composerField", QStringLiteral("До встречи в субботу!"));
        case 122: return click("sendButton");
        case 133: return expect("sentCount", 1);
        case 137: return click("mainMenu");
        case 147:
            screenshot = "menu.png";
            return expect("menuVisible", true);
        case 150: return click("mainMenu");
        case 156: window_.setProperty("showAuth", true); break;
        case 161: screenshot = "authorization.png"; break;
        case 165: return click("authQr");
        case 171: screenshot = "qr.png"; break;
        case 173: QTest::keyClick(&window_, Qt::Key_Escape); break;
        case 177: return click("authAdvance");
        case 183: return click("countryButton");
        case 189: screenshot = "country.png"; break;
        case 191: return click("country-+375");
        case 194: return field("authField", QStringLiteral("2025550142")) && click("authAdvance");
        case 198: return expect("authState", QStringLiteral("code"));
        case 201: return field("authField", QStringLiteral("12345")) && click("authAdvance");
        case 209:
            screenshot = "password.png";
            return expect("authState", QStringLiteral("password"));
        case 211: return field("authField", QStringLiteral("review-only")) && click("authAdvance");
        case 216: return click("authAdvance");
        default: break;
        }
        return true;
    }

    void tick()
    {
        if (!window_.isExposed())
            return;

        if (frame_ > 220) {
            if (frame_ == 221) {
                window_.resize(840, 630);
                frame_++;
                return;
            }
            if (frame_++ < 228)
                return;
            if (!window_.grabWindow().save(output_.filePath("compact.png"))) {
                fail("compact frame could not be saved");
                return;
            }
            sampling_ = true;
            samplingClock_.start();
            timer_.stop();
            if (!click("chat-routes"))
                return;
            QTimer::singleShot(650, &timer_, [this] { finish(); });
            return;
        }

        QString screenshot;
        if (!action(screenshot))
            return;

        const QImage image = window_.grabWindow();
        const auto name = QStringLiteral("frames/%1.jpg").arg(frame_, 4, 10, QLatin1Char('0'));
        if (image.isNull() || !image.save(output_.filePath(name), "JPEG", 80)
            || (!screenshot.isEmpty() && !image.save(output_.filePath(screenshot)))) {
            fail("frame could not be saved");
            return;
        }
        frame_++;
    }

    void finish()
    {
        QSaveFile report(output_.filePath("frame-intervals.csv"));
        if (!report.open(QIODevice::WriteOnly | QIODevice::Text)) {
            fail("timing report could not be opened");
            return;
        }
        QTextStream stream(&report);
        stream << "swap_interval_ms\n";
        for (qsizetype i = 1; i < swaps_.size(); ++i)
            stream << (swaps_[i] - swaps_[i - 1]) / 1e6 << '\n';
        stream.flush();
        app_.exit(report.commit() ? 0 : 1);
    }

    QGuiApplication& app_;
    QQuickWindow& window_;
    QDir output_;
    QTimer timer_;
    QElapsedTimer samplingClock_;
    QList<qint64> swaps_;
    bool sampling_ = false;
    int frame_ = 0;
};

}

int captureReview(QGuiApplication& app, QQuickWindow& window, const QString& output)
{
    Recorder recorder(app, window, output);
    return app.exec();
}
