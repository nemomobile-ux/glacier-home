find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME switcher_empty_tap
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_switcheremptytap.qml)
set_tests_properties(switcher_empty_tap PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
