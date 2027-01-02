find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME switcher_swipe
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../app_switcher/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_switcherswipe.qml)
set_tests_properties(switcher_swipe PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
