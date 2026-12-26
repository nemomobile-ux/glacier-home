find_package(Qt6 COMPONENTS Test REQUIRED)

add_executable(tst_applicationsearch tst_applicationsearch.cpp)
target_include_directories(tst_applicationsearch PRIVATE ${CMAKE_SOURCE_DIR}/lib ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(tst_applicationsearch PRIVATE
    PLUGIN_FILE="$<TARGET_FILE:application>" DATA_DIR="${CMAKE_CURRENT_SOURCE_DIR}/data")
target_link_libraries(tst_applicationsearch Qt6::Test GlacierHome::Search)

add_test(NAME application_search COMMAND tst_applicationsearch)
