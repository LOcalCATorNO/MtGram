cmake_minimum_required(VERSION 3.24)
project(MtGramDesignReview LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.12 REQUIRED COMPONENTS Quick Qml Svg Test ShaderTools)
qt_standard_project_setup(REQUIRES 6.12)

qt_add_executable(mtgram_design_review WIN32 main.cpp Capture.cpp ../motion/Spring.cpp)
set_target_properties(mtgram_design_review PROPERTIES QT_QMLCACHEGEN_ARGUMENTS "--only-bytecode")
if(MSVC)
    target_compile_options(mtgram_design_review PRIVATE /utf-8)
endif()
qt_add_qml_module(mtgram_design_review URI MtGram.DesignReview
    QML_FILES
        Main.qml Theme.qml Workspace.qml Inbox.qml Thread.qml Profile.qml Auth.qml
        Glyph.qml IconButton.qml Avatar.qml SpringDriver.qml SurfaceMenu.qml DemoData.js
    SOURCES ../motionlab/SpringValue.h
    RESOURCES
        assets/courier.svg assets/ridge.svg assets/portraits.svg
        assets/fonts/Onest.ttf assets/fonts/GolosText.ttf assets/fonts/Manrope.ttf
        assets/fonts/onest-OFL.txt assets/fonts/golostext-OFL.txt assets/fonts/manrope-OFL.txt
        assets/icons-NOTICE.txt
)
qt_add_shaders(mtgram_design_review "review_glass"
    PREFIX "/review"
    FILES shaders/control.frag
)
target_include_directories(mtgram_design_review PRIVATE ../motion ../motionlab)
target_link_libraries(mtgram_design_review PRIVATE Qt6::Quick Qt6::Qml Qt6::Svg Qt6::Test dwmapi)
