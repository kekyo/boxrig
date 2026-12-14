/* boxrig - Under MIT. WROVER-KIT with JP14 open and LCD D/C isolated from card detect. */
#pragma once
#include <driver/sdmmc_host.h>
#include <esp_vfs_fat.h>
#include "sd_probe.h"

static uint32_t clock_khz;
static FILE *sample;
static SdProbe probe;

// The host's configured maximum may exceed the speed selected for this card.
static esp_err_t set_card_clock(int slot, uint32_t khz)
{
    const auto result = sdmmc_host_set_card_clk(slot, khz);
    if (result == ESP_OK) clock_khz = khz;
    return result;
}

static bool mount_sd()
{
    sdmmc_host_t host = SDMMC_HOST_DEFAULT();
    host.max_freq_khz = WROVER_SD_KHZ;
    host.set_card_clk = set_card_clock;
    sdmmc_slot_config_t slot = SDMMC_SLOT_CONFIG_DEFAULT();
    slot.width = 4;
    esp_vfs_fat_mount_config_t mount{};
    mount.max_files = 2;
    mount.format_if_mount_failed = false;
    sdmmc_card_t *card;
    const auto status = esp_vfs_fat_sdmmc_mount("/sdcard", &host, &slot, &mount, &card);
    if (status != ESP_OK) {
        Serial.printf("SD mount failed (%d).\n", int(status));
        return false;
    }
    const unsigned width = 1u << card->log_bus_width;
    Serial.printf("SD %.8s sectors=%d width=%u limit_khz=%d selected_khz=%u\n",
                  card->cid.name, card->csd.capacity, width, host.max_freq_khz, unsigned(clock_khz));
    if (width != 4) {
        Serial.println("SD probe requires a four-bit bus.");
        return false;
    }
    return true;
}

static void report_reads(const char *mode, const ReadStats &stats, unsigned bytes)
{
    if (!stats.reads) return;
    Serial.printf("SD %s reads=%u bytes/read=%u kB/s=%llu mean_us=%llu max_us=%llu\n",
                  mode, unsigned(stats.reads), bytes,
                  stats.total_us ? uint64_t(stats.reads) * bytes * 1000 / stats.total_us : 0,
                  stats.total_us / stats.reads, stats.max_us);
}

static void probe_sd()
{
    if (!sample) return;
    const bool ok = probe.read_next(sample, [] { return uint64_t(esp_timer_get_time()); });
    if (ok && !probe.complete()) return;
    fclose(sample);
    sample = nullptr;
    report_reads("sequential", probe.sequential, 4096);
    report_reads("scattered", probe.random, 8);
    Serial.println(ok ? "SD PASS errors=0" : "SD FAIL read or content mismatch");
}
