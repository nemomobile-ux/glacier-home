find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME home_scaling
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../home_desktop/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_homescaling.qml)
set_tests_properties(home_scaling PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
