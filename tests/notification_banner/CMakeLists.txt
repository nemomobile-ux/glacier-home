find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME notification_banner
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_notificationbanner.qml)
set_tests_properties(notification_banner PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
