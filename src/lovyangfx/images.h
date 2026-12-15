/* boxrig - Under MIT. Private image state for the VT rasterizer. */
#pragma once
#include "../ui/pixel_rows.h"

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

    // Match the desktop compositor, including anonymous resources and
    // placements sharing a z-index and a resource.
    static int compare(const void *lhs, const void *rhs)
    {
        const auto &a = *static_cast<const Layer *>(lhs)->placement;
        const auto &b = *static_cast<const Layer *>(rhs)->placement;
        if (a.z_index != b.z_index) return a.z_index < b.z_index ? -1 : 1;
        if (a.image_id != b.image_id) return a.image_id < b.image_id ? -1 : 1;
        if (a.resource_creation_serial != b.resource_creation_serial)
            return a.resource_creation_serial < b.resource_creation_serial ? -1 : 1;
        if (a.placement_creation_serial != b.placement_creation_serial)
            return a.placement_creation_serial < b.placement_creation_serial ? -1 : 1;
        if (a.visual_row != b.visual_row) return a.visual_row < b.visual_row ? -1 : 1;
        return (a.visual_column > b.visual_column) - (a.visual_column < b.visual_column);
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
            size_t dx = p->cell_x_offset, dy = p->cell_y_offset;
            if (p->kind != BOXRIG_IMAGE_PLACEMENT_PLACEHOLDER) {
                dx += p->clip_x;
                if (p->kind == BOXRIG_IMAGE_PLACEMENT_RELATIVE) dx %= width;
                dy = (dy + p->clip_y) % height;
            }
            const size_t left = p->visual_column * width + dx;
            const size_t top = p->visual_row * height + dy;
            layers[count++] = {p, image.rgba, image.stride, left, top};
            for (size_t r = top / height; r < rows && r * height < top + p->clip_height; ++r) {
                auto &span = damage[r];
                if (span.end * width > left && span.first * width < left + p->clip_width)
                    span.image = true;
            }
        }
        if (count > 1) qsort(layers, count, sizeof(*layers), compare);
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

    // Map destination pixel centers to 8-bit fractional source coordinates.
    static size_t coordinate(size_t offset, size_t source, size_t destination)
    {
        const uint64_t center = (2 * uint64_t(offset) + 1) * source * 128 / destination;
        if (center <= 128) return 0;
        const size_t last = (source - 1) * 256;
        return center - 128 < last ? size_t(center - 128) : last;
    }

    static uint32_t load(const uint8_t *p)
    {
        return boxrig_premultiply_argb(p[0], p[1], p[2], p[3]);
    }

    // Read at most four source pixels, without duplicating the RGBA resource.
    static uint32_t sample(const Layer &layer, size_t dx, size_t dy)
    {
        const auto &p = *layer.placement;
        const auto *origin = layer.pixels + p.source_y * layer.stride + p.source_x * 4;
        if (p.source_width == p.destination_pixel_width && p.source_height == p.destination_pixel_height)
            return load(origin + dy * layer.stride + dx * 4);
        const auto u = coordinate(dx, p.source_width, p.destination_pixel_width);
        const auto v = coordinate(dy, p.source_height, p.destination_pixel_height);
        const auto *top = origin + (v >> 8) * layer.stride + (u >> 8) * 4;
        const unsigned fx = u & 255, fy = v & 255;
        const auto *bottom = fy ? top + layer.stride : top;
        const auto a = load(top), b = load(fx ? top + 4 : top);
        const auto c = load(bottom), d = load(fx ? bottom + 4 : bottom);
        uint32_t result = 0;
        for (unsigned shift = 0; shift < 32; shift += 8) {
            const auto upper = ((a >> shift) & 255) * (256-fx) + ((b >> shift) & 255) * fx;
            const auto lower = ((c >> shift) & 255) * (256-fx) + ((d >> shift) & 255) * fx;
            result |= ((upper * (256-fy) + lower * fy + 32768) >> 16) << shift;
        }
        return result;
    }

    uint16_t pixel(size_t x, size_t y, uint16_t color, bool ink, bool explicitBackground) const
    {
        // Expand the underlying RGB565 once. Round back to the wire format
        // only after compositing all translucent layers.
        const uint16_t value = uint16_t(color << 8 | color >> 8);
        const unsigned r = value >> 11, g = (value >> 5) & 63, b = value & 31;
        uint32_t rgb = ((r << 3 | r >> 2) << 16) | ((g << 2 | g >> 4) << 8) | (b << 3 | b >> 2);
        for (size_t i = 0; i < count; ++i) {
            const auto &layer = layers[i];
            const auto &p = *layer.placement;
            const size_t dx = x - layer.left, dy = y - layer.top;
            if (dx >= p.clip_width || dy >= p.clip_height) continue;
            if ((ink && p.z_index < 0) || (explicitBackground && p.z_index < INT32_MIN / 2)) continue;
            const auto source = sample(layer, dx + p.clip_x, dy + p.clip_y);
            const auto inverse = uint8_t(255 - (source >> 24));
            if (inverse == 255) continue;
            const auto target = inverse ? boxrig_premultiply_argb(rgb >> 16, rgb >> 8, rgb, inverse) : 0;
            rgb = (source + target) & 0xffffff;
        }
        return wire(rgb >> 16, rgb >> 8, rgb);
    }
};
