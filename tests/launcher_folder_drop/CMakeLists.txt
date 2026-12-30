find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME launcher_folder_drop
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../app_launcher/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_launcherfolderdrop.qml)
set_tests_properties(launcher_folder_drop PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
