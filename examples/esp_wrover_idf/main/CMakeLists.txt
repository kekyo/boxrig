if(terminal_example STREQUAL "uart" OR terminal_example STREQUAL "wifi")
    idf_component_register(SRCS "${terminal_example}.cpp"
        REQUIRES boxrig esp_driver_gpio esp_timer esp_driver_uart esp_wifi esp_event esp_netif lwip)
else()
    idf_component_register(SRCS "main.cpp" REQUIRES boxrig demo esp_driver_gpio esp_timer)
endif()
