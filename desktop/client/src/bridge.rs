use crate::session::{self, Command, Snapshot};
use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;
use std::pin::Pin;
use std::sync::{OnceLock, mpsc};
use std::time::Duration;
use tokio::{runtime::Runtime, sync::mpsc as commands};

#[cxx_qt::bridge]
mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, stage)]
        #[qproperty(bool, busy)]
        #[qproperty(QString, error)]
        #[qproperty(QString, qr)]
        #[qproperty(QString, title)]
        #[qproperty(QString, selected)]
        #[qproperty(bool, loading)]
        #[qproperty(QString, chats)]
        #[qproperty(QString, messages)]
        #[qproperty(QString, countries)]
        #[qproperty(i32, direction)]
        #[qproperty(bool, reduced)]
        type Telegram = super::TelegramRust;

        #[qinvokable]
        fn start(self: Pin<&mut Telegram>);
        #[qinvokable]
        fn authenticate(self: Pin<&mut Telegram>, action: &QString, value: &QString);
        #[qinvokable]
        #[cxx_name = "openChat"]
        fn open_chat(self: Pin<&mut Telegram>, id: &QString);
        #[qinvokable]
        #[cxx_name = "sendText"]
        fn send_text(self: Pin<&mut Telegram>, id: &QString, text: &QString) -> bool;
        #[qinvokable]
        #[cxx_name = "markVisible"]
        fn mark_visible(self: Pin<&mut Telegram>, id: &QString, messages: &QString);
        #[qinvokable]
        #[cxx_name = "setAppearance"]
        fn set_appearance(self: Pin<&mut Telegram>, direction: i32, reduced: bool);
    }

    impl cxx_qt::Threading for Telegram {}
}

static RUNTIME: OnceLock<Result<Runtime, std::io::Error>> = OnceLock::new();

pub struct TelegramRust {
    stage: QString,
    busy: bool,
    error: QString,
    qr: QString,
    title: QString,
    selected: QString,
    loading: bool,
    chats: QString,
    messages: QString,
    countries: QString,
    direction: i32,
    reduced: bool,
    sender: Option<commands::Sender<Command>>,
    stopped: Option<mpsc::Receiver<()>>,
}

impl Default for TelegramRust {
    fn default() -> Self {
        Self {
            stage: QString::from("starting"), busy: false, error: QString::default(),
            qr: QString::default(), title: QString::default(), selected: QString::from("0"),
            loading: false, chats: QString::from("[]"), messages: QString::from("[]"),
            countries: QString::from("[]"),
            direction: 0, reduced: false, sender: None, stopped: None,
        }
    }
}

impl Drop for TelegramRust {
    fn drop(&mut self) {
        self.sender.take();
        if let Some(stopped) = self.stopped.take() {
            let _ = stopped.recv_timeout(Duration::from_secs(4));
        }
    }
}

impl ffi::Telegram {
    fn start(mut self: Pin<&mut Self>) {
        if self.rust().sender.is_some() {
            return;
        }
        let Ok(runtime) = RUNTIME.get_or_init(|| tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2).build()) else {
            self.as_mut().set_stage(QString::from("failed"));
            self.set_error(QString::from("Не удалось запустить фоновый поток."));
            return;
        };
        let qt = self.qt_thread();
        let (sender, receiver) = commands::channel(32);
        let (finished, stopped) = mpsc::channel();
        self.as_mut().rust_mut().sender = Some(sender);
        self.as_mut().rust_mut().stopped = Some(stopped);
        runtime.spawn_blocking(move || {
            session::run(receiver, |snapshot| {
                let _ = qt.queue(move |object| object.apply(snapshot));
            });
            let _ = finished.send(());
        });
    }

    fn authenticate(self: Pin<&mut Self>, action: &QString, value: &QString) {
        self.enqueue(Command::Auth(action.to_string(), value.to_string()));
    }

    fn open_chat(self: Pin<&mut Self>, id: &QString) {
        if let Ok(id) = id.to_string().parse() {
            self.enqueue(Command::Chat(id));
        }
    }

    fn send_text(self: Pin<&mut Self>, id: &QString, text: &QString) -> bool {
        let Ok(id) = id.to_string().parse() else { return false; };
        let text = text.to_string();
        if id == 0 || text.trim().is_empty() || text.encode_utf16().count() > 4096 {
            return false;
        }
        self.enqueue(Command::Send(id, text))
    }

    fn mark_visible(self: Pin<&mut Self>, id: &QString, messages: &QString) {
        let Ok(id) = id.to_string().parse() else { return; };
        let messages = messages.to_string();
        if messages.len() > 4096 {
            return;
        }
        if let Ok(messages) = serde_json::from_str(&messages) {
            if let Some(sender) = &self.rust().sender {
                let _ = sender.try_send(Command::View(id, messages));
            }
        }
    }

    fn set_appearance(mut self: Pin<&mut Self>, direction: i32, reduced: bool) {
        let direction = direction.clamp(0, 2);
        self.as_mut().set_direction(direction);
        self.as_mut().set_reduced(reduced);
        self.enqueue(Command::Preferences(direction, reduced));
    }

    fn enqueue(self: Pin<&mut Self>, command: Command) -> bool {
        if self.rust().sender.as_ref().is_some_and(|sender| sender.try_send(command).is_ok()) {
            return true;
        }
        self.set_error(QString::from("Действие не принято. Попробуйте ещё раз."));
        false
    }

    fn apply(mut self: Pin<&mut Self>, snapshot: Snapshot) {
        self.as_mut().set_stage(QString::from(snapshot.stage));
        self.as_mut().set_busy(snapshot.busy);
        self.as_mut().set_error(QString::from(snapshot.error.as_str()));
        self.as_mut().set_qr(QString::from(snapshot.qr.as_str()));
        self.as_mut().set_title(QString::from(snapshot.title.as_str()));
        self.as_mut().set_selected(QString::from(snapshot.selected.as_str()));
        self.as_mut().set_loading(snapshot.loading);
        self.as_mut().set_chats(QString::from(snapshot.chats.as_str()));
        self.as_mut().set_messages(QString::from(snapshot.messages.as_str()));
        self.as_mut().set_countries(QString::from(snapshot.countries.as_str()));
        if let Some((direction, reduced)) = snapshot.preferences {
            self.as_mut().set_direction(direction);
            self.set_reduced(reduced);
        }
    }
}
