qt_add_executable(mtgram_motion_lab WIN32
    main.cpp
)

qt_add_qml_module(mtgram_motion_lab
    URI MtGram.MotionLab
    QML_FILES
        Main.qml
        LabButton.qml
        GlassDemo.qml
        SpringDemo.qml
        VectorDemo.qml
        TypeDemo.qml
        LayoutDemo.qml
        SpaceDemo.qml
        ScrollDemo.qml
        MenuDemo.qml
        PointerDemo.qml
    SOURCES SpringValue.h SpringRect.h FrameStats.h
    RESOURCES
        icons/LICENSE
        icons/aperture.svg
        icons/arrow-up-right.svg
        icons/crosshair.svg
        icons/infinity.svg
        icons/layers.svg
        icons/menu.svg
        icons/mouse-pointer-2.svg
        icons/move.svg
        icons/rotate-ccw.svg
        icons/scan-line.svg
        icons/sliders-horizontal.svg
        icons/type.svg
)

target_include_directories(mtgram_motion_lab PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")

qt_add_shaders(mtgram_motion_lab "mtgram_motion_shaders"
    PREFIX "/motion"
    FILES shaders/glass.frag
)

target_link_libraries(mtgram_motion_lab PRIVATE
    mtgram_motion Qt6::Quick Qt6::Qml Qt6::Svg
)

if(BUILD_TESTING)
    add_test(NAME motionlab.capture
        COMMAND mtgram_motion_lab --capture "${CMAKE_CURRENT_BINARY_DIR}/captures")
    set_tests_properties(motionlab.capture PROPERTIES TIMEOUT 60)
endif()
