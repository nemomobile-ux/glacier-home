find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME window_rotation
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_windowrotation.qml)
set_tests_properties(window_rotation PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
