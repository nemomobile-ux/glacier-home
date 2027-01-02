find_package(Qt6 COMPONENTS Test REQUIRED)
# A private session bus for the fake sailjaild
find_program(DBUS_RUN_SESSION dbus-run-session REQUIRED)

add_executable(ut_sailjailapppermissions ut_sailjailapppermissions.cpp
    ${CMAKE_SOURCE_DIR}/src/sailjailapppermissions.cpp ${CMAKE_SOURCE_DIR}/src/sailjailapppermissions.h)
target_include_directories(ut_sailjailapppermissions PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_link_libraries(ut_sailjailapppermissions Qt6::Test Qt6::DBus)

add_test(NAME sailjail_app_permissions COMMAND ${DBUS_RUN_SESSION} -- $<TARGET_FILE:ut_sailjailapppermissions>)
