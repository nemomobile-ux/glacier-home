find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME drawer_scaling
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../app_launcher/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_drawerscaling.qml)
set_tests_properties(drawer_scaling PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
