find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME rotate_button
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_rotatebutton.qml)
set_tests_properties(rotate_button PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
