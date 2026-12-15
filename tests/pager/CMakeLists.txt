find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME pager
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_pager.qml)
set_tests_properties(pager PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
