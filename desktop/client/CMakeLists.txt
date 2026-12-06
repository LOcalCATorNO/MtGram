if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")
endif()

find_package(Qt6 6.12 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 QmlImportScanner)
find_package(CxxQt 0.10 QUIET)
if(NOT CxxQt_FOUND)
    include(FetchContent)
    FetchContent_Declare(CxxQt
        GIT_REPOSITORY https://github.com/kdab/cxx-qt-cmake.git
        GIT_TAG 0.10.0
        GIT_SHALLOW TRUE
    )
    FetchContent_MakeAvailable(CxxQt)
endif()

cxx_qt_import_crate(
    MANIFEST_PATH "${CMAKE_CURRENT_SOURCE_DIR}/Cargo.toml"
    CRATES mtgram_backend
    FEATURES qt
    LOCKED
    QT_MODULES Qt::Core Qt::Qml
    QMAKE "$<TARGET_FILE:Qt6::qmake>"
)
cxx_qt_import_qml_module(MtGram_Backend
    URI "MtGram.Backend"
    SOURCE_CRATE mtgram_backend
)

qt_add_executable(mtgram WIN32 main.cpp)
qt_add_qml_module(mtgram
    URI MtGram.Client
    QML_FILES
        Main.qml
        Appearance.qml
        Action.qml
        AuthPanel.qml
        Courier.qml
        ChatView.qml
    SOURCES ../motionlab/SpringValue.h
    IMPORT_PATH "${CMAKE_CURRENT_BINARY_DIR}/cxxqt/qml_modules"
    DEPENDENCIES MtGram.Backend
)
target_include_directories(mtgram PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/../motionlab")
target_link_libraries(mtgram PRIVATE Qt6::Quick Qt6::QuickControls2 mtgram_motion MtGram_Backend)

if(BUILD_TESTING)
    find_program(MTGRAM_CARGO cargo REQUIRED)
    add_test(NAME client.rust COMMAND "${CMAKE_COMMAND}" -E env
        "CARGO_TARGET_DIR=${CMAKE_CURRENT_BINARY_DIR}/cargo-tests"
        "${MTGRAM_CARGO}" test --locked --no-default-features --manifest-path "${CMAKE_CURRENT_SOURCE_DIR}/Cargo.toml" --lib
    )
    set_tests_properties(client.rust PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" TIMEOUT 900)
    add_test(NAME client.startup COMMAND mtgram --check-startup)
    set_tests_properties(client.startup PROPERTIES
        TIMEOUT 20
        ENVIRONMENT "LOCALAPPDATA=${CMAKE_CURRENT_BINARY_DIR}/startup-data;QT_ASSUME_STDERR_HAS_CONSOLE=1"
        ENVIRONMENT_MODIFICATION "MTGRAM_API_ID=unset:;MTGRAM_API_HASH=unset:"
    )
endif()
