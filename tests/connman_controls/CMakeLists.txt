find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME connman_controls
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_connmancontrols.qml)
set_tests_properties(connman_controls PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
