find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME desktop_settings
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../search_mode/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_desktopsettings.qml)
set_tests_properties(desktop_settings PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
