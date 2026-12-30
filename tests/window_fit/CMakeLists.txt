find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME window_fit
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_windowfit.qml)
set_tests_properties(window_fit PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
