find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

# Without the gallery stub, like a device without glacier-gallery
add_test(NAME wallpaper
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_wallpaper.qml)
add_test(NAME wallpaper_select_image
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports -import ${CMAKE_CURRENT_SOURCE_DIR}/gallery
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_selectimage.qml)
set_tests_properties(wallpaper wallpaper_select_image PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
