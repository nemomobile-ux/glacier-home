find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME home_folder_drop
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_homefolderdrop.qml)
set_tests_properties(home_folder_drop PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
