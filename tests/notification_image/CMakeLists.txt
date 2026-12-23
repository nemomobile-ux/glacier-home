find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME notification_image
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_notificationimage.qml)
set_tests_properties(notification_image PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
