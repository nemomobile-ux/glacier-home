find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

# The stand-in for the Lipstick singleton is the one of the list test
add_test(NAME notification_preview
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/../notification_item/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_notificationpreview.qml)
set_tests_properties(notification_preview PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
