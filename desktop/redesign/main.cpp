#include <QAbstractNativeEventFilter>
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlError>
#include <QQuickWindow>
#include <QtCore/qt_windows.h>
#include <dwmapi.h>
#include <windowsx.h>

int captureReview(QGuiApplication&, QQuickWindow&, const QString&);

namespace {

class Caption final : public QAbstractNativeEventFilter
{
public:
    explicit Caption(QQuickWindow& window)
        : window_(window), handle_(reinterpret_cast<HWND>(window.winId()))
    {
    }

    void attach()
    {
        const auto style = GetWindowLongPtrW(handle_, GWL_STYLE);
        SetWindowLongPtrW(handle_, GWL_STYLE,
            style | WS_THICKFRAME | WS_MAXIMIZEBOX | WS_MINIMIZEBOX | WS_SYSMENU);
        SetWindowPos(handle_, nullptr, 0, 0, 0, 0,
            SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
        const DWM_WINDOW_CORNER_PREFERENCE corners = DWMWCP_ROUND;
        DwmSetWindowAttribute(handle_, DWMWA_WINDOW_CORNER_PREFERENCE, &corners, sizeof(corners));
    }

    bool nativeEventFilter(const QByteArray&, void* raw, qintptr* result) override
    {
        const auto& message = *static_cast<const MSG*>(raw);
        if (message.hwnd != handle_)
            return false;

        switch (message.message) {
        case WM_NCCALCSIZE:
            if (message.wParam) {
                if (IsZoomed(handle_)) {
                    MONITORINFO info{sizeof(MONITORINFO)};
                    if (GetMonitorInfoW(MonitorFromWindow(handle_, MONITOR_DEFAULTTONEAREST), &info))
                        reinterpret_cast<NCCALCSIZE_PARAMS*>(message.lParam)->rgrc[0] = info.rcWork;
                }
                *result = 0;
                return true;
            }
            break;
        case WM_NCHITTEST:
            *result = hit(message.lParam);
            return true;
        case WM_NCMOUSEMOVE:
            window_.setProperty("nativeMaxHover", message.wParam == HTMAXBUTTON);
            if (message.wParam == HTMAXBUTTON) {
                TRACKMOUSEEVENT track{sizeof(TRACKMOUSEEVENT), TME_LEAVE | TME_NONCLIENT, handle_, 0};
                TrackMouseEvent(&track);
            }
            break;
        case WM_NCMOUSELEAVE:
            window_.setProperty("nativeMaxHover", false);
            break;
        }
        return false;
    }

private:
    qintptr hit(LPARAM coordinates) const
    {
        POINT point{GET_X_LPARAM(coordinates), GET_Y_LPARAM(coordinates)};
        ScreenToClient(handle_, &point);
        RECT client{};
        GetClientRect(handle_, &client);
        const auto dpi = GetDpiForWindow(handle_);
        const int edge = MulDiv(6, dpi, 96);
        if (!IsZoomed(handle_)) {
            const bool left = point.x < edge;
            const bool right = point.x >= client.right - edge;
            const bool top = point.y < edge;
            const bool bottom = point.y >= client.bottom - edge;
            if (top) return left ? HTTOPLEFT : right ? HTTOPRIGHT : HTTOP;
            if (bottom) return left ? HTBOTTOMLEFT : right ? HTBOTTOMRIGHT : HTBOTTOM;
            if (left) return HTLEFT;
            if (right) return HTRIGHT;
        }

        const int title = MulDiv(window_.property("chromeHeight").toInt(), dpi, 96);
        const int button = MulDiv(window_.property("captionButtonWidth").toInt(), dpi, 96);
        if (point.y < title) {
            if (point.x >= client.right - 2 * button && point.x < client.right - button)
                return HTMAXBUTTON;
            if (point.x > MulDiv(138, dpi, 96) && point.x < client.right - 3 * button)
                return HTCAPTION;
        }
        return HTCLIENT;
    }

    QQuickWindow& window_;
    HWND handle_;
};

}

int main(int argc, char** argv)
{
    QGuiApplication app(argc, argv);
    app.setApplicationName("MtGram Design Review");
    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addOption({"concept", "Direction index from 0 to 2.", "index", "0"});
    parser.addOption({"auth", "Open the authorization design."});
    parser.addOption({"capture", "Capture a review run.", "directory"});
    parser.process(app);
    bool valid = false;
    const int direction = parser.value("concept").toInt(&valid);
    if (!valid || direction < 0 || direction > 2)
        return 2;

    bool warned = false;
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::warnings, &app,
        [&warned](const QList<QQmlError>&) { warned = true; });
    engine.setInitialProperties({{"concept", direction}, {"showAuth", parser.isSet("auth")}});
    engine.loadFromModule("MtGram.DesignReview", "Main");
    if (engine.rootObjects().isEmpty())
        return 3;
    auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().constFirst());
    if (!window)
        return 3;

    Caption caption(*window);
    app.installNativeEventFilter(&caption);
    caption.attach();
    if (parser.isSet("capture")) {
        const int status = captureReview(app, *window, parser.value("capture"));
        app.removeNativeEventFilter(&caption);
        return warned && status == 0 ? 4 : status;
    }
    const int status = app.exec();
    app.removeNativeEventFilter(&caption);
    return status;
}
