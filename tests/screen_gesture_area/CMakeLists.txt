find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME screen_gesture_area
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_screengesturearea.qml)
set_tests_properties(screen_gesture_area PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
