find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME lockscreen_clock
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_lockscreenclock.qml)
set_tests_properties(lockscreen_clock PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;LANG=cs_CZ.UTF-8")
