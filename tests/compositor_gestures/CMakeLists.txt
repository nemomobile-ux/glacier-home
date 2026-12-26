find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME compositor_gestures
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_compositorgestures.qml)
set_tests_properties(compositor_gestures PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
