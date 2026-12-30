find_package(Qt6 COMPONENTS Test Quick REQUIRED)

add_executable(ut_swipedetector ut_swipedetector.cpp
    ${CMAKE_SOURCE_DIR}/src/swipedetector.cpp ${CMAKE_SOURCE_DIR}/src/swipedetector.h)
target_include_directories(ut_swipedetector PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(ut_swipedetector Qt6::Test Qt6::Quick)

add_test(NAME swipe_detector COMMAND ut_swipedetector)
set_tests_properties(swipe_detector PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
