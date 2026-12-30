find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME switcher_close_all
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_switchercloseall.qml)
set_tests_properties(switcher_close_all PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
