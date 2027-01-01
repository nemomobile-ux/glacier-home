find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME theme_icons
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_themeicons.qml)
set_tests_properties(theme_icons PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
