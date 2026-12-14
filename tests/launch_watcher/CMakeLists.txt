find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME launch_watcher
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_launchwatcher.qml)
set_tests_properties(launch_watcher PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
