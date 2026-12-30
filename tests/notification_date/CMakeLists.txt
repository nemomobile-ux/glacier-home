find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME notification_date
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_notificationdate.qml)
set_tests_properties(notification_date PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
