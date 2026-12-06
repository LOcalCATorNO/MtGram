use libloading::os::windows::{
    Library, LOAD_LIBRARY_SEARCH_DEFAULT_DIRS, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR,
};
use serde_json::{Value, json};
use std::ffi::{CStr, CString, c_char, c_double, c_int};
use std::path::Path;

type CreateClient = unsafe extern "C" fn() -> c_int;
type SendRequest = unsafe extern "C" fn(c_int, *const c_char);
type Receive = unsafe extern "C" fn(c_double) -> *const c_char;
type Execute = unsafe extern "C" fn(*const c_char) -> *const c_char;

pub struct Tdlib {
    client: c_int,
    send_request: SendRequest,
    receive_update: Receive,
    _library: Library,
}

impl Tdlib {
    pub fn open(path: &Path) -> Result<Self, &'static str> {
        if !path.is_absolute() || !path.is_file() {
            return Err("Не найден tdjson.dll. Укажите абсолютный путь в MTGRAM_TDLIB_DLL.");
        }

        // The application loads the installed TDLib binary from an explicit path.
        unsafe {
            let library = Library::load_with_flags(path,
                LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS)
                .map_err(|_| "Не удалось загрузить TDLib или одну из её зависимостей.")?;
            let missing = |_| "В tdjson.dll отсутствует современный JSON API.";
            let create = *library.get::<CreateClient>(b"td_create_client_id\0").map_err(missing)?;
            let send_request = *library.get::<SendRequest>(b"td_send\0").map_err(missing)?;
            let receive_update = *library.get::<Receive>(b"td_receive\0").map_err(missing)?;
            let execute = *library.get::<Execute>(b"td_execute\0").map_err(missing)?;
            let logging = c"{\"@type\":\"setLogVerbosityLevel\",\"new_verbosity_level\":0}";
            execute(logging.as_ptr());
            let client = create();
            if client <= 0 {
                return Err("TDLib не создала сессию.");
            }
            let td = Self { client, send_request, receive_update, _library: library };
            td.send(json!({"@type": "getAuthorizationState"}));
            Ok(td)
        }
    }

    pub fn send(&self, request: Value) {
        let request = CString::new(request.to_string()).expect("JSON escapes NUL bytes");
        // TDLib copies the request before returning.
        unsafe { (self.send_request)(self.client, request.as_ptr()) };
    }

    pub fn receive(&self, wait: f64) -> Result<Option<Value>, &'static str> {
        // This worker is the sole td_receive caller. Decode before the next call.
        let ptr = unsafe { (self.receive_update)(wait) };
        if ptr.is_null() {
            return Ok(None);
        }
        let bytes = unsafe { CStr::from_ptr(ptr) }.to_bytes();
        let event: Value = serde_json::from_slice(bytes)
            .map_err(|_| "TDLib вернула повреждённое обновление.")?;
        if event["@client_id"].as_i64() != Some(i64::from(self.client)) {
            return Ok(None);
        }
        Ok(Some(event))
    }
}
