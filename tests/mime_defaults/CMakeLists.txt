add_test(NAME mime_defaults COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/mime-defaults.sh
    ${CMAKE_SOURCE_DIR}/data/glacier-mimeapps.list ${CMAKE_CURRENT_BINARY_DIR}/work)
