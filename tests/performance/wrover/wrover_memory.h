/* boxrig - Under MIT. Standalone Wi-Fi memory probe for ESP-WROVER-KIT. */
#pragma once
#include <esp_heap_caps.h>
#include <freertos/FreeRTOS.h>
#include <freertos/task.h>

// Store snapshots outside the loop stack. Delay formatting until the first
// session has finished, so it cannot set the minimum during that session.
struct MemorySnapshot {
    unsigned stackFree;
    multi_heap_info_t internal, external;

    void capture() {
        stackFree = uxTaskGetStackHighWaterMark(nullptr);
        heap_caps_get_info(&internal, MALLOC_CAP_INTERNAL | MALLOC_CAP_8BIT);
        heap_caps_get_info(&external, MALLOC_CAP_SPIRAM | MALLOC_CAP_8BIT);
    }

    void print(const char *stage) const {
        // All fields are bytes. Each heap has allocated, free, lifetime
        // minimum free and largest currently allocatable block, in order.
        Serial.printf("MEM %s %u %u %u %u %u %u %u %u %u %u\n", stage,
            unsigned(CONFIG_ARDUINO_LOOP_STACK_SIZE), stackFree,
            unsigned(internal.total_allocated_bytes), unsigned(internal.total_free_bytes),
            unsigned(internal.minimum_free_bytes), unsigned(internal.largest_free_block),
            unsigned(external.total_allocated_bytes), unsigned(external.total_free_bytes),
            unsigned(external.minimum_free_bytes), unsigned(external.largest_free_block));
    }
};

static MemorySnapshot lcdMemory, terminalMemory, readyMemory, closedMemory;

static void report_memory()
{
    closedMemory.capture();
    lcdMemory.print("lcd");
    terminalMemory.print("terminal");
    readyMemory.print("ready");
    closedMemory.print("closed");
}
