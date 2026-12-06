use crate::{chats::Chats, tdlib::Tdlib};
use qrcode::{Color, QrCode};
use rusqlite::{Connection, params};
use serde_json::{Value, json};
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};
use tokio::sync::mpsc::{Receiver, error::TryRecvError};

pub enum Command {
    Auth(String, String),
    Chat(i64),
    Send(i64, String),
    View(i64, Vec<String>),
    Preferences(i32, bool),
}

pub struct Snapshot {
    pub stage: &'static str,
    pub busy: bool,
    pub error: String,
    pub qr: String,
    pub title: String,
    pub selected: String,
    pub loading: bool,
    pub chats: String,
    pub messages: String,
    pub countries: String,
    pub preferences: Option<(i32, bool)>,
}

struct Session {
    stage: &'static str,
    sequence: u64,
    pending: Option<u64>,
    error: String,
    qr: String,
    chats: Chats,
    countries: Value,
}

impl Session {
    fn new() -> Self {
        Self { stage: "starting", sequence: 0, pending: None,
            error: String::new(), qr: String::new(), chats: Chats::default(), countries: json!([]) }
    }

    fn snapshot(&self) -> Snapshot {
        Snapshot {
            stage: self.stage,
            busy: self.pending.is_some(),
            error: self.error.clone(),
            qr: self.qr.clone(),
            title: self.chats.title().into(),
            selected: self.chats.selected.to_string(),
            loading: self.chats.loading,
            chats: self.chats.rows().to_string(),
            messages: self.chats.messages().to_string(),
            countries: self.countries.to_string(),
            preferences: None,
        }
    }

    fn auth_request(&mut self, td: &Tdlib, mut request: Value) {
        self.sequence += 1;
        self.pending = Some(self.sequence);
        request["@extra"] = json!({"auth": self.sequence});
        td.send(request);
    }

    fn command(&mut self, td: &Tdlib, command: Command) -> bool {
        match command {
            Command::Auth(action, input) if self.pending.is_none() => {
                match credentials_request(self.stage, &action, &input) {
                    Some(request) => {
                        self.error.clear();
                        self.auth_request(td, request);
                    }
                    None => self.error = "Проверьте введённые данные.".into(),
                }
                true
            }
            Command::Chat(id) if self.stage == "ready" => {
                let previous = self.chats.selected;
                if id == previous {
                    return false;
                }
                if let Some(request) = self.chats.select(id) {
                    self.error.clear();
                    if previous != 0 {
                        td.send(json!({"@type": "closeChat", "chat_id": previous}));
                    }
                    td.send(json!({"@type": "openChat", "chat_id": id}));
                    td.send(request);
                    return true;
                }
                false
            }
            Command::Send(id, text) if self.stage == "ready" && self.chats.selected == id
                && id != 0 && !text.trim().is_empty() && text.encode_utf16().count() <= 4096 => {
                td.send(json!({
                    "@type": "sendMessage", "chat_id": id, "@extra": {"send": id},
                    "input_message_content": {
                        "@type": "inputMessageText", "clear_draft": true,
                        "text": {"@type": "formattedText", "text": text, "entities": []}
                    }
                }));
                false
            }
            Command::View(id, ids) if self.stage == "ready" => {
                if let Some(request) = self.chats.mark_visible(id, ids) {
                    td.send(request);
                }
                false
            }
            _ => false,
        }
    }

    fn event(&mut self, td: &Tdlib, config: &Config, event: &Value) -> bool {
        let kind = event["@type"].as_str().unwrap_or_default();
        let auth = event["@extra"]["auth"].as_u64();
        if kind == "updateAuthorizationState" {
            return self.authorization(td, config, &event["authorization_state"]);
        }
        if kind.starts_with("authorizationState") {
            return self.authorization(td, config, event);
        }
        if kind == "countries" {
            if let Some(rows) = event["countries"].as_array() {
                self.countries = Value::Array(rows.iter().filter(|row| row["is_hidden"] != true)
                    .filter_map(|row| Some(json!({
                        "name": row["name"].as_str()?, "code": row["calling_codes"][0].as_str()?
                    }))).collect());
            }
            return true;
        }
        if kind == "error" {
            if auth.is_some() && self.pending == auth {
                self.pending = None;
                self.error = error_label(event);
                if self.stage == "starting" {
                    self.stage = "failed";
                }
                return true;
            }
            if event["@extra"]["history"].as_u64() == Some(self.chats.history_generation) {
                self.chats.loading = false;
                self.error = error_label(event);
                return true;
            }
            if event["@extra"]["send"].as_i64() == Some(self.chats.selected) {
                self.error = error_label(event);
                return true;
            }
        }
        if event["@extra"] == "load-main" && self.stage == "sync" {
            self.stage = "ready";
            if kind == "error" && event["code"] != 404 {
                self.error = error_label(event);
            }
            return true;
        }
        if auth.is_some() && self.pending == auth && kind == "ok" {
            self.pending = None;
            return true;
        }
        self.chats.update(event)
    }

    fn authorization(&mut self, td: &Tdlib, config: &Config, event: &Value) -> bool {
        let next = match event["@type"].as_str().unwrap_or_default() {
            "authorizationStateWaitTdlibParameters" => {
                if self.sequence == 0 {
                    self.auth_request(td, config.parameters());
                    return true;
                }
                return false;
            }
            "authorizationStateWaitPhoneNumber" => {
                if self.countries.as_array().is_some_and(Vec::is_empty) {
                    td.send(json!({"@type": "getCountries"}));
                }
                "phone"
            }
            "authorizationStateWaitOtherDeviceConfirmation" => "qr",
            "authorizationStateWaitCode" => "code",
            "authorizationStateWaitEmailAddress" => "email",
            "authorizationStateWaitEmailCode" => "email-code",
            "authorizationStateWaitPassword" => "password",
            "authorizationStateReady" if self.stage == "sync" || self.stage == "ready" => return false,
            "authorizationStateReady" => {
                td.send(json!({"@type": "loadChats", "chat_list": {"@type": "chatListMain"},
                    "limit": 50, "@extra": "load-main"}));
                "sync"
            }
            "authorizationStateClosed" => "closed",
            "authorizationStateLoggingOut" | "authorizationStateClosing" => "closing",
            "authorizationStateWaitRegistration" => "registration-required",
            _ => "unsupported",
        };
        self.pending = None;
        self.error.clear();
        self.qr.clear();
        self.stage = next;
        if next == "qr" {
            self.qr = event["link"].as_str().and_then(qr_modules).unwrap_or_default();
            if self.qr.is_empty() {
                self.error = "Не удалось создать QR-код.".into();
            }
        }
        true
    }
}

fn credentials_request(stage: &str, action: &str, input: &str) -> Option<Value> {
    let value = input.trim();
    match (stage, action) {
        ("phone", "phone") if value.strip_prefix('+').is_some_and(|s|
            (5..=15).contains(&s.len()) && s.bytes().all(|c| c.is_ascii_digit())) =>
            Some(json!({"@type": "setAuthenticationPhoneNumber", "phone_number": value})),
        ("phone", "qr") =>
            Some(json!({"@type": "requestQrCodeAuthentication", "other_user_ids": []})),
        ("code", "code") if (1..=16).contains(&value.len()) =>
            Some(json!({"@type": "checkAuthenticationCode", "code": value})),
        ("email", "email") if value.contains('@') && value.len() <= 254 =>
            Some(json!({"@type": "setAuthenticationEmailAddress", "email_address": value})),
        ("email-code", "email-code") if (1..=16).contains(&value.len()) =>
            Some(json!({"@type": "checkAuthenticationEmailCode",
                "code": {"@type": "emailAddressAuthenticationCode", "code": value}})),
        ("password", "password") if !input.is_empty() && input.len() <= 4096 =>
            Some(json!({"@type": "checkAuthenticationPassword", "password": input})),
        _ => None,
    }
}

fn qr_modules(link: &str) -> Option<String> {
    if !link.starts_with("tg://login?") || link.len() > 2048 {
        return None;
    }
    let code = QrCode::new(link.as_bytes()).ok()?;
    let width = code.width();
    Some((0..width).map(|y| (0..width).map(|x| {
        if code[(x, y)] == Color::Dark { '1' } else { '0' }
    }).collect::<String>()).collect::<Vec<_>>().join("\n"))
}

fn error_label(event: &Value) -> String {
    match event["message"].as_str().unwrap_or_default() {
        "PHONE_NUMBER_INVALID" => "Telegram не принял номер телефона.".into(),
        "PHONE_CODE_INVALID" => "Неверный код.".into(),
        "PHONE_CODE_EXPIRED" => "Срок действия кода истёк.".into(),
        "PASSWORD_HASH_INVALID" => "Неверный пароль.".into(),
        message if message.starts_with("FLOOD_WAIT") => "Слишком много попыток. Попробуйте позже.".into(),
        _ => format!("Telegram не выполнил запрос ({}).", event["code"]),
    }
}

struct Config {
    id: i32,
    hash: String,
    test_dc: bool,
    root: PathBuf,
    dll: PathBuf,
}

impl Config {
    fn load(root: &Path) -> Result<Self, &'static str> {
        let id = std::env::var("MTGRAM_API_ID").ok().and_then(|id| id.parse().ok())
            .filter(|id: &i32| *id > 0).ok_or("Укажите MTGRAM_API_ID перед запуском.")?;
        let hash = std::env::var("MTGRAM_API_HASH").ok()
            .filter(|hash| hash.len() == 32 && hash.bytes().all(|c| c.is_ascii_hexdigit()))
            .ok_or("Укажите MTGRAM_API_HASH перед запуском.")?;
        let test_dc = std::env::var("MTGRAM_TEST_DC").as_deref() == Ok("1");
        let root = root.join(if test_dc { "test-dc" } else { "telegram" });
        std::fs::create_dir_all(&root).map_err(|_| "Не удалось создать каталог сессии.")?;
        let dll = match std::env::var_os("MTGRAM_TDLIB_DLL") {
            Some(path) => PathBuf::from(path),
            None => std::env::current_exe().map_err(|_| "Не найден путь к программе.")?
                .with_file_name("tdjson.dll"),
        };
        Ok(Self { id, hash, test_dc, root, dll })
    }

    fn parameters(&self) -> Value {
        json!({
            "@type": "setTdlibParameters", "use_test_dc": self.test_dc,
            "database_directory": self.root.join("db").to_string_lossy(),
            "files_directory": self.root.join("files").to_string_lossy(),
            "use_file_database": true, "use_chat_info_database": true,
            "use_message_database": false, "use_secret_chats": false,
            "api_id": self.id, "api_hash": self.hash, "system_language_code": "ru",
            "device_model": "Desktop", "system_version": "Windows",
            "application_version": env!("CARGO_PKG_VERSION")
        })
    }
}

pub fn run(mut receiver: Receiver<Command>, mut publish: impl FnMut(Snapshot)) {
    let mut session = Session::new();
    let root = std::env::var_os("LOCALAPPDATA").map(PathBuf::from)
        .map(|path| path.join("MtGram"));
    let preferences = root.as_ref().and_then(|root| {
        std::fs::create_dir_all(root).ok()?;
        let db = Connection::open(root.join("settings.sqlite")).ok()?;
        db.execute_batch("CREATE TABLE IF NOT EXISTS appearance (
            id INTEGER PRIMARY KEY CHECK(id=1), direction INTEGER NOT NULL,
            reduced_motion INTEGER NOT NULL)").ok()?;
        Some(db)
    });
    let mut initial = session.snapshot();
    initial.preferences = preferences.as_ref().and_then(|db|
        db.query_row("SELECT direction, reduced_motion FROM appearance WHERE id=1", [],
            |row| Ok((row.get::<_, i32>(0)?.clamp(0, 2), row.get(1)?))).ok());
    publish(initial);

    let config = root.as_deref().ok_or("Windows не предоставила каталог локальных данных.")
        .and_then(Config::load);
    let loaded = config.and_then(|config| Tdlib::open(&config.dll).map(|td| (config, td)));
    let (config, td) = match loaded {
        Ok(pair) => pair,
        Err(message) => {
            session.stage = "failed";
            session.error = message.into();
            publish(session.snapshot());
            while let Some(command) = receiver.blocking_recv() {
                if let Command::Preferences(direction, reduced) = command {
                    save_preferences(&preferences, direction, reduced);
                }
            }
            return;
        }
    };
    let mut close_started = None;
    while close_started.is_none_or(|started: Instant| started.elapsed() < Duration::from_secs(3)) {
        let mut dirty = false;
        for _ in 0..16 {
            match receiver.try_recv() {
                Ok(Command::Preferences(direction, reduced)) => save_preferences(&preferences, direction, reduced),
                Ok(command) => dirty |= session.command(&td, command),
                Err(TryRecvError::Disconnected) if close_started.is_none() => {
                    td.send(json!({"@type": "close"}));
                    close_started = Some(Instant::now());
                    break;
                }
                Err(_) => break,
            }
        }
        for index in 0..64 {
            match td.receive(if index == 0 && !dirty { 0.12 } else { 0.0 }) {
                Ok(Some(event)) => dirty |= session.event(&td, &config, &event),
                Ok(None) => break,
                Err(message) => {
                    session.error = message.into();
                    dirty = true;
                    break;
                }
            }
        }
        if dirty {
            publish(session.snapshot());
        }
        if session.stage == "closed" {
            return;
        }
    }
}

fn save_preferences(db: &Option<Connection>, direction: i32, reduced: bool) {
    if let Some(db) = db {
        if db.execute("INSERT INTO appearance VALUES (1, ?1, ?2)
            ON CONFLICT(id) DO UPDATE SET direction=excluded.direction, reduced_motion=excluded.reduced_motion",
            params![direction.clamp(0, 2), reduced]).is_err()
        {
            eprintln!("MtGram: preferences could not be saved.");
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn auth_requires_expected_state_and_preserves_password_whitespace() {
        assert!(credentials_request("password", "phone", "+123456789").is_none());
        assert!(credentials_request("phone", "phone", "123456789").is_none());
        assert!(credentials_request("phone", "phone", "+123456789").is_some());
        assert_eq!(credentials_request("password", "password", " test ").unwrap()["password"], " test ");
    }

    #[test]
    fn qr_encodes_only_a_telegram_login_uri() {
        assert!(qr_modules("https://example.com").is_none());
        let modules = qr_modules("tg://login?token=synthetic").unwrap();
        let width = modules.lines().count();
        assert!(width >= 21);
        assert!(modules.lines().all(|line| line.len() == width));
    }
}
