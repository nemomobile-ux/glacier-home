find_package(Qt6 COMPONENTS Test REQUIRED)

add_executable(ut_glacierwindowmodel ut_glacierwindowmodel.cpp
    ${CMAKE_SOURCE_DIR}/src/models/glacierwindowmodel.cpp ${CMAKE_SOURCE_DIR}/src/models/glacierwindowmodel.h)
target_include_directories(ut_glacierwindowmodel PRIVATE ${CMAKE_SOURCE_DIR}/src/models)
target_link_libraries(ut_glacierwindowmodel Qt6::Test Qt6::DBus Qt6::Quick Qt6::WaylandCompositor
    PkgConfig::LIPSTICK PkgConfig::MLITE6 PkgConfig::TIMED)

add_test(NAME glacier_window_model COMMAND ut_glacierwindowmodel)
