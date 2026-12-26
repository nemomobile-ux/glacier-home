find_package(Qt6 COMPONENTS QuickTest REQUIRED)

add_executable(tst_notificationtime main.cpp)
target_compile_definitions(tst_notificationtime PRIVATE
    QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}" TRANSLATIONS_DIR="${CMAKE_BINARY_DIR}")
target_link_libraries(tst_notificationtime Qt6::QuickTest Qt6::Qml)
add_dependencies(tst_notificationtime translations)

add_test(NAME notification_time
    COMMAND tst_notificationtime -import ${CMAKE_SOURCE_DIR}/tests/notification_item/imports)
set_tests_properties(notification_time PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
