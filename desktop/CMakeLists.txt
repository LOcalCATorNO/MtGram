cmake_minimum_required(VERSION 3.24)
project(MtGramDesktop VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(CTest)
option(MTGRAM_BUILD_MOTION_LAB "Build the Qt Quick Motion Lab" ON)
set(mtgram_client_default OFF)
if("$ENV{GITHUB_ACTIONS}" STREQUAL "true")
    set(mtgram_client_default ON)
endif()
option(MTGRAM_BUILD_CLIENT "Build the Rust Telegram client" ${mtgram_client_default})

add_library(mtgram_motion STATIC motion/Spring.cpp)
target_include_directories(mtgram_motion PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/motion")

if(BUILD_TESTING)
    add_executable(spring_test tests/SpringTest.cpp)
    target_link_libraries(spring_test PRIVATE mtgram_motion)
    add_test(NAME motion.spring COMMAND spring_test)
endif()

if(MTGRAM_BUILD_MOTION_LAB OR MTGRAM_BUILD_CLIENT)
    find_package(Qt6 6.12 REQUIRED COMPONENTS Quick Qml Svg ShaderTools)
    qt_standard_project_setup(REQUIRES 6.12)
endif()

if(MTGRAM_BUILD_MOTION_LAB)
    add_subdirectory(motionlab)
endif()

if(MTGRAM_BUILD_CLIENT)
    add_subdirectory(client)
endif()
