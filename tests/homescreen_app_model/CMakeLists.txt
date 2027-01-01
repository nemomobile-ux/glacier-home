find_package(Qt6 COMPONENTS Test REQUIRED)

add_executable(ut_homescreenappmodel ut_homescreenappmodel.cpp
    ${CMAKE_SOURCE_DIR}/src/models/homescreenappmodel.cpp ${CMAKE_SOURCE_DIR}/src/models/homescreenappmodel.h)
target_include_directories(ut_homescreenappmodel PRIVATE ${CMAKE_SOURCE_DIR}/src/models)
target_link_libraries(ut_homescreenappmodel Qt6::Test)

add_test(NAME homescreen_app_model COMMAND ut_homescreenappmodel)
set_tests_properties(homescreen_app_model PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
