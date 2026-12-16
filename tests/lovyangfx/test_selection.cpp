/* boxrig - Under MIT. Local selection on the embedded VT display. */
#include <boxrig.h>
#include <cassert>
#include <cstdio>
#include <cstring>

static void feed(Boxrig &vt, const char *s)
{
    assert(vt.write(reinterpret_cast<const uint8_t *>(s), strlen(s)) == strlen(s));
}

static void expectCopy(Boxrig &vt, const char *s)
{
    boxrig_text_snapshot *snapshot = nullptr;
    assert(vt.copySelection(&snapshot) == BOXRIG_STATUS_OK && snapshot);
    size_t length = 0;
    const auto *bytes = boxrig_text_snapshot_data(snapshot, &length);
    assert(length == strlen(s) && !memcmp(bytes, s, length));
    boxrig_text_snapshot_destroy(snapshot);
}

static void test_selection(bool dma, bool custom)
{
    lgfx::LGFXBase lcd(32, 29);
    BoxrigConfig cfg;
    cfg.x = cfg.y = 1;
    cfg.columns = 6;
    cfg.rows = 3;
    cfg.dma = dma;
    if (custom) {
        cfg.cellWidth = 5;
        cfg.cellHeight = 9;
    }
    Boxrig vt;
    assert(vt.beginSelection(0, 0) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OK);
    assert(!vt.hasSelection());
    feed(vt, "\033[?25lA字e\xcc\x81" "BCDE\r\nxyz");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto original = lcd.pixels;
    assert(vt.beginSelection(3, 0) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.beginSelection(0, 6) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.beginSelection(0, 2) == BOXRIG_STATUS_OK && vt.hasSelection());
    expectCopy(vt, "字");
    size_t sent = 0;
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent >= 2);
    const auto single = lcd.pixels;
    for (unsigned i = 0; i < original.size(); ++i) {
        const auto x = i % 32, y = i / 32;
        const bool selected = y > 0 && y <= cfg.cellHeight &&
            x > cfg.cellWidth && x <= 3u * cfg.cellWidth;
        assert((original[i] != single[i]) == selected);
    }
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && !sent);
    assert(vt.extendSelection(2, 1) == BOXRIG_STATUS_OK);
    expectCopy(vt, "字e\xcc\x81" "BCDE\nxy");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto forward = lcd.pixels;
    assert(vt.beginSelection(2, 1) == BOXRIG_STATUS_OK);
    assert(vt.extendSelection(0, 1) == BOXRIG_STATUS_OK);
    expectCopy(vt, "字e\xcc\x81" "BCDE\nxy");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == forward);
    assert(vt.extendSelection(0, 6) == BOXRIG_STATUS_INVALID_ARGUMENT);
    vt.invalidate();
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == forward);
    vt.clearSelection();
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == original);
    assert(!vt.hasSelection());
    assert(vt.beginSelection(2, 3, true) == BOXRIG_STATUS_OK);
    assert(vt.extendSelection(0, 2) == BOXRIG_STATUS_OK);
    expectCopy(vt, "字e\xcc\x81\n  \nz ");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels != original);
    boxrig_text_snapshot *snapshot = nullptr;
    assert(vt.copySelection(&snapshot) == BOXRIG_STATUS_OK);
    feed(vt, "\033[2;2H!");
    assert(vt.copySelection(nullptr) == BOXRIG_STATUS_INVALID_ARGUMENT);
    boxrig_text_snapshot *invalid = snapshot;
    assert(vt.copySelection(&invalid) == BOXRIG_STATUS_STALE && !invalid);
    assert(!vt.hasSelection());
    vt.end();
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(snapshot, &length);
    assert(length == 12 && !memcmp(bytes, "字e\xcc\x81\n  \nz ", 12));
    boxrig_text_snapshot_destroy(snapshot);

    cfg.limits.selectionRows = 1;
    cfg.limits.copyBytes = 2;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OK && !vt.hasSelection());
    feed(vt, "字A\r\n123");
    assert(vt.beginSelection(0, 0) == BOXRIG_STATUS_OK);
    assert(vt.extendSelection(1, 0) == BOXRIG_STATUS_LIMIT_EXCEEDED);
    assert(vt.copySelection(&invalid) == BOXRIG_STATUS_LIMIT_EXCEEDED && !invalid);
    assert(vt.beginSelection(0, 2) == BOXRIG_STATUS_OK);
    expectCopy(vt, "A");
    feed(vt, "\033[?1049h\033[?1049l");
    assert(vt.draw() == BOXRIG_STATUS_OK && !vt.hasSelection());
}

static void test_match()
{
    lgfx::LGFXBase lcd(16, 24);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    feed(vt, "\033[?25lABCD字1\r\nEF");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto before = lcd.pixels;
    for (const char *pattern : {"CD字", "字1\nE", "CD", "字", "\n", "1\n"}) {
        boxrig_text_search_cursor *cursor = nullptr;
        const boxrig_text_search_options options{BOXRIG_TEXT_SCREEN_PRIMARY,
            reinterpret_cast<const uint8_t *>(pattern), strlen(pattern),
            BOXRIG_TEXT_SEARCH_FORWARD, nullptr, false};
        assert(boxrig_terminal_create_text_search(vt.terminal(), &options, &cursor) == BOXRIG_STATUS_OK);
        boxrig_text_search_result hit;
        boxrig_text_search_progress state;
        size_t used;
        do {
            assert(boxrig_text_search_resume(cursor, 64, &used, &state, &hit) == BOXRIG_STATUS_OK);
        } while (state == BOXRIG_TEXT_SEARCH_IN_PROGRESS);
        boxrig_text_search_destroy(cursor);
        assert(state == BOXRIG_TEXT_SEARCH_MATCH);
        assert(vt.selectMatch(hit) == BOXRIG_STATUS_OK);
        expectCopy(vt, pattern);
        assert(vt.draw() == BOXRIG_STATUS_OK);
        if (!strcmp(pattern, "CD字")) {
            for (size_t i = 0; i < before.size(); ++i) {
                const bool marked = (i < 128 && i % 16 >= 8) || (i >= 128 && i < 256 && i % 16 < 8);
                assert((before[i] != lcd.pixels[i]) == marked);
            }
        }
        vt.clearSelection();
        assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == before);
        if (!strcmp(pattern, "1\n")) {
            feed(vt, "!");
            assert(vt.selectMatch(hit) == BOXRIG_STATUS_STALE);
        }
    }
}

#if BOXRIG_LGFX_SCROLLBACK
static void test_history()
{
    lgfx::LGFXBase lcd(16, 16);
    Boxrig vt;
    BoxrigConfig cfg;
    cfg.limits.scrollbackRows = 3;
    cfg.limits.selectionRows = 4;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OK);
    feed(vt, "\033[?25l111\r\n222\r\n333\r\n444");
    assert(vt.scrollTo(2) == BOXRIG_STATUS_OK && vt.draw() == BOXRIG_STATUS_OK);
    assert(vt.beginSelection(0, 1) == BOXRIG_STATUS_OK);
    assert(vt.scrollTo(0) == BOXRIG_STATUS_OK);
    assert(vt.extendSelection(0, 1) == BOXRIG_STATUS_OK);
    expectCopy(vt, "11\n222\n33");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    feed(vt, "\r\n555");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    expectCopy(vt, "11\n222\n33");
    assert(vt.scrollTo(3) == BOXRIG_STATUS_OK && vt.draw() == BOXRIG_STATUS_OK);
    const auto selected = lcd.pixels;
    feed(vt, "\r\n666");
    assert(vt.draw() == BOXRIG_STATUS_OK && !vt.hasSelection() && lcd.pixels != selected);
    const auto after = lcd.pixels;
    vt.invalidate();
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == after);
}
#endif

int main()
{
    test_match();
    for (bool dma : {false, true})
        for (bool custom : {false, true}) test_selection(dma, custom);
#if BOXRIG_LGFX_SCROLLBACK
    test_history();
#endif
    puts("PASS linear and rectangular VT selections, wide cells, bounded copy and invalidation");
}
