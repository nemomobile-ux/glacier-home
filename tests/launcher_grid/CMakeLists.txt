find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME launcher_grid
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_SOURCE_DIR}/tests/search_mode/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_launchergrid.qml)
set_tests_properties(launcher_grid PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
