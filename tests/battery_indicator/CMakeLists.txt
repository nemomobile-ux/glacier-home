find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME battery_indicator
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_batteryindicator.qml)
set_tests_properties(battery_indicator PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
