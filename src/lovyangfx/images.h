/* boxrig - Under MIT. Private image state for the VT rasterizer. */
#pragma once

// Collect both types of damage before borrowing placement and image views.
// No core mutation is allowed between prepare() and the last row transfer.
struct Boxrig::Images {
    struct Row {
        size_t first, end;
        bool image;
    };
    struct Layer {
        const boxrig_image_placement_view *placement;
        const uint8_t *pixels;
        size_t stride, left, top;
    };
    Row *damage = nullptr;
    Layer *layers = nullptr;
    size_t capacity = 0, count = 0, nextRow = 0;

    ~Images()
    {
        free(damage);
        free(layers);
    }

    void merge(const boxrig_dirty &dirty, bool image)
    {
        auto &row = damage[dirty.row];
        if (!row.end || dirty.column < row.first) row.first = dirty.column;
        if (row.end < dirty.column + dirty.column_count) row.end = dirty.column + dirty.column_count;
        row.image |= image;
    }

    boxrig_status prepare(boxrig_terminal *terminal, size_t rows, size_t width, size_t height)
    {
        const auto required = boxrig_terminal_image_placement_count(terminal);
        if (required > capacity) {
            if (required > SIZE_MAX / sizeof(Layer)) return BOXRIG_STATUS_LIMIT_EXCEEDED;
            auto *larger = static_cast<Layer *>(realloc(layers, required * sizeof(Layer)));
            if (!larger) return BOXRIG_STATUS_OUT_OF_MEMORY;
            layers = larger;
            capacity = required;
        }
        memset(damage, 0, rows * sizeof(Row));
        nextRow = 0;
        boxrig_dirty dirty;
        while (boxrig_terminal_take_dirty(terminal, &dirty)) merge(dirty, false);
        while (boxrig_terminal_take_image_dirty(terminal, &dirty)) merge(dirty, true);
        size_t cursor = 0;
        count = 0;
        while (const auto *p = boxrig_terminal_next_image_placement(terminal, &cursor)) {
            boxrig_image_view image;
            if (!p->clip_width || !p->clip_height ||
                boxrig_terminal_get_image(terminal, p->image_handle, &image) != BOXRIG_STATUS_OK)
                continue;
            const size_t left = p->visual_column * width + p->cell_x_offset;
            const size_t top = p->visual_row * height + p->cell_y_offset;
            layers[count++] = {p, image.rgba, image.stride, left, top};
            for (size_t r = top / height; r < rows && r * height < top + p->clip_height; ++r) {
                auto &span = damage[r];
                if (span.end * width > left && span.first * width < left + p->clip_width)
                    span.image = true;
            }
        }
        return BOXRIG_STATUS_OK;
    }

    bool take(size_t rows, boxrig_dirty &dirty)
    {
        while (nextRow < rows) {
            const auto row = nextRow++;
            const auto &d = damage[row];
            if (d.end) {
                dirty.row = row;
                dirty.column = d.first;
                dirty.column_count = d.end - d.first;
                return true;
            }
        }
        return false;
    }

    uint16_t pixel(size_t x, size_t y, uint16_t color) const
    {
        for (size_t i = 0; i < count; ++i) {
            const auto &layer = layers[i];
            const auto &p = *layer.placement;
            const size_t dx = x - layer.left, dy = y - layer.top;
            if (dx >= p.clip_width || dy >= p.clip_height) continue;
            const size_t sx = p.source_x + (dx + p.clip_x) * uint64_t(p.source_width) / p.destination_pixel_width;
            const size_t sy = p.source_y + (dy + p.clip_y) * uint64_t(p.source_height) / p.destination_pixel_height;
            const auto *rgba = layer.pixels + sy * layer.stride + 4 * sx;
            if (rgba[3]) color = wire(rgba[0], rgba[1], rgba[2]);
        }
        return color;
    }
};
