#include <QCommandLineParser>
#include <QDebug>
#include <QDir>
#include <QGuiApplication>
#include <QImage>
#include <QQmlApplicationEngine>
#include <QQmlError>
#include <QQuickItem>
#include <QQuickWindow>
#include <QScreen>
#include <QSet>
#include <QTimer>
#include <QVariant>

#include <cstdlib>

namespace {

bool hasSceneContent(const QImage& image, const QRectF& viewport, const QSize& windowSize)
{
    if (image.isNull() || windowSize.isEmpty())
        return false;

    QSet<QRgb> colors;
    const double scaleX = static_cast<double>(image.width()) / windowSize.width();
    const double scaleY = static_cast<double>(image.height()) / windowSize.height();
    const QRect sample = QRectF(viewport.x() * scaleX, viewport.y() * scaleY,
                               viewport.width() * scaleX, viewport.height() * scaleY * 0.82)
                             .toAlignedRect().adjusted(4, 4, -4, 0).intersected(image.rect());
    for (int y = sample.top(); y <= sample.bottom(); y += 3) {
        for (int x = sample.left(); x <= sample.right(); x += 3) {
            colors.insert(image.pixel(x, y));
            if (colors.size() >= 4)
                return true;
        }
    }
    return false;
}

class VisualCapture final : public QObject
{
public:
    VisualCapture(QQuickWindow& window, QQuickItem& loader, const QDir& output)
        : window_(window), loader_(loader), output_(output),
          sceneCount_(window.property("sceneCount").toInt())
    {
        connect(&window_, &QQuickWindow::frameSwapped, this, [this] { nextFrame(); },
                Qt::QueuedConnection);
        window_.update();
    }

    void markWarning() { warnings_ = true; }

private:
    void nextFrame()
    {
        if (phase_ == Phase::Done)
            return;

        if (++frames_ < 4) {
            window_.update();
            return;
        }

        frames_ = 0;
        const auto* item = loader_.property("item").value<QObject*>();
        if (warnings_ || !item) {
            qCritical("QML emitted warnings or the selected scene failed to load.");
            finish(EXIT_FAILURE);
            return;
        }
        const bool glassCapture = phase_ == Phase::Balanced
            || (phase_ == Phase::Gallery && scene_ == 0);
        if (glassCapture) {
            const QString shaderError = item->property("shaderError").toString();
            if (!item->property("gpu").toBool() || !shaderError.isEmpty()) {
                qCritical().noquote() << "The GPU glass effect could not render." << shaderError;
                finish(EXIT_FAILURE);
                return;
            }
            if (!item->property("shaderReady").toBool()) {
                window_.update();
                return;
            }
        }

        const QImage image = window_.grabWindow();
        const QString path = output_.filePath(fileName());
        if (!hasSceneContent(image, loader_.mapRectToScene(loader_.boundingRect()), window_.size())
            || !image.save(path)) {
            qCritical().noquote() << "Empty scene or failed screenshot:" << path;
            finish(EXIT_FAILURE);
            return;
        }

        switch (phase_) {
        case Phase::Gallery:
            if (scene_ == 0) {
                originalSize_ = window_.size();
                window_.setProperty("profileIndex", 1);
                phase_ = Phase::Balanced;
            } else if (++scene_ < sceneCount_) {
                window_.setProperty("currentScene", scene_);
            } else {
                finish(EXIT_SUCCESS);
                return;
            }
            break;
        case Phase::Balanced:
            window_.setProperty("profileIndex", 2);
            phase_ = Phase::Compact;
            window_.resize(720, 560);
            break;
        case Phase::Compact:
            window_.resize(originalSize_);
            window_.setProperty("profileIndex", 0);
            window_.setProperty("currentScene", ++scene_);
            phase_ = Phase::Gallery;
            break;
        case Phase::Done:
            return;
        }

        window_.update();
    }

    QString fileName() const
    {
        if (phase_ == Phase::Balanced)
            return QStringLiteral("glass-balanced.png");
        if (phase_ == Phase::Compact)
            return QStringLiteral("glass-compact-effects-off.png");
        return QStringLiteral("scene-%1.png").arg(scene_ + 1, 2, 10, QLatin1Char('0'));
    }

    void finish(int exitCode)
    {
        phase_ = Phase::Done;
        QCoreApplication::exit(exitCode);
    }

    enum class Phase { Gallery, Balanced, Compact, Done };
    QQuickWindow& window_;
    QQuickItem& loader_;
    QDir output_;
    QSize originalSize_;
    int sceneCount_;
    int frames_ = 0;
    int scene_ = 0;
    bool warnings_ = false;
    Phase phase_ = Phase::Gallery;
};

}

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("MtGram Motion Lab"));

    QCommandLineParser command;
    command.addHelpOption();
    const QCommandLineOption capture(QStringLiteral("capture"),
        QStringLiteral("Save scene screenshots and run the visual smoke check."),
        QStringLiteral("directory"));
    command.addOption(capture);
    command.process(app);

    QQmlApplicationEngine engine;
    bool startupWarnings = false;
    const auto warningConnection = QObject::connect(&engine, &QQmlApplicationEngine::warnings,
        &app, [&startupWarnings](const QList<QQmlError>&) { startupWarnings = true; });
    engine.loadFromModule(QStringLiteral("MtGram.MotionLab"), QStringLiteral("Main"));
    QObject::disconnect(warningConnection);
    if (engine.rootObjects().isEmpty())
        return EXIT_FAILURE;

    auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().constFirst());
    if (!window)
        return EXIT_FAILURE;

    auto updateScreen = [window, refreshChanged = QMetaObject::Connection{}](QScreen* screen) mutable {
        QObject::disconnect(refreshChanged);
        window->setProperty("displayHz", screen ? screen->refreshRate() : 0.0);
        if (screen) {
            refreshChanged = QObject::connect(screen, &QScreen::refreshRateChanged, window,
                [window](qreal hz) { window->setProperty("displayHz", hz); });
        }
    };
    updateScreen(window->screen());
    QObject::connect(window, &QQuickWindow::screenChanged, window, updateScreen);

    if (!command.isSet(capture))
        return app.exec();

    const QDir output(command.value(capture));
    auto* loader = window->findChild<QQuickItem*>(QStringLiteral("sceneLoader"));
    if (startupWarnings || !loader || !QDir().mkpath(output.absolutePath()))
        return EXIT_FAILURE;

    VisualCapture screenshots(*window, *loader, output);
    QObject::connect(&engine, &QQmlApplicationEngine::warnings, &screenshots,
        [&screenshots](const QList<QQmlError>&) { screenshots.markWarning(); });
    QTimer::singleShot(45000, &app, [] {
        qCritical("Timed out waiting for the Motion Lab render loop.");
        QCoreApplication::exit(EXIT_FAILURE);
    });
    return app.exec();
}
