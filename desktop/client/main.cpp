#include <QDebug>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QTimer>
#include <QVariant>

#include <cstdlib>

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("MtGram"));
    const bool checkStartup = app.arguments().contains(QStringLiteral("--check-startup"));

    QQmlApplicationEngine engine;
    engine.loadFromModule(QStringLiteral("MtGram.Client"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty())
        return EXIT_FAILURE;

    if (checkStartup) {
        auto* window = engine.rootObjects().constFirst();
        auto* settled = new QTimer(&app);
        settled->setSingleShot(true);
        QObject::connect(window, SIGNAL(sessionStageChanged()), settled, SLOT(start()));
        QObject::connect(settled, &QTimer::timeout, &app, [&app, window] {
            if (window->property("sessionStage").toString() == QStringLiteral("failed")) {
                app.exit(window->property("sessionDiagnostic").toString().contains(
                             QStringLiteral("MTGRAM_API_ID")) ? EXIT_SUCCESS : EXIT_FAILURE);
            }
        });
        settled->start();
        QTimer::singleShot(10000, &app, [&app, window] {
            qCritical().noquote() << "Startup contract timed out. State:"
                                  << window->property("sessionStage").toString();
            app.exit(EXIT_FAILURE);
        });
    }

    return app.exec();
}
