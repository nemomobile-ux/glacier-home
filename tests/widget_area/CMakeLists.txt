find_package(Qt6 COMPONENTS QuickTest REQUIRED)

# Loads WidgetArea.qml with the widgets of widgets/
add_executable(tst_widgetarea tst_widgetarea.cpp
    ${CMAKE_SOURCE_DIR}/src/models/widgetmodel.cpp
    ${CMAKE_SOURCE_DIR}/src/models/widgetmodel.h
    ${CMAKE_SOURCE_DIR}/src/logging.cpp)
target_include_directories(tst_widgetarea PRIVATE ${CMAKE_SOURCE_DIR}/src ${CMAKE_SOURCE_DIR}/src/models)
target_compile_definitions(tst_widgetarea PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_widgetarea Qt6::Qml Qt6::Quick Qt6::QuickTest)

add_test(NAME widget_area COMMAND tst_widgetarea)
set_tests_properties(widget_area PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
