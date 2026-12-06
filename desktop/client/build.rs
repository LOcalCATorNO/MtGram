fn main() {
    #[cfg(feature = "qt")]
    cxx_qt_build::CxxQtBuilder::new_qml_module(cxx_qt_build::QmlModule::new("MtGram.Backend"))
        .qt_module("Qml")
        .files(["src/bridge.rs"])
        .build();
}
