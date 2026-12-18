// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "wired/core/vpage.h"
#define CHECK(x) do { if (!(x)) return __LINE__; } while (0)

int main(void) {
	wired_vpage_bank_t bank = {0};
	wired_vpage_tag_t tags[32] = {{0}};
	CHECK(wired_vpage_missing(&bank, 63) == 63);
	wired_vpage_update(&bank, 63, 5);
	CHECK(wired_vpage_missing(&bank, 63) == 5);
	CHECK(wired_vpage_select(&bank, tags, 0) == -1);
	CHECK(wired_vpage_select(&bank, tags, 6) == 2);
	tags[1] = (wired_vpage_tag_t){0, 7, 12};
	tags[2] = (wired_vpage_tag_t){0, 8, 13};
	CHECK(wired_vpage_find(&bank, tags, 32, 0, 8) == -1);
	wired_vpage_update(&bank, 4, 0);
	CHECK(wired_vpage_find(&bank, tags, 32, 0, 8) == 2);
	CHECK(wired_vpage_select(&bank, tags, 6) == 1);
	tags[1].touched = 14;
	CHECK(wired_vpage_select(&bank, tags, 6) == 2);
	CHECK(wired_vpage_select(&bank, tags, 2) == 1);
	CHECK(wired_vpage_select(&bank, tags, 1u << 31) == 31);
	wired_vpage_update(&bank, 0, UINT32_MAX);
	CHECK(wired_vpage_find(&bank, tags, 32, 0, 7) == -1);
	return 0;
}
